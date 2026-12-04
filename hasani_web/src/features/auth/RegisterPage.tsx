import { useState, useEffect } from 'react';
import type { FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { z } from 'zod';
import { PasswordInput } from '../../components/PasswordInput';
import { userMessage } from '../../core/errors';
import { authService } from '../../data/authService';
import type { RegistroRequest, CodigoPostalInfo } from '../../data/authService';
import { ESTADOS_CIVILES, ESTADOS_MEXICO, SEXOS, normalizarEstadoMexico } from '../../domain/catalogs';
import { firstError } from '../../domain/validators';

const LETRAS = /^[A-Za-zÁÉÍÓÚáéíóúÑñ\s]+$/;

const schema = z.object({
  nombre: z.string().trim().min(1, 'El nombre no puede estar vacío ni contener solo espacios').min(2, 'El nombre debe tener al menos 2 letras').max(50, 'Has superado el límite de caracteres permitido').regex(LETRAS, 'El nombre solo puede contener letras'),
  segundoNombre: z.string().trim().max(50, 'Has superado el límite de caracteres permitido').regex(/^[A-Za-zÁÉÍÓÚáéíóúÑñ\s]*$/, 'El segundo nombre solo puede contener letras').optional(),
  apellidoPaterno: z.string().trim().min(1, 'El apellido paterno no puede estar vacío ni contener solo espacios').min(2, 'El apellido paterno es obligatorio').max(50, 'Has superado el límite de caracteres permitido').regex(LETRAS, 'Apellido paterno: solo letras'),
  apellidoMaterno: z.string().trim().min(1, 'El apellido materno no puede estar vacío ni contener solo espacios').min(2, 'El apellido materno es obligatorio').max(50, 'Has superado el límite de caracteres permitido').regex(LETRAS, 'Apellido materno: solo letras'),
  fechaNacimiento: z.string().refine((v) => {
    const d = new Date(v);
    if (Number.isNaN(d.getTime())) return false;
    const limite = new Date();
    limite.setFullYear(limite.getFullYear() - 18);
    return d <= limite;
  }, 'Debes ser mayor de 18 años'),
  sexo: z.enum(['FEMENINO', 'MASCULINO', 'OTRO'], { message: 'Selecciona tu sexo' }),
  estadoCivil: z.enum(['SOLTERO', 'CASADO', 'DIVORCIADO', 'VIUDO', 'UNION_LIBRE'], { message: 'Selecciona tu estado civil' }),
  curp: z.string().trim().toUpperCase().regex(/^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/, 'CURP inválida (18 caracteres oficiales)'),
  rfc: z.string().trim().toUpperCase().regex(/^[A-ZÑ&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$/, 'RFC inválido (12 o 13 caracteres con homoclave)'),
  correo: z.string().trim().min(1, 'El correo no puede estar vacío ni contener solo espacios').max(100, 'Has superado el límite de caracteres permitido').email('Correo con formato inválido'),
  telefonoMovil: z.string().trim().regex(/^(\d{10})?$/, 'El teléfono debe tener exactamente 10 dígitos').optional(),
  calle: z.string().trim().min(1, 'La calle no puede estar vacía ni contener solo espacios').max(100, 'Has superado el límite de caracteres permitido'),
  numeroExterior: z.string().trim().min(1, 'El número exterior no puede estar vacío ni contener solo espacios').max(20, 'Has superado el límite de caracteres permitido'),
  colonia: z.string().trim().min(1, 'La colonia no puede estar vacía ni contener solo espacios').max(100, 'Has superado el límite de caracteres permitido'),
  municipio: z.string().trim().min(1, 'El municipio no puede estar vacío ni contener solo espacios').max(100, 'Has superado el límite de caracteres permitido'),
  estado: z.string().trim().min(1, 'El estado no puede estar vacío ni contener solo espacios').max(50, 'Has superado el límite de caracteres permitido'),
  codigoPostal: z.string().trim().regex(/^\d{5}$/, 'El código postal debe tener 5 dígitos numéricos'),
  ocupacion: z.string().trim().min(1, 'La ocupación no puede estar vacía ni contener solo espacios').max(100, 'Has superado el límite de caracteres permitido'),
  empresa: z.string().trim().min(1, 'La empresa no puede estar vacía ni contener solo espacios').max(100, 'Has superado el límite de caracteres permitido'),
  ingresoMensual: z.string().trim().regex(/^\d{1,10}(\.\d{1,2})?$/, 'Ingreso inválido').refine((v) => Number(v) > 0, 'Debe ser mayor a cero'),
  password: z
    .string()
    .refine((v) => v.trim().length > 0, 'La contraseña no puede contener solo espacios')
    .regex(
      /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&._#-])[A-Za-z\d@$!%*?&._#-]{8,72}$/,
      'Mínimo 8 caracteres (máx. 72) con mayúscula, minúscula, número y símbolo (@$!%*?&._#-)',
    ),
});

type FormState = Record<keyof z.input<typeof schema>, string>;

const EMPTY: FormState = {
  nombre: '', segundoNombre: '', apellidoPaterno: '', apellidoMaterno: '', fechaNacimiento: '',
  sexo: '', estadoCivil: '', curp: '', rfc: '', correo: '', telefonoMovil: '',
  calle: '', numeroExterior: '', colonia: '', municipio: '', estado: '', codigoPostal: '',
  ocupacion: '', empresa: '', ingresoMensual: '', password: '',
};

function calcularRfcDesdeCurp(curp: string, nombre?: string, apPaterno?: string, apMaterno?: string): string {
  const cleanCurp = curp.trim().toUpperCase();
  if (cleanCurp.length < 10) return '';
  const base10 = cleanCurp.slice(0, 10);

  const nom = (nombre || '').trim();
  const pat = (apPaterno || '').trim();
  const mat = (apMaterno || '').trim();
  const nombreCompleto = `${pat} ${mat} ${nom}`.trim().toUpperCase();

  if (!nombreCompleto) return base10;

  const tabla: Record<string, string> = {
    ' ': '00', '0': '00', '1': '01', '2': '02', '3': '03', '4': '04',
    '5': '05', '6': '06', '7': '07', '8': '08', '9': '09', '&': '10',
    'A': '11', 'B': '12', 'C': '13', 'D': '14', 'E': '15', 'F': '16',
    'G': '17', 'H': '18', 'I': '19', 'J': '21', 'K': '22', 'L': '23',
    'M': '24', 'N': '25', 'O': '26', 'P': '27', 'Q': '28', 'R': '29',
    'S': '32', 'T': '33', 'U': '34', 'V': '35', 'W': '36', 'X': '37',
    'Y': '38', 'Z': '39', 'Ñ': '40'
  };

  let s = '0';
  for (let i = 0; i < nombreCompleto.length; i++) {
    s += tabla[nombreCompleto[i]] || '00';
  }

  let suma = 0;
  for (let i = 0; i < s.length - 1; i++) {
    const n1 = parseInt(s.slice(i, i + 2), 10) || 0;
    const n2 = parseInt(s.slice(i + 1, i + 2), 10) || 0;
    suma += n1 * n2;
  }

  const ultimos3 = suma % 1000;
  const c1 = Math.floor(ultimos3 / 34);
  const c2 = ultimos3 % 34;
  const charsHomo = '123456789ABCDEFGHIJKLMNPQRSTUVWXYZ';
  const h1 = c1 < charsHomo.length ? charsHomo[c1] : 'A';
  const h2 = c2 < charsHomo.length ? charsHomo[c2] : '1';
  const rfc12 = `${base10}${h1}${h2}`;

  const charsDv = '0123456789ABCDEFGHIJKLMN&OPQRSTUVWXYZ ';
  let sumaDv = 0;
  for (let i = 0; i < rfc12.length; i++) {
    const idx = charsDv.indexOf(rfc12[i]);
    const pos = idx >= 0 ? idx : 0;
    sumaDv += pos * (13 - i);
  }
  const rem = sumaDv % 11;
  let dv = '0';
  if (rem === 0) {
    dv = '0';
  } else if (rem === 1) {
    dv = 'A';
  } else {
    dv = String(11 - rem);
  }
  return `${rfc12}${dv}`;
}

export function RegisterPage() {
  const navigate = useNavigate();
  const [form, setForm] = useState<FormState>(EMPTY);
  const [confirm, setConfirm] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [fieldWarnings, setFieldWarnings] = useState<Record<string, string>>({});
  const [pending, setPending] = useState(false);
  
  // Domicilio dinámico por Código Postal
  const [currentStep, setCurrentStep] = useState<1 | 2 | 3>(1);
  const [colonias, setColonias] = useState<string[]>([]);
  const [loadingColonias, setLoadingColonias] = useState(false);
  const [callesDisponibles, setCallesDisponibles] = useState<string[]>([]);
  const [callesPorColonia, setCallesPorColonia] = useState<Record<string, string[]>>({});
  const [escribirOtraCalle, setEscribirOtraCalle] = useState(false);

  // Ocupaciones dinámicas
  const [ocupaciones, setOcupaciones] = useState<string[]>([]);
  const [loadingOcupaciones, setLoadingOcupaciones] = useState(true);

  useEffect(() => {
    let cancel = false;
    authService.getColonias()
      .then((data) => {
        if (!cancel && Array.isArray(data) && data.length > 0) {
          setColonias(data);
        }
      })
      .catch(() => {});

    authService.getOcupaciones()
      .then((data) => {
        if (!cancel && Array.isArray(data) && data.length > 0) {
          setOcupaciones(data);
        }
      })
      .catch(() => {
        if (!cancel) {
          setOcupaciones([
            'Abogado(a) / Asesor Legal',
            'Administrador de Empresas',
            'Administrador de Plataforma',
            'Analista de Datos / BI',
            'Analista de Sistemas',
            'Arquitecto(a) / Diseñador(a)',
            'Comercio / Ventas / Servicios',
            'Contador(a) / Finanzas',
            'Desarrollador(a) Móvil / Web',
            'Desarrollador(a) de Software',
            'Director(a) / Gerente General',
            'Docente / Profesor(a)',
            'Ejecutivo(a) Comercial / Bancario',
            'Empleado(a) Sector Privado',
            'Empleado(a) Sector Público',
            'Emprendedor(a) / Negocio Propio',
            'Enfermero(a)',
            'Estudiante',
            'Ingeniero(a) Civil / Industrial',
            'Ingeniero(a) de Software',
            'Jubilado(a) / Pensionado(a)',
            'Médico / Odontólogo',
            'Profesional Independiente (Freelancer)',
            'Servicios Técnicos / Operativo',
            'Otro'
          ]);
        }
      })
      .finally(() => {
        if (!cancel) setLoadingOcupaciones(false);
      });

    return () => { cancel = true; };
  }, []);

  const handleCodigoPostalChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    let cp = e.target.value.replace(/\D/g, '').slice(0, 5);
    setForm((f) => ({ ...f, codigoPostal: cp }));

    if (cp.length === 5) {
      setLoadingColonias(true);
      try {
        const info: CodigoPostalInfo = await authService.getCodigoPostalInfo(cp);
        if (info) {
          const mun = info.municipio || '';
          let cols = info.colonias && info.colonias.length > 0 ? info.colonias : [];
          if (mun) {
            try {
              const colsMun = await authService.getColoniasPorMunicipio(mun);
              if (colsMun && colsMun.length > 0) {
                cols = colsMun;
              }
            } catch {
              // fallback a info.colonias
            }
          }
          const primeraCol = cols.length > 0 ? cols[0] : '';
          const mapCalles = info.callesPorColonia || {};
          const callesCol = (primeraCol && mapCalles[primeraCol]) ? mapCalles[primeraCol] : (info.calles || []);
          const primeraCalle = callesCol.length > 0 ? callesCol[0] : '';

          setColonias(cols);
          setCallesPorColonia(mapCalles);
          setCallesDisponibles(callesCol);
          setEscribirOtraCalle(false);

          setForm((f) => ({
            ...f,
            estado: normalizarEstadoMexico(info.estado) || f.estado,
            municipio: info.municipio || f.municipio,
            colonia: primeraCol || f.colonia,
            calle: primeraCalle || f.calle,
          }));
        }
      } catch (err) {
        console.warn('Error al autocompletar código postal:', err);
      } finally {
        setLoadingColonias(false);
      }
    }
  };

  const handleColoniaChange = (coloniaSeleccionada: string) => {
    let callesDeEstaColonia = callesPorColonia[coloniaSeleccionada] || [];
    if (callesDeEstaColonia.length === 0 && callesDisponibles.length > 0) {
      callesDeEstaColonia = callesDisponibles;
    }
    setCallesDisponibles(callesDeEstaColonia);
    const calleDefault = callesDeEstaColonia.length > 0 ? callesDeEstaColonia[0] : '';
    setForm((f) => ({
      ...f,
      colonia: coloniaSeleccionada,
      calle: calleDefault || f.calle,
    }));
  };

  function validateRegFieldLive(id: keyof FormState, val: string): string | null {
    const t = val.trim();
    if (!t) return null;
    switch (id) {
      case 'nombre':
      case 'apellidoPaterno':
      case 'apellidoMaterno':
        if (t.length < 2) return `Mínimo 2 letras (${t.length}/2)`;
        if (!/^[A-Za-zÁÉÍÓÚáéíóúÑñ\s]+$/.test(t)) return 'Solo se permiten letras';
        return null;
      case 'segundoNombre':
        if (!/^[A-Za-zÁÉÍÓÚáéíóúÑñ\s]+$/.test(t)) return 'Solo se permiten letras';
        return null;
      case 'curp':
        if (t.length !== 18 || !/^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/.test(t)) {
          return `CURP: 18 caracteres oficiales (${t.length}/18)`;
        }
        return null;
      case 'rfc':
        if (t.length < 12 || t.length > 13 || !/^[A-ZÑ&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$/.test(t)) {
          return `RFC: 12 o 13 caracteres (${t.length}/13)`;
        }
        return null;
      case 'codigoPostal':
        if (!/^\d{5}$/.test(t)) return `Código postal: 5 dígitos (${t.length}/5)`;
        return null;
      case 'calle':
      case 'colonia':
      case 'municipio':
      case 'estado':
      case 'empresa':
        if (t.length < 2) return `Mínimo 2 caracteres (${t.length}/2)`;
        return null;
      case 'numeroExterior':
        if (t.length < 1) return 'Obligatorio';
        return null;
      case 'correo':
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(t)) return 'Formato de correo inválido';
        return null;
      case 'telefonoMovil':
        if (!/^\d{10}$/.test(t)) return `Teléfono móvil: 10 dígitos (${t.length}/10)`;
        return null;
      case 'ingresoMensual': {
        const n = Number(t);
        if (Number.isNaN(n) || n <= 0) return 'Ingresa un monto mayor a 0';
        return null;
      }
      case 'password':
        if (!/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&._#-])[A-Za-z\d@$!%*?&._#-]{8,72}$/.test(val)) {
          return `Mínimo 8 caracteres (mayús, minús, número y símbolo) (${val.length}/8)`;
        }
        return null;
      default:
        return null;
    }
  }

  const handleTextChange = (id: keyof FormState, maxLen?: number, soloLetras = false, esMoneda = false, esTelefono = false) => (
    e: React.ChangeEvent<HTMLInputElement>
  ) => {
    let val = e.target.value;

    // Bloquear si el usuario intenta ingresar únicamente espacios en blanco
    if (val.length > 0 && val.trim().length === 0) {
      setFieldWarnings((prev) => ({ ...prev, [id]: 'No se permite ingresar solo espacios en blanco' }));
      return;
    }
    if (val.startsWith(' ')) {
      val = val.replace(/^\s+/, '');
    }

    if (id === 'curp') {
      val = val.toUpperCase().replace(/[^A-Z0-9]/g, '');
      if (val.length >= 10) {
        const autoRfc = calcularRfcDesdeCurp(val, form.nombre, form.apellidoPaterno, form.apellidoMaterno);
        if (autoRfc) {
          setForm((f) => ({ ...f, curp: val, rfc: autoRfc }));
          return;
        }
      }
    } else if (id === 'rfc') {
      val = val.toUpperCase().replace(/[^A-ZÑ&0-9]/g, '');
    } else if (id === 'municipio') {
      const munVal = val.trim();
      if (munVal.length >= 3) {
        authService.getColoniasPorMunicipio(munVal)
          .then((cols) => {
            if (cols && cols.length > 0) {
              setColonias(cols);
              setForm((f) => ({ ...f, colonia: cols[0] }));
            }
          })
          .catch(() => {});
      }
    } else if (esMoneda) {
      val = val.replace(/[\t\s]/g, '');
      if (val !== '' && !/^\d*\.?\d{0,2}$/.test(val)) {
        return;
      }
    } else if (soloLetras) {
      val = val.replace(/[^A-Za-zÁÉÍÓÚáéíóúÑñ\s]/g, '');
      val = val.replace(/^\s+/, '');
      val = val.replace(/\s{2,}/g, ' ');
    } else if (esTelefono) {
      val = val.replace(/\D/g, '');
      if (val.length > 10) {
        val = val.slice(0, 10);
      }
    }

    if (maxLen && val.length > maxLen) {
      val = val.slice(0, maxLen);
      setFieldWarnings((prev) => ({ ...prev, [id]: 'Has superado el límite de caracteres permitido' }));
    } else {
      const liveErr = validateRegFieldLive(id, val);
      setFieldWarnings((prev) => {
        const next = { ...prev };
        if (liveErr) next[id] = liveErr;
        else delete next[id];
        return next;
      });
    }

    setForm((f) => ({ ...f, [id]: val }));
  };

  const handleBlur = (id: keyof FormState) => () => {
    setForm((f) => {
      const trimmed = f[id].trim();
      const liveErr = validateRegFieldLive(id, trimmed);
      setFieldWarnings((prev) => {
        const next = { ...prev };
        if (liveErr) next[id] = liveErr;
        else delete next[id];
        return next;
      });
      return { ...f, [id]: trimmed };
    });
  };

  function text(
    id: keyof FormState,
    label: string,
    options: {
      maxLen?: number;
      soloLetras?: boolean;
      esMoneda?: boolean;
      esTelefono?: boolean;
      props?: React.InputHTMLAttributes<HTMLInputElement>;
    } = {}
  ) {
    const { maxLen, soloLetras, esMoneda, esTelefono, props = {} } = options;
    const warning = fieldWarnings[id];

    return (
      <div className="field">
        <label htmlFor={id}>{label}</label>
        <input
          id={id}
          value={form[id]}
          maxLength={maxLen}
          onChange={handleTextChange(id, maxLen, soloLetras, esMoneda, esTelefono)}
          onBlur={handleBlur(id)}
          {...props}
        />
        {warning && (
          <span style={{ color: '#ef4444', fontSize: '11px', marginTop: '3px', display: 'block' }}>
            {warning}
          </span>
        )}
      </div>
    );
  }

  async function onSubmit(ev: FormEvent) {
    ev.preventDefault();
    if (pending) return;
    const parsed = schema.safeParse(form);
    const msg = firstError(parsed);
    if (msg) return setError(msg);
    if (form.password !== confirm) return setError('Las contraseñas no coinciden');
    if (!parsed.success) return;
    const d = parsed.data;
    const body: RegistroRequest = {
      nombre: d.nombre.trim(),
      segundoNombre: d.segundoNombre?.trim() || undefined,
      apellidoPaterno: d.apellidoPaterno.trim(),
      apellidoMaterno: d.apellidoMaterno.trim(),
      fechaNacimiento: d.fechaNacimiento,
      sexo: d.sexo,
      estadoCivil: d.estadoCivil,
      curp: d.curp.trim().toUpperCase(),
      rfc: d.rfc.trim().toUpperCase(),
      correo: d.correo.trim(),
      telefonoMovil: d.telefonoMovil?.trim() ? d.telefonoMovil.trim() : undefined,
      domicilio: {
        calle: d.calle.trim(),
        numeroExterior: d.numeroExterior.trim(),
        colonia: d.colonia.trim(),
        municipio: d.municipio.trim(),
        estado: d.estado.trim(),
        codigoPostal: d.codigoPostal.trim(),
      },
      ocupacion: d.ocupacion.trim(),
      empresa: d.empresa.trim(),
      ingresoMensual: Number(d.ingresoMensual),
      password: d.password,
    };
    setPending(true);
    setError(null);
    try {
      try {
        const disp = await authService.checkDisponibilidad({ correo: d.correo.trim() });
        if (disp.correoDisponible === false) {
          setError('El correo electrónico ya está registrado');
          return;
        }
      } catch {
        // Si no responde el endpoint previo, el registro completo validará la unicidad en backend
      }
      await authService.register(body);
      navigate('/login', { replace: true, state: { registrado: true } });
    } catch (e) {
      setError(userMessage(e));
    } finally {
      setPending(false);
    }
  }

  const validarPaso1 = (): boolean => {
    setError(null);
    if (!form.nombre.trim() || form.nombre.trim().length < 2) {
      setError('El nombre debe tener al menos 2 letras');
      return false;
    }
    if (!LETRAS.test(form.nombre.trim())) {
      setError('El nombre solo puede contener letras');
      return false;
    }
    if (form.segundoNombre.trim() && (form.segundoNombre.trim().length > 50 || !LETRAS.test(form.segundoNombre.trim()))) {
      setError('El segundo nombre solo puede contener letras (máx. 50)');
      return false;
    }
    if (!form.apellidoPaterno.trim() || form.apellidoPaterno.trim().length < 2) {
      setError('El apellido paterno es obligatorio (solo letras)');
      return false;
    }
    if (!LETRAS.test(form.apellidoPaterno.trim())) {
      setError('Apellido paterno: solo letras');
      return false;
    }
    if (!form.apellidoMaterno.trim() || form.apellidoMaterno.trim().length < 2) {
      setError('El apellido materno es obligatorio (solo letras)');
      return false;
    }
    if (!LETRAS.test(form.apellidoMaterno.trim())) {
      setError('Apellido materno: solo letras');
      return false;
    }
    if (!form.fechaNacimiento) {
      setError('La fecha de nacimiento es obligatoria');
      return false;
    }
    const d = new Date(form.fechaNacimiento);
    if (Number.isNaN(d.getTime())) {
      setError('Fecha de nacimiento inválida');
      return false;
    }
    const limite = new Date();
    limite.setFullYear(limite.getFullYear() - 18);
    if (d > limite) {
      setError('Debes ser mayor de 18 años para abrir una cuenta');
      return false;
    }
    if (!form.sexo) {
      setError('Selecciona tu sexo');
      return false;
    }
    if (!form.estadoCivil) {
      setError('Selecciona tu estado civil');
      return false;
    }
    const curpRegex = /^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/;
    if (!curpRegex.test(form.curp.trim().toUpperCase())) {
      setError('CURP inválida (18 caracteres en formato oficial mexicano)');
      return false;
    }
    const rfcRegex = /^[A-ZÑ&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$/;
    if (!rfcRegex.test(form.rfc.trim().toUpperCase())) {
      setError('RFC inválido (12 o 13 caracteres con homoclave)');
      return false;
    }
    return true;
  };

  const validarPaso2 = (): boolean => {
    setError(null);
    if (!/^\d{5}$/.test(form.codigoPostal.trim())) {
      setError('El código postal debe contener exactamente 5 dígitos numéricos');
      return false;
    }
    if (!form.estado.trim()) {
      setError('El estado es obligatorio');
      return false;
    }
    if (!form.municipio.trim()) {
      setError('El municipio o alcaldía es obligatorio');
      return false;
    }
    if (!form.colonia.trim()) {
      setError('Selecciona o ingresa una colonia válida');
      return false;
    }
    if (!form.calle.trim()) {
      setError('La calle es obligatoria');
      return false;
    }
    if (!form.numeroExterior.trim()) {
      setError('El número exterior es obligatorio');
      return false;
    }
    return true;
  };

  const handleNextStep1 = async (e: React.MouseEvent) => {
    e.preventDefault();
    if (!validarPaso1() || pending) return;
    setPending(true);
    setError(null);
    try {
      const disp = await authService.checkDisponibilidad({
        curp: form.curp.trim().toUpperCase(),
        rfc: form.rfc.trim().toUpperCase(),
      });
      if (disp.curpDisponible === false) {
        setError('La CURP ingresada ya se encuentra registrada');
        return;
      }
      if (disp.rfcDisponible === false) {
        setError('El RFC ingresado ya se encuentra registrado');
        return;
      }
    } catch {
      // Si el servicio no responde en este paso, el backend validará al enviar
    } finally {
      setPending(false);
    }
    setCurrentStep(2);
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  const handleNextStep2 = (e: React.MouseEvent) => {
    e.preventDefault();
    if (validarPaso2()) {
      setCurrentStep(3);
      window.scrollTo({ top: 0, behavior: 'smooth' });
    }
  };

  const handlePrevStep = (e: React.MouseEvent) => {
    e.preventDefault();
    setError(null);
    setCurrentStep((prev) => (prev > 1 ? ((prev - 1) as 1 | 2 | 3) : 1));
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  return (
    <div className="auth-wrap">
      <form className="card auth-card wide" onSubmit={(e) => void onSubmit(e)} noValidate>
        <div className="auth-header">
          <span className="login-form-eyebrow">Apertura Digital · Hasani Pay</span>
          <h1 style={{ margin: '0.15rem 0 0.2rem' }}>Crear cuenta</h1>
          <p className="muted" style={{ margin: '0 0 0.75rem', fontSize: '0.92rem' }}>
            Completa el cuestionario en 3 sencillos pasos. Todos los datos son obligatorios salvo segundo nombre y teléfono.
          </p>
        </div>

        {/* Stepper de 3 Secciones */}
        <div
          className="stepper-bar"
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            background: '#f8fafc',
            padding: '14px 16px',
            borderRadius: '12px',
            border: '1px solid #e2e8f0',
            marginBottom: '24px',
          }}
        >
          {/* Paso 1 */}
          <div
            style={{ display: 'flex', alignItems: 'center', gap: '8px', cursor: 'pointer' }}
            onClick={() => { setError(null); setCurrentStep(1); }}
          >
            <div
              style={{
                width: '32px',
                height: '32px',
                borderRadius: '50%',
                backgroundColor: currentStep === 1 ? '#2563eb' : currentStep > 1 ? '#10b981' : '#e2e8f0',
                color: currentStep >= 1 ? '#ffffff' : '#64748b',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontWeight: 700,
                fontSize: '13px',
              }}
            >
              {currentStep > 1 ? '✓' : '1'}
            </div>
            <div style={{ textAlign: 'left' }}>
              <div style={{ fontSize: '12px', fontWeight: currentStep === 1 ? 700 : 600, color: currentStep === 1 ? '#2563eb' : '#334155' }}>
                Paso 1
              </div>
              <div style={{ fontSize: '11px', color: '#64748b' }}>Datos Personales</div>
            </div>
          </div>

          <div style={{ flex: 1, height: '2px', backgroundColor: currentStep > 1 ? '#10b981' : '#cbd5e1', margin: '0 10px' }} />

          {/* Paso 2 */}
          <div
            style={{ display: 'flex', alignItems: 'center', gap: '8px', cursor: currentStep >= 2 ? 'pointer' : 'default' }}
            onClick={() => { if (currentStep >= 2) { setError(null); setCurrentStep(2); } }}
          >
            <div
              style={{
                width: '32px',
                height: '32px',
                borderRadius: '50%',
                backgroundColor: currentStep === 2 ? '#2563eb' : currentStep > 2 ? '#10b981' : '#e2e8f0',
                color: currentStep >= 2 ? '#ffffff' : '#64748b',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontWeight: 700,
                fontSize: '13px',
              }}
            >
              {currentStep > 2 ? '✓' : '2'}
            </div>
            <div style={{ textAlign: 'left' }}>
              <div style={{ fontSize: '12px', fontWeight: currentStep === 2 ? 700 : 600, color: currentStep === 2 ? '#2563eb' : '#334155' }}>
                Paso 2
              </div>
              <div style={{ fontSize: '11px', color: '#64748b' }}>Domicilio</div>
            </div>
          </div>

          <div style={{ flex: 1, height: '2px', backgroundColor: currentStep > 2 ? '#10b981' : '#cbd5e1', margin: '0 10px' }} />

          {/* Paso 3 */}
          <div
            style={{ display: 'flex', alignItems: 'center', gap: '8px', cursor: currentStep === 3 ? 'pointer' : 'default' }}
            onClick={() => { if (currentStep === 3) { setError(null); setCurrentStep(3); } }}
          >
            <div
              style={{
                width: '32px',
                height: '32px',
                borderRadius: '50%',
                backgroundColor: currentStep === 3 ? '#2563eb' : '#e2e8f0',
                color: currentStep === 3 ? '#ffffff' : '#64748b',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontWeight: 700,
                fontSize: '13px',
              }}
            >
              3
            </div>
            <div style={{ textAlign: 'left' }}>
              <div style={{ fontSize: '12px', fontWeight: currentStep === 3 ? 700 : 600, color: currentStep === 3 ? '#2563eb' : '#334155' }}>
                Paso 3
              </div>
              <div style={{ fontSize: '11px', color: '#64748b' }}>Cuenta y Seguridad</div>
            </div>
          </div>
        </div>

        {/* SECCIÓN 1: DATOS PERSONALES */}
        {currentStep === 1 && (
          <div className="step-section">
            <h2 style={{ fontSize: '17px', color: '#1e293b', borderBottom: '1px solid #e2e8f0', paddingBottom: '6px', marginBottom: '14px' }}>
              Sección 1: Datos Personales e Identificación
            </h2>
            <div className="grid-2">
              {text('nombre', 'Nombre *', { maxLen: 50, soloLetras: true, props: { autoComplete: 'given-name' } })}
              {text('segundoNombre', 'Segundo nombre (opcional)', { maxLen: 50, soloLetras: true })}
              {text('apellidoPaterno', 'Apellido paterno *', { maxLen: 50, soloLetras: true, props: { autoComplete: 'family-name' } })}
              {text('apellidoMaterno', 'Apellido materno *', { maxLen: 50, soloLetras: true })}
              {text('fechaNacimiento', 'Fecha de nacimiento *', { props: { type: 'date', autoComplete: 'bday' } })}
              <div className="field">
                <label htmlFor="sexo">Sexo *</label>
                <select id="sexo" value={form.sexo} onChange={(e) => setForm((f) => ({ ...f, sexo: e.target.value }))}>
                  <option value="">Selecciona…</option>
                  {SEXOS.map((s) => (
                    <option key={s.value} value={s.value}>
                      {s.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="field">
                <label htmlFor="estadoCivil">Estado civil *</label>
                <select id="estadoCivil" value={form.estadoCivil} onChange={(e) => setForm((f) => ({ ...f, estadoCivil: e.target.value }))}>
                  <option value="">Selecciona…</option>
                  {ESTADOS_CIVILES.map((o) => (
                    <option key={o.value} value={o.value}>
                      {o.label}
                    </option>
                  ))}
                </select>
              </div>
              {text('curp', 'CURP * (Mayúsculas)', { maxLen: 18, props: { autoCapitalize: 'characters', placeholder: '18 caracteres oficiales' } })}
              {text('rfc', 'RFC * (Mayúsculas - Calculado automáticamente desde CURP)', { maxLen: 13, props: { autoCapitalize: 'characters', placeholder: '12 o 13 caracteres con homoclave' } })}
            </div>

            {error && (
              <div aria-live="polite" className="form-error" style={{ marginTop: '16px' }}>
                {error}
              </div>
            )}

            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: '24px' }}>
              <Link to="/login" className="btn-link" style={{ fontSize: '13px' }}>
                ¿Ya tienes cuenta? Inicia sesión
              </Link>
              <button
                type="button"
                onClick={handleNextStep1}
                className="btn btn-primary"
                style={{ minWidth: '180px', padding: '12px 20px', fontSize: '14px', fontWeight: 600 }}
              >
                Siguiente: Domicilio
              </button>
            </div>
          </div>
        )}

        {/* SECCIÓN 2: DOMICILIO */}
        {currentStep === 2 && (
          <div className="step-section">
            <h2 style={{ fontSize: '17px', color: '#1e293b', borderBottom: '1px solid #e2e8f0', paddingBottom: '6px', marginBottom: '14px' }}>
              Sección 2: Domicilio y Ubicación
            </h2>
            <div className="grid-2">
              {/* Código Postal */}
              <div className="field">
                <label htmlFor="codigoPostal">Código postal (5 dígitos) *</label>
                <input
                  id="codigoPostal"
                  value={form.codigoPostal}
                  maxLength={5}
                  onChange={handleCodigoPostalChange}
                  placeholder="Ej. 06600 o 37600 (autocompleta zona)"
                  inputMode="numeric"
                />
                {fieldWarnings['codigoPostal'] && (
                  <span style={{ color: '#ef4444', fontSize: '11px', marginTop: '3px', display: 'block' }}>
                    {fieldWarnings['codigoPostal']}
                  </span>
                )}
              </div>

              <div className="field">
                <label htmlFor="estado">Estado (Catálogo oficial) *</label>
                <select
                  id="estado"
                  value={form.estado}
                  onChange={(e) => setForm((f) => ({ ...f, estado: e.target.value }))}
                >
                  <option value="">Selecciona un estado…</option>
                  {ESTADOS_MEXICO.map((edo) => (
                    <option key={edo} value={edo}>
                      {edo}
                    </option>
                  ))}
                </select>
              </div>
              {text('municipio', 'Municipio o alcaldía *', { maxLen: 100 })}

              {/* Colonias de la zona por API */}
              <div className="field">
                <label htmlFor="colonia">Colonia (Catálogo dinámico de la zona) *</label>
                <select
                  id="colonia"
                  value={form.colonia}
                  onChange={(e) => handleColoniaChange(e.target.value)}
                  disabled={loadingColonias}
                >
                  <option value="">{loadingColonias ? 'Cargando colonias de la zona…' : 'Selecciona una colonia…'}</option>
                  {colonias.map((col) => (
                    <option key={col} value={col}>
                      {col}
                    </option>
                  ))}
                </select>
                {fieldWarnings['colonia'] && (
                  <span style={{ color: '#ef4444', fontSize: '11px', marginTop: '3px', display: 'block' }}>
                    {fieldWarnings['colonia']}
                  </span>
                )}
              </div>

              {/* Calles existentes */}
              <div className="field">
                <label htmlFor="calle">Calle (Calles existentes de la zona) *</label>
                {!escribirOtraCalle && callesDisponibles.length > 0 ? (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '6px' }}>
                    <select
                      id="calle"
                      value={form.calle}
                      onChange={(e) => {
                        if (e.target.value === '__OTRA__') {
                          setEscribirOtraCalle(true);
                          setForm((f) => ({ ...f, calle: '' }));
                        } else {
                          setForm((f) => ({ ...f, calle: e.target.value }));
                        }
                      }}
                    >
                      <option value="">Selecciona una calle existente…</option>
                      {callesDisponibles.map((calle) => (
                        <option key={calle} value={calle}>
                          {calle}
                        </option>
                      ))}
                      <option value="__OTRA__">Escribir otra calle distinta…</option>
                    </select>
                  </div>
                ) : (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '4px' }}>
                    <input
                      id="calle"
                      value={form.calle}
                      maxLength={100}
                      onChange={handleTextChange('calle', 100)}
                      onBlur={handleBlur('calle')}
                      placeholder="Ej. Av. Reforma"
                    />
                    {callesDisponibles.length > 0 && (
                      <button
                        type="button"
                        onClick={() => setEscribirOtraCalle(false)}
                        style={{
                          alignSelf: 'flex-start',
                          background: 'none',
                          border: 'none',
                          color: '#2563eb',
                          fontSize: '11px',
                          cursor: 'pointer',
                          padding: 0,
                        }}
                      >
                        ↩ Volver a lista de calles existentes
                      </button>
                    )}
                  </div>
                )}
                {fieldWarnings['calle'] && (
                  <span style={{ color: '#ef4444', fontSize: '11px', marginTop: '3px', display: 'block' }}>
                    {fieldWarnings['calle']}
                  </span>
                )}
              </div>

              {text('numeroExterior', 'Número exterior *', { maxLen: 20 })}
            </div>

            {error && (
              <div aria-live="polite" className="form-error" style={{ marginTop: '16px' }}>
                {error}
              </div>
            )}

            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: '24px' }}>
              <button
                type="button"
                onClick={handlePrevStep}
                className="btn"
                style={{ padding: '10px 18px', fontSize: '14px' }}
              >
                Anterior
              </button>
              <button
                type="button"
                onClick={handleNextStep2}
                className="btn btn-primary"
                style={{ minWidth: '180px', padding: '10px 20px', fontSize: '14px', fontWeight: 600 }}
              >
                Siguiente: Contacto y Seguridad
              </button>
            </div>
          </div>
        )}

        {/* SECCIÓN 3: CONTACTO, EMPLEO Y SEGURIDAD */}
        {currentStep === 3 && (
          <div className="step-section">
            <h2 style={{ fontSize: '17px', color: '#1e293b', borderBottom: '1px solid #e2e8f0', paddingBottom: '6px', marginBottom: '14px' }}>
              Sección 3: Contacto, Empleo y Seguridad
            </h2>

            <div className="grid-2">
              {text('correo', 'Correo electrónico *', { maxLen: 100, props: { type: 'email', autoComplete: 'email' } })}
              {text('telefonoMovil', 'Teléfono móvil (10 dígitos - opcional)', {
                maxLen: 10,
                esTelefono: true,
                props: { inputMode: 'numeric', autoComplete: 'tel-national', placeholder: '10 dígitos (opcional)' }
              })}
            </div>

            <div className="grid-2" style={{ marginTop: '12px' }}>
              {/* Ocupación catálogo */}
              <div className="field">
                <label htmlFor="ocupacion">Ocupación (Catálogo dinámico) *</label>
                <select
                  id="ocupacion"
                  value={form.ocupacion}
                  onChange={(e) => setForm((f) => ({ ...f, ocupacion: e.target.value }))}
                  disabled={loadingOcupaciones}
                >
                  <option value="">{loadingOcupaciones ? 'Cargando ocupaciones…' : 'Selecciona una ocupación…'}</option>
                  {ocupaciones.map((oc) => (
                    <option key={oc} value={oc}>
                      {oc}
                    </option>
                  ))}
                </select>
                {fieldWarnings['ocupacion'] && (
                  <span style={{ color: '#ef4444', fontSize: '11px', marginTop: '3px', display: 'block' }}>
                    {fieldWarnings['ocupacion']}
                  </span>
                )}
              </div>

              {text('empresa', 'Empresa *', { maxLen: 100 })}
            </div>

            {/* Tabulador Salarial Institucional */}
            {(() => {
              const currentVal = Number(form.ingresoMensual) || 0;
              const tabs = [
                { nivel: 'Nivel 1', label: 'Operativo', segmento: 'Estándar', rango: '$8k – $18k MXN', valor: '14000.00', beneficio: 'Tarjeta Débito Hasani y SPEI 24/7 sin comisiones', color: '#0284c7' },
                { nivel: 'Nivel 2', label: 'Especialista', segmento: 'Plus', rango: '$18k – $35k MXN', valor: '26000.00', beneficio: 'Línea de Débito Ampliada y Retiros Libres Nacionales', color: '#2563eb' },
                { nivel: 'Nivel 3', label: 'Profesional', segmento: 'Oro', rango: '$35k – $65k MXN', valor: '48000.00', beneficio: 'Rendimientos Diarios en Saldo y Atención Prioritaria', color: '#d97706' },
                { nivel: 'Nivel 4', label: 'Gerencial', segmento: 'Platinum', rango: '$65k – $110k MXN', valor: '85000.00', beneficio: 'Ejecutivo Personal Hasani y Transferencias Multidivisa', color: '#7c3aed' },
                { nivel: 'Nivel 5', label: 'Directivo', segmento: 'Black', rango: '$110k+ MXN', valor: '135000.00', beneficio: 'Banca Patrimonial, Asesoría Wealth y Acceso VIP', color: '#0f172a' },
              ];

              let activeTab = tabs[0];
              if (currentVal >= 110000) activeTab = tabs[4];
              else if (currentVal >= 65000) activeTab = tabs[3];
              else if (currentVal >= 35000) activeTab = tabs[2];
              else if (currentVal >= 18000) activeTab = tabs[1];

              const sliderVal = currentVal <= 0 ? 45000 : Math.min(Math.max(currentVal, 8000), 150000);

              return (
                <div style={{ marginTop: '16px', background: '#f8fafc', padding: '18px', borderRadius: '14px', border: '1px solid #e2e8f0', boxShadow: '0 4px 10px rgba(15, 23, 42, 0.04)' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '12px', flexWrap: 'wrap', gap: '8px' }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <div>
                        <div style={{ fontWeight: 800, fontSize: '14px', color: '#0f172a' }}>
                          Tabulador Salarial Institucional (CNBV / CONASAMI)
                        </div>
                        <div style={{ fontSize: '11px', color: '#64748b' }}>
                          Parámetros normativos para perfilamiento de cuenta y beneficios
                        </div>
                      </div>
                    </div>
                    <div style={{ padding: '4px 10px', borderRadius: '20px', background: `${activeTab.color}15`, border: `1px solid ${activeTab.color}40`, color: activeTab.color, fontSize: '11px', fontWeight: 700 }}>
                      {activeTab.label} · {activeTab.segmento}
                    </div>
                  </div>

                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(140px, 1fr))', gap: '8px', marginBottom: '14px' }}>
                    {tabs.map((tab) => {
                      const activo = activeTab.label === tab.label;
                      return (
                        <button
                          key={tab.label}
                          type="button"
                          onClick={() => setForm((f) => ({ ...f, ingresoMensual: tab.valor }))}
                          style={{
                            padding: '10px',
                            borderRadius: '10px',
                            border: activo ? '2px solid #2563eb' : '1px solid #cbd5e1',
                            background: activo ? '#eff6ff' : '#ffffff',
                            cursor: 'pointer',
                            textAlign: 'left',
                            transition: 'all 0.15s ease',
                            boxShadow: activo ? '0 4px 12px rgba(37, 99, 235, 0.12)' : '0 1px 3px rgba(0,0,0,0.02)',
                          }}
                        >
                          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '4px' }}>
                            <span style={{ fontSize: '10px', fontWeight: 700, padding: '2px 5px', borderRadius: '4px', background: `${tab.color}18`, color: tab.color }}>
                              {tab.nivel}
                            </span>
                            {activo && <span style={{ color: '#2563eb', fontSize: '12px', fontWeight: 700 }}>✓</span>}
                          </div>
                          <div style={{ fontWeight: 800, fontSize: '13px', color: activo ? '#1d4ed8' : '#0f172a' }}>
                            {tab.label}
                          </div>
                          <div style={{ fontSize: '11px', color: '#64748b', marginTop: '1px' }}>
                            {tab.rango}
                          </div>
                          <div style={{ marginTop: '6px', paddingTop: '4px', borderTop: '1px solid #f1f5f9' }}>
                            <span style={{ fontSize: '9px', color: '#94a3b8', display: 'block' }}>Sugerido:</span>
                            <span style={{ fontSize: '12px', fontWeight: 800, color: '#059669' }}>
                              ${Number(tab.valor).toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN
                            </span>
                          </div>
                        </button>
                      );
                    })}
                  </div>

                  {/* Interactive Slider */}
                  <div style={{ background: '#ffffff', padding: '12px', borderRadius: '10px', border: '1px solid #e2e8f0', marginBottom: '14px' }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '4px' }}>
                      <span style={{ fontSize: '12px', fontWeight: 600, color: '#475569' }}>
                        Ajuste dinámico con deslizador:
                      </span>
                      <span style={{ fontSize: '13px', fontWeight: 800, color: '#2563eb' }}>
                        {currentVal > 0 ? `$${currentVal.toLocaleString('es-MX', { minimumFractionDigits: 2 })} MXN` : 'Sin definir'}
                      </span>
                    </div>
                    <input
                      type="range"
                      min={8000}
                      max={150000}
                      step={1000}
                      value={sliderVal}
                      onChange={(e) => setForm((f) => ({ ...f, ingresoMensual: Number(e.target.value).toFixed(2) }))}
                      style={{ width: '100%', accentColor: '#2563eb', cursor: 'pointer' }}
                    />
                    <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '10px', color: '#94a3b8', marginTop: '2px' }}>
                      <span>$8,000 (Inicial)</span>
                      <span>$45,000 (Promedio)</span>
                      <span>$150,000+ (Patrimonial)</span>
                    </div>
                  </div>

                  {/* Beneficios Institucionales */}
                  <div style={{ background: '#ffffff', padding: '10px 12px', borderRadius: '8px', border: '1px solid #e2e8f0', marginBottom: '14px', display: 'flex', alignItems: 'center', gap: '8px' }}>
                    <span style={{ fontSize: '11px', color: '#334155' }}>
                      <strong>Perfilamiento CNBV:</strong> {activeTab.label} ({activeTab.segmento}) · <strong>Beneficios:</strong> {activeTab.beneficio}
                    </span>
                  </div>

                  {text('ingresoMensual', 'Ingreso mensual confirmado (MXN) *', {
                    maxLen: 13,
                    esMoneda: true,
                    props: { inputMode: 'decimal', placeholder: 'Ej. 45000.00' }
                  })}
                </div>
              );
            })()}

            {/* Seguridad / Contraseñas */}
            <h3 style={{ fontSize: '15px', color: '#1e293b', marginTop: '18px', marginBottom: '10px' }}>
              Credenciales de Acceso
            </h3>
            <div className="grid-2">
              <div className="field">
                <label htmlFor="password">Contraseña *</label>
                <PasswordInput
                  id="password"
                  autoComplete="new-password"
                  value={form.password}
                  maxLength={72}
                  onChange={handleTextChange('password', 72)}
                  placeholder="8 a 72 caracteres (mayús, min, núm, símb)"
                />
                {fieldWarnings['password'] && (
                  <span style={{ color: '#ef4444', fontSize: '11px', marginTop: '3px', display: 'block' }}>
                    {fieldWarnings['password']}
                  </span>
                )}
              </div>

              <div className="field">
                <label htmlFor="confirm">Confirmar contraseña *</label>
                <PasswordInput
                  id="confirm"
                  autoComplete="new-password"
                  value={confirm}
                  maxLength={72}
                  onChange={(e) => {
                    const val = e.target.value;
                    if (val.length > 72) {
                      setFieldWarnings((prev) => ({ ...prev, confirm: 'Has superado el límite de caracteres permitido' }));
                    } else {
                      setFieldWarnings((prev) => {
                        if (!prev.confirm) return prev;
                        const next = { ...prev };
                        delete next.confirm;
                        return next;
                      });
                    }
                    setConfirm(val.slice(0, 72));
                  }}
                  placeholder="Confirma tu contraseña"
                />
                {fieldWarnings['confirm'] && (
                  <span style={{ color: '#ef4444', fontSize: '11px', marginTop: '3px', display: 'block' }}>
                    {fieldWarnings['confirm']}
                  </span>
                )}
              </div>
            </div>

            {error && (
              <div aria-live="polite" className="form-error" style={{ marginTop: '16px' }}>
                {error}
              </div>
            )}

            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: '24px' }}>
              <button
                type="button"
                onClick={handlePrevStep}
                className="btn"
                style={{ padding: '10px 18px', fontSize: '14px' }}
              >
                Anterior
              </button>
              <button type="submit" className="btn btn-primary" disabled={pending} style={{ minWidth: '180px', padding: '10px 20px', fontSize: '14px', fontWeight: 700 }}>
                {pending ? 'Creando cuenta…' : 'Crear cuenta'}
              </button>
            </div>
          </div>
        )}
      </form>
    </div>
  );
}
