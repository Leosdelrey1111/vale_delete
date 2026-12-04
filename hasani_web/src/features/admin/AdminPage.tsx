import { useState, useEffect } from 'react';
import { ESTADOS_CIVILES, ESTADOS_MEXICO, SEXOS } from '../../domain/catalogs';
import { adminService, type AdminUsuario, type AdminDashboard, type AdminTransaccion } from './adminService';
import { authService, type RegistroRequest } from '../../data/authService';
import { userMessage } from '../../core/errors';
import { firstError, montoSchema } from '../../domain/validators';
import { formatMoney } from '../../components/format';
import { Dialog } from '../../components/Dialog';
import { PasswordInput } from '../../components/PasswordInput';
import { Loading } from '../../components/States';

export function AdminPage() {
  const [dashboard, setDashboard] = useState<AdminDashboard | null>(null);
  const [usuarios, setUsuarios] = useState<AdminUsuario[]>([]);
  const [transacciones, setTransacciones] = useState<AdminTransaccion[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  // Filtros
  const [busqueda, setBusqueda] = useState('');
  const [filtroTx, setFiltroTx] = useState('TODAS');

  // Modal Recarga
  const [usuarioRecarga, setUsuarioRecarga] = useState<AdminUsuario | null>(null);
  const [montoRecarga, setMontoRecarga] = useState('');
  const [errorRecarga, setErrorRecarga] = useState<string | null>(null);
  const [mensajeExito, setMensajeExito] = useState<string | null>(null);
  const [procesandoRecarga, setProcesandoRecarga] = useState(false);

  // Mensaje copiado PIN
  const [pinCopiadoId, setPinCopiadoId] = useState<number | null>(null);

  // Modal Crear Cliente
  const [showCrearCliente, setShowCrearCliente] = useState(false);
  const [creandoCliente, setCreandoCliente] = useState(false);
  const [errorCrearCliente, setErrorCrearCliente] = useState<string | null>(null);
  const [nuevoClienteForm, setNuevoClienteForm] = useState({
    nombre: '',
    segundoNombre: '',
    apellidoPaterno: '',
    apellidoMaterno: '',
    fechaNacimiento: '1995-05-15',
    sexo: 'MASCULINO',
    estadoCivil: 'SOLTERO',
    curp: '',
    rfc: '',
    correo: '',
    telefonoMovil: '',
    calle: 'Av. Paseo de la Reforma',
    numeroExterior: '222',
    colonia: 'Juárez',
    municipio: 'Cuauhtémoc',
    estado: 'Ciudad de México',
    codigoPostal: '06600',
    ocupacion: 'Ingeniero de Software',
    empresa: 'Tech Corp',
    ingresoMensual: '25000',
    password: '@Valeria-3211@*',
  });

  function llenarDatosPruebaCliente() {
    const rnd = Math.floor(1000 + Math.random() * 9000);
    setNuevoClienteForm({
      nombre: 'Cliente',
      segundoNombre: 'Prueba',
      apellidoPaterno: 'Mendoza',
      apellidoMaterno: 'González',
      fechaNacimiento: '1995-08-20',
      sexo: 'MASCULINO',
      estadoCivil: 'SOLTERO',
      curp: `MEGP950820HDFRZ${rnd.toString().slice(0, 3)}`,
      rfc: `MEGP950820${rnd.toString().slice(0, 3)}`,
      correo: `cliente${rnd}@gmail.com`,
      telefonoMovil: `55${rnd}${rnd}`,
      calle: 'Av. Insurgentes Sur',
      numeroExterior: '1602',
      colonia: 'Crédito Constructor',
      municipio: 'Benito Juárez',
      estado: 'Ciudad de México',
      codigoPostal: '03940',
      ocupacion: 'Desarrollador Senior',
      empresa: 'Hasani Global',
      ingresoMensual: '35000',
      password: '@Valeria-3211@*',
    });
  }

  async function handleCrearCliente(e: React.FormEvent) {
    e.preventDefault();
    if (creandoCliente) return;

    const nombre = nuevoClienteForm.nombre.trim();
    const apPat = nuevoClienteForm.apellidoPaterno.trim();
    const apMat = nuevoClienteForm.apellidoMaterno.trim();
    const correo = nuevoClienteForm.correo.trim().toLowerCase();
    const curp = nuevoClienteForm.curp.trim().toUpperCase();
    const rfc = nuevoClienteForm.rfc.trim().toUpperCase();
    const tel = nuevoClienteForm.telefonoMovil.trim();
    const cp = nuevoClienteForm.codigoPostal.trim();
    const ingresoNum = Number(nuevoClienteForm.ingresoMensual);

    if (nombre.length < 2 || nombre.length > 50 || !/^[A-Za-zÁÉÍÓÚáéíóúÜüÑñ\s]+$/.test(nombre)) {
      setErrorCrearCliente('Ingresa un nombre válido (2 a 50 letras)');
      return;
    }
    if (apPat.length < 2 || apPat.length > 50 || !/^[A-Za-zÁÉÍÓÚáéíóúÜüÑñ\s]+$/.test(apPat)) {
      setErrorCrearCliente('Ingresa un apellido paterno válido (2 a 50 letras)');
      return;
    }
    if (apMat && (apMat.length > 50 || !/^[A-Za-zÁÉÍÓÚáéíóúÜüÑñ\s]+$/.test(apMat))) {
      setErrorCrearCliente('El apellido materno solo puede contener letras (máx. 50)');
      return;
    }
    if (!nuevoClienteForm.fechaNacimiento) {
      setErrorCrearCliente('La fecha de nacimiento es obligatoria');
      return;
    }
    const fechaNac = new Date(nuevoClienteForm.fechaNacimiento);
    const limiteEdad = new Date();
    limiteEdad.setFullYear(limiteEdad.getFullYear() - 18);
    if (Number.isNaN(fechaNac.getTime()) || fechaNac > limiteEdad) {
      setErrorCrearCliente('El cliente debe ser mayor de 18 años');
      return;
    }
    const sexosValidos = new Set(['MASCULINO', 'FEMENINO', 'OTRO']);
    if (!sexosValidos.has(nuevoClienteForm.sexo.trim().toUpperCase())) {
      setErrorCrearCliente('Selecciona un sexo válido del catálogo');
      return;
    }
    const estadosCivilesValidos = new Set(['SOLTERO', 'CASADO', 'DIVORCIADO', 'VIUDO', 'UNION_LIBRE']);
    if (!estadosCivilesValidos.has(nuevoClienteForm.estadoCivil.trim().toUpperCase())) {
      setErrorCrearCliente('Selecciona un estado civil válido del catálogo');
      return;
    }
    if (!nuevoClienteForm.estado.trim()) {
      setErrorCrearCliente('El estado es obligatorio');
      return;
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo) || correo.length > 120) {
      setErrorCrearCliente('Ingresa un correo electrónico válido');
      return;
    }
    if (!/^[A-Z]{4}\d{6}[HM][A-Z]{5}[0-9A-Z]\d$/.test(curp)) {
      setErrorCrearCliente('El formato de CURP es inválido (18 caracteres)');
      return;
    }
    if (!/^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$/.test(rfc)) {
      setErrorCrearCliente('El formato de RFC es inválido');
      return;
    }
    if (!/^\d{10}$/.test(tel)) {
      setErrorCrearCliente('El teléfono móvil debe tener exactamente 10 dígitos');
      return;
    }
    if (!/^\d{5}$/.test(cp)) {
      setErrorCrearCliente('El código postal debe tener exactamente 5 dígitos');
      return;
    }
    if (!Number.isFinite(ingresoNum) || ingresoNum <= 0 || ingresoNum > 10_000_000) {
      setErrorCrearCliente('Ingresa un ingreso mensual válido mayor a $0.00');
      return;
    }
    if (!/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&._#-])[A-Za-z\d@$!%*?&._#-]{8,72}$/.test(nuevoClienteForm.password)) {
      setErrorCrearCliente('La contraseña debe tener 8-72 caracteres con mayúscula, minúscula, número y símbolo (@$!%*?&._#-)');
      return;
    }

    setCreandoCliente(true);
    setErrorCrearCliente(null);
    try {
      const payload: RegistroRequest = {
        nombre,
        segundoNombre: nuevoClienteForm.segundoNombre.trim() || undefined,
        apellidoPaterno: apPat,
        apellidoMaterno: apMat,
        fechaNacimiento: nuevoClienteForm.fechaNacimiento,
        sexo: nuevoClienteForm.sexo,
        estadoCivil: nuevoClienteForm.estadoCivil,
        curp,
        rfc,
        correo,
        telefonoMovil: tel,
        domicilio: {
          calle: nuevoClienteForm.calle.trim(),
          numeroExterior: nuevoClienteForm.numeroExterior.trim(),
          colonia: nuevoClienteForm.colonia.trim(),
          municipio: nuevoClienteForm.municipio.trim(),
          estado: nuevoClienteForm.estado.trim(),
          codigoPostal: cp,
        },
        ocupacion: nuevoClienteForm.ocupacion.trim(),
        empresa: nuevoClienteForm.empresa.trim(),
        ingresoMensual: ingresoNum,
        password: nuevoClienteForm.password,
      };

      await authService.register(payload);
      setMensajeExito(`¡Cliente ${payload.nombre} ${payload.apellidoPaterno} registrado con éxito! Cuenta bancaria y tarjeta creadas.`);
      setShowCrearCliente(false);
      await cargarDatos();
    } catch (err) {
      setErrorCrearCliente(userMessage(err));
    } finally {
      setCreandoCliente(false);
    }
  }

  async function cargarDatos() {
    setLoading(true);
    setError(null);
    try {
      const [dash, users, txs] = await Promise.all([
        adminService.getDashboard(),
        adminService.getUsuarios(),
        adminService.getTransacciones(),
      ]);
      setDashboard(dash);
      setUsuarios(users);
      setTransacciones(txs);
    } catch (e) {
      setError(userMessage(e));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void cargarDatos();
  }, []);

  async function handleRecarga(e: React.FormEvent) {
    e.preventDefault();
    if (!usuarioRecarga || procesandoRecarga) return;

    const schema = montoSchema(1, 1_000_000);
    const parsed = schema.safeParse(montoRecarga);
    const errMonto = firstError(parsed);
    if (errMonto || !parsed.success) {
      setErrorRecarga(errMonto ?? 'Ingresa un monto válido entre $1.00 y $1,000,000.00');
      return;
    }
    const val = parsed.data;

    setProcesandoRecarga(true);
    setErrorRecarga(null);
    try {
      const actualizado = await adminService.recargarSaldo(usuarioRecarga.id, val);
      setUsuarios((prev) => prev.map((u) => (u.id === actualizado.id ? actualizado : u)));
      setMensajeExito(`Saldo recargado exitosamente. Se abonaron ${formatMoney(val)} a ${actualizado.correo}. Nuevo saldo: ${formatMoney(actualizado.saldo)}`);
      setUsuarioRecarga(null);
      setMontoRecarga('');
      // Actualizar dashboard
      void adminService.getDashboard().then(setDashboard).catch(() => {});
    } catch (err) {
      setErrorRecarga(userMessage(err));
    } finally {
      setProcesandoRecarga(false);
    }
  }

  async function handleRegenerarPin(u: AdminUsuario) {
    try {
      const res = await adminService.regenerarPin(u.id);
      setUsuarios((prev) =>
        prev.map((item) => (item.id === u.id ? { ...item, pinSeguridad: res.pinSeguridad } : item))
      );
      setMensajeExito(`Nuevo PIN de seguridad generado para ${u.correo}: ${res.pinSeguridad}`);
    } catch (err) {
      setError(userMessage(err));
    }
  }

  async function handleToggleEstado(u: AdminUsuario) {
    const nuevoEstado = !u.activo;
    const confirmMsg = nuevoEstado
      ? `¿Estás seguro de DAR DE ALTA y reactivar a ${u.correo}? Podrá volver a iniciar sesión y realizar transacciones.`
      : `¿Estás seguro de DAR DE BAJA a ${u.correo}? Se suspenderá su acceso, cuentas y no podrá realizar pagos ni iniciar sesión.`;
    if (!window.confirm(confirmMsg)) return;

    try {
      const actualizado = await adminService.cambiarEstadoUsuario(u.id, nuevoEstado);
      setUsuarios((prev) => prev.map((item) => (item.id === actualizado.id ? actualizado : item)));
      setMensajeExito(`Usuario ${u.correo} ${nuevoEstado ? 'dado de ALTA exitosamente' : 'dado de BAJA exitosamente'}`);
    } catch (err) {
      setError(userMessage(err));
    }
  }

  function copiarPin(id: number, pin: string) {
    if (!navigator.clipboard?.writeText) return;
    void navigator.clipboard.writeText(pin).then(() => {
      setPinCopiadoId(id);
      setTimeout(() => setPinCopiadoId(null), 2500);
    }).catch(() => {});
  }

  const usuariosFiltrados = usuarios.filter((u) => {
    const q = busqueda.toLowerCase().trim();
    if (!q) return true;
    return (
      u.correo.toLowerCase().includes(q) ||
      u.nombreCliente.toLowerCase().includes(q) ||
      (u.numCuenta && u.numCuenta.includes(q))
    );
  });

  const txFiltradas = transacciones.filter((t) => {
    if (filtroTx === 'TODAS') return true;
    if (filtroTx === 'EXITOSA') return t.estatus === 'EXITOSA';
    if (filtroTx === 'FALLIDA') return t.estatus !== 'EXITOSA';
    return true;
  });

  if (loading) return <Loading />;

  return (
    <div style={{ maxWidth: '1200px', margin: '0 auto', padding: '1.5rem 1rem' }}>
      <header style={{ marginBottom: '2rem' }}>
        <h1 style={{ fontSize: '1.875rem', fontWeight: 800, color: '#0f172a', margin: 0 }}>
          Panel de Administración Hasani Pay
        </h1>
        <p style={{ color: '#64748b', marginTop: '0.25rem', fontSize: '1rem' }}>
          Gestión centralizada de usuarios, saldos, validaciones, transacciones y PINs de seguridad
        </p>
      </header>

      {mensajeExito && (
        <div
          style={{
            background: '#ecfdf5',
            border: '1px solid #a7f3d0',
            color: '#065f46',
            padding: '1rem',
            borderRadius: '8px',
            marginBottom: '1.5rem',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
          }}
        >
          <span>{mensajeExito}</span>
          <button
            type="button"
            onClick={() => setMensajeExito(null)}
            style={{ background: 'none', border: 'none', cursor: 'pointer', fontWeight: 700, color: '#065f46' }}
          >
            ✕
          </button>
        </div>
      )}

      {error && (
        <div
          style={{
            background: '#fef2f2',
            border: '1px solid #fecaca',
            color: '#991b1b',
            padding: '1rem',
            borderRadius: '8px',
            marginBottom: '1.5rem',
          }}
        >
          {error}
        </div>
      )}

      {/* KPI CARDS */}
      {dashboard && (
        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))',
            gap: '1rem',
            marginBottom: '2rem',
          }}
        >
          <div className="card" style={{ padding: '1.25rem' }}>
            <span style={{ fontSize: '0.875rem', color: '#64748b', fontWeight: 600 }}>Total de Usuarios</span>
            <div style={{ fontSize: '1.75rem', fontWeight: 800, color: '#0f172a', marginTop: '0.25rem' }}>
              {dashboard.totalUsuarios}
            </div>
            <span style={{ fontSize: '0.8rem', color: '#16a34a' }}>Registrados en el sistema</span>
          </div>
          <div className="card" style={{ padding: '1.25rem' }}>
            <span style={{ fontSize: '0.875rem', color: '#64748b', fontWeight: 600 }}>Saldo Total en Cuentas</span>
            <div style={{ fontSize: '1.75rem', fontWeight: 800, color: '#0f172a', marginTop: '0.25rem' }}>
              {formatMoney(dashboard.saldoTotalSistema)}
            </div>
            <span style={{ fontSize: '0.8rem', color: '#64748b' }}>Fondos totales disponibles</span>
          </div>
          <div className="card" style={{ padding: '1.25rem' }}>
            <span style={{ fontSize: '0.875rem', color: '#64748b', fontWeight: 600 }}>Total Transacciones</span>
            <div style={{ fontSize: '1.75rem', fontWeight: 800, color: '#0f172a', marginTop: '0.25rem' }}>
              {dashboard.totalTransacciones}
            </div>
            <span style={{ fontSize: '0.8rem', color: '#64748b' }}>Operaciones registradas</span>
          </div>
          <div className="card" style={{ padding: '1.25rem' }}>
            <span style={{ fontSize: '0.875rem', color: '#64748b', fontWeight: 600 }}>Operaciones Exitosas</span>
            <div style={{ fontSize: '1.75rem', fontWeight: 800, color: '#16a34a', marginTop: '0.25rem' }}>
              {dashboard.transaccionesExitosas}
            </div>
            <span style={{ fontSize: '0.8rem', color: '#16a34a' }}>Aprobadas por GestoPago / Banco</span>
          </div>
        </div>
      )}

      {/* SECCIÓN 1: USUARIOS Y DATOS */}
      <section className="card" style={{ padding: '1.5rem', marginBottom: '2.5rem' }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.25rem', flexWrap: 'wrap', gap: '0.75rem' }}>
          <div>
            <h2 style={{ fontSize: '1.25rem', fontWeight: 700, margin: 0, color: '#0f172a' }}>
              Datos de Usuarios y Cuentas
            </h2>
            <p style={{ margin: '0.25rem 0 0 0', color: '#64748b', fontSize: '0.875rem' }}>
              Visualiza número de tarjeta, saldo disponible y PIN de seguridad para pruebas
            </p>
          </div>
          <div style={{ display: 'flex', gap: '0.75rem', alignItems: 'center', flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-primary"
              onClick={() => {
                llenarDatosPruebaCliente();
                setErrorCrearCliente(null);
                setShowCrearCliente(true);
              }}
              style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', whiteSpace: 'nowrap' }}
            >
              <span>+</span> Agregar Nuevo Cliente
            </button>
            <input
              type="text"
              placeholder="Buscar por correo, cliente o cuenta..."
              value={busqueda}
              onChange={(e) => setBusqueda(e.target.value)}
              style={{ maxWidth: '320px', padding: '0.5rem 0.75rem' }}
            />
          </div>
        </div>

        <div style={{ overflowX: 'auto' }}>
          <table style={{ width: '100%', borderCollapse: 'collapse', textAlign: 'left', fontSize: '0.9rem' }}>
            <thead>
              <tr style={{ borderBottom: '2px solid #e2e8f0', color: '#475569', background: '#f8fafc' }}>
                <th style={{ padding: '0.75rem' }}>ID</th>
                <th style={{ padding: '0.75rem' }}>Usuario / Correo</th>
                <th style={{ padding: '0.75rem' }}>Cliente</th>
                <th style={{ padding: '0.75rem' }}>Tarjeta / Cuenta</th>
                <th style={{ padding: '0.75rem' }}>Saldo Actual</th>
                <th style={{ padding: '0.75rem' }}>PIN de Seguridad Activo</th>
                <th style={{ padding: '0.75rem' }}>Rol</th>
                <th style={{ padding: '0.75rem' }}>Estatus</th>
                <th style={{ padding: '0.75rem', textAlign: 'center' }}>Acciones</th>
              </tr>
            </thead>
            <tbody>
              {usuariosFiltrados.map((u) => (
                <tr key={u.id} style={{ borderBottom: '1px solid #e2e8f0' }}>
                  <td style={{ padding: '0.75rem', fontWeight: 600 }}>{u.id}</td>
                  <td style={{ padding: '0.75rem', fontWeight: 500, color: '#0f172a' }}>{u.correo}</td>
                  <td style={{ padding: '0.75rem', color: '#334155' }}>{u.nombreCliente}</td>
                  <td style={{ padding: '0.75rem', fontFamily: 'monospace', fontWeight: 600, color: '#1e293b' }}>
                    {u.numCuenta ?? 'Sin cuenta'}
                  </td>
                  <td style={{ padding: '0.75rem', fontWeight: 700, color: '#047857' }}>
                    {formatMoney(u.saldo)}
                  </td>
                  <td style={{ padding: '0.75rem' }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                      <span
                        style={{
                          background: '#f1f5f9',
                          border: '1px solid #cbd5e1',
                          borderRadius: '4px',
                          padding: '0.2rem 0.5rem',
                          fontFamily: 'monospace',
                          fontWeight: 700,
                          fontSize: '1rem',
                          letterSpacing: '1px',
                          color: '#0f172a',
                        }}
                      >
                        {u.pinSeguridad}
                      </span>
                      <button
                        type="button"
                        className="btn"
                        style={{ padding: '0.2rem 0.5rem', fontSize: '0.75rem' }}
                        onClick={() => copiarPin(u.id, u.pinSeguridad)}
                      >
                        {pinCopiadoId === u.id ? '¡Copiado!' : 'Copiar'}
                      </button>
                      <button
                        type="button"
                        className="btn"
                        title="Regenerar PIN aleatorio"
                        style={{ padding: '0.25rem 0.55rem', fontSize: '0.75rem' }}
                        onClick={() => void handleRegenerarPin(u)}
                      >
                        Regenerar
                      </button>
                    </div>
                  </td>
                  <td style={{ padding: '0.75rem' }}>
                    <span
                      style={{
                        padding: '0.2rem 0.5rem',
                        borderRadius: '4px',
                        fontSize: '0.75rem',
                        fontWeight: 700,
                        background: u.rol === 'ADMIN' ? '#dbeafe' : '#f1f5f9',
                        color: u.rol === 'ADMIN' ? '#1e40af' : '#475569',
                      }}
                    >
                      {u.rol}
                    </span>
                  </td>
                  <td style={{ padding: '0.75rem' }}>
                    <span
                      style={{
                        padding: '0.2rem 0.5rem',
                        borderRadius: '4px',
                        fontSize: '0.75rem',
                        fontWeight: 700,
                        background: u.activo ? '#dcfce7' : '#fee2e2',
                        color: u.activo ? '#15803d' : '#dc2626',
                        border: `1px solid ${u.activo ? '#86efac' : '#fca5a5'}`,
                      }}
                    >
                      {u.activo ? 'ACTIVO' : 'BAJA'}
                    </span>
                  </td>
                  <td style={{ padding: '0.75rem', textAlign: 'center' }}>
                    <div style={{ display: 'flex', gap: '0.4rem', justifyContent: 'center', flexWrap: 'wrap' }}>
                      <button
                        type="button"
                        className="btn btn-primary"
                        style={{ padding: '0.35rem 0.65rem', fontSize: '0.8rem' }}
                        onClick={() => {
                          setUsuarioRecarga(u);
                          setMontoRecarga('500');
                          setErrorRecarga(null);
                        }}
                      >
                        + Recargar
                      </button>
                      <button
                        type="button"
                        className="btn"
                        style={{
                          padding: '0.35rem 0.65rem',
                          fontSize: '0.8rem',
                          fontWeight: 700,
                          background: u.activo ? '#fef2f2' : '#f0fdf4',
                          color: u.activo ? '#b91c1c' : '#15803d',
                          border: `1px solid ${u.activo ? '#fca5a5' : '#86efac'}`,
                          cursor: 'pointer',
                        }}
                        onClick={() => void handleToggleEstado(u)}
                      >
                        {u.activo ? 'Dar de Baja' : 'Dar de Alta'}
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      {/* SECCIÓN 2: HISTORIAL GLOBAL DE TRANSACCIONES */}
      <section className="card" style={{ padding: '1.5rem' }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '1.25rem', flexWrap: 'wrap', gap: '0.75rem' }}>
          <div>
            <h2 style={{ fontSize: '1.25rem', fontWeight: 700, margin: 0, color: '#0f172a' }}>
              Historial General de Transacciones
            </h2>
            <p style={{ margin: '0.25rem 0 0 0', color: '#64748b', fontSize: '0.875rem' }}>
              Auditoría completa de compras, recargas y transacciones en tiempo real
            </p>
          </div>
          <div style={{ display: 'flex', gap: '0.5rem' }}>
            {['TODAS', 'EXITOSA', 'FALLIDA'].map((filtro) => (
              <button
                key={filtro}
                type="button"
                className={`btn ${filtroTx === filtro ? 'btn-primary' : ''}`}
                style={{ padding: '0.35rem 0.75rem', fontSize: '0.85rem' }}
                onClick={() => setFiltroTx(filtro)}
              >
                {filtro}
              </button>
            ))}
          </div>
        </div>

        <div style={{ overflowX: 'auto' }}>
          <table style={{ width: '100%', borderCollapse: 'collapse', textAlign: 'left', fontSize: '0.875rem' }}>
            <thead>
              <tr style={{ borderBottom: '2px solid #e2e8f0', color: '#475569', background: '#f8fafc' }}>
                <th style={{ padding: '0.75rem' }}>Folio / ID</th>
                <th style={{ padding: '0.75rem' }}>Fecha</th>
                <th style={{ padding: '0.75rem' }}>Cuenta</th>
                <th style={{ padding: '0.75rem' }}>Referencia</th>
                <th style={{ padding: '0.75rem' }}>Monto</th>
                <th style={{ padding: '0.75rem' }}>Estatus</th>
                <th style={{ padding: '0.75rem' }}>Detalle</th>
              </tr>
            </thead>
            <tbody>
              {txFiltradas.length === 0 ? (
                <tr>
                  <td colSpan={7} style={{ padding: '1.5rem', textAlign: 'center', color: '#94a3b8' }}>
                    No se encontraron transacciones con el filtro seleccionado
                  </td>
                </tr>
              ) : (
                txFiltradas.map((t) => (
                  <tr key={t.id} style={{ borderBottom: '1px solid #e2e8f0' }}>
                    <td style={{ padding: '0.75rem', fontWeight: 600, fontFamily: 'monospace' }}>
                      {t.folio}
                    </td>
                    <td style={{ padding: '0.75rem', color: '#64748b' }}>
                      {new Date(t.fechaCreacion).toLocaleString()}
                    </td>
                    <td style={{ padding: '0.75rem', fontFamily: 'monospace' }}>{t.numeroCuenta}</td>
                    <td style={{ padding: '0.75rem', fontWeight: 500 }}>{t.telefonoReferencia}</td>
                    <td style={{ padding: '0.75rem', fontWeight: 700 }}>{formatMoney(t.precio)}</td>
                    <td style={{ padding: '0.75rem' }}>
                      <span
                        style={{
                          padding: '0.2rem 0.5rem',
                          borderRadius: '4px',
                          fontSize: '0.75rem',
                          fontWeight: 700,
                          background: t.estatus === 'EXITOSA' ? '#dcfce7' : '#fee2e2',
                          color: t.estatus === 'EXITOSA' ? '#15803d' : '#b91c1c',
                        }}
                      >
                        {t.estatus}
                      </span>
                    </td>
                    <td style={{ padding: '0.75rem', color: '#64748b', fontSize: '0.8rem' }}>
                      {t.mensaje || t.autorizacion || 'Procesada correctamente'}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </section>

      {/* MODAL RECARGA DE SALDO */}
      {usuarioRecarga && (
        <Dialog
          title={`Recargar Saldo a ${usuarioRecarga.correo}`}
          onClose={() => setUsuarioRecarga(null)}
          actions={
            <>
              <button
                type="button"
                className="btn"
                onClick={() => setUsuarioRecarga(null)}
                disabled={procesandoRecarga}
              >
                Cancelar
              </button>
              <button
                type="button"
                className="btn btn-primary"
                onClick={(e) => void handleRecarga(e)}
                disabled={procesandoRecarga}
              >
                {procesandoRecarga ? 'Aplicando recarga…' : 'Confirmar Recarga'}
              </button>
            </>
          }
        >
          <div style={{ padding: '0.5rem 0' }}>
            <p style={{ margin: '0 0 1rem 0', color: '#475569' }}>
              Cliente: <strong>{usuarioRecarga.nombreCliente}</strong> (Cuenta: <strong>{usuarioRecarga.numCuenta}</strong>)
            </p>
            <p style={{ margin: '0 0 1rem 0', color: '#475569' }}>
              Saldo actual: <strong style={{ color: '#047857' }}>{formatMoney(usuarioRecarga.saldo)}</strong>
            </p>

            <label htmlFor="montoRecarga" style={{ display: 'block', fontWeight: 600, marginBottom: '0.25rem' }}>
              Monto a recargar ($ MXN)
            </label>
            <input
              id="montoRecarga"
              type="number"
              min="1"
              step="any"
              value={montoRecarga}
              onChange={(e) => setMontoRecarga(e.target.value)}
              placeholder="Ej. 1000.00"
              style={{ width: '100%', padding: '0.65rem', fontSize: '1.1rem' }}
              autoFocus
            />

            {errorRecarga && (
              <div
                style={{
                  color: '#b91c1c',
                  background: '#fef2f2',
                  border: '1px solid #fecaca',
                  padding: '0.5rem',
                  borderRadius: '4px',
                  marginTop: '0.75rem',
                  fontSize: '0.875rem',
                }}
              >
                {errorRecarga}
              </div>
            )}
          </div>
        </Dialog>
      )}

      {showCrearCliente && (
        <Dialog
          wide
          title="Alta de Nuevo Cliente y Cuenta Bancaria"
          onClose={() => setShowCrearCliente(false)}
          actions={
            <div style={{ display: 'flex', justifyContent: 'space-between', width: '100%', alignItems: 'center' }}>
              <button
                type="button"
                className="btn"
                onClick={llenarDatosPruebaCliente}
                disabled={creandoCliente}
                style={{ fontSize: '0.85rem' }}
              >
                Llenar Datos de Prueba
              </button>
              <div style={{ display: 'flex', gap: '0.5rem' }}>
                <button
                  type="button"
                  className="btn"
                  onClick={() => setShowCrearCliente(false)}
                  disabled={creandoCliente}
                >
                  Cancelar
                </button>
                <button
                  type="button"
                  className="btn btn-primary"
                  onClick={(e) => void handleCrearCliente(e)}
                  disabled={creandoCliente}
                >
                  {creandoCliente ? 'Creando Cliente…' : 'Crear y Activar Cliente'}
                </button>
              </div>
            </div>
          }
        >
          <form onSubmit={(e) => void handleCrearCliente(e)} style={{ maxHeight: '70vh', overflowY: 'auto', paddingRight: '0.5rem' }}>
            {errorCrearCliente && (
              <div
                style={{
                  color: '#b91c1c',
                  background: '#fef2f2',
                  border: '1px solid #fecaca',
                  padding: '0.75rem',
                  borderRadius: '6px',
                  marginBottom: '1rem',
                  fontSize: '0.875rem',
                }}
              >
                {errorCrearCliente}
              </div>
            )}

            {/* SECCIÓN 1: DATOS PERSONALES */}
            <div className="modal-section">
            <h4 className="modal-section-title">
              <span className="modal-step-badge">1</span> Datos Personales
            </h4>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(210px, 1fr))', gap: '0.85rem' }}>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Nombre *</label>
                <input
                  type="text"
                  required
                  maxLength={50}
                  value={nuevoClienteForm.nombre}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, nombre: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Segundo Nombre (opcional)</label>
                <input
                  type="text"
                  maxLength={50}
                  value={nuevoClienteForm.segundoNombre}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, segundoNombre: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Apellido Paterno *</label>
                <input
                  type="text"
                  required
                  maxLength={50}
                  value={nuevoClienteForm.apellidoPaterno}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, apellidoPaterno: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Apellido Materno *</label>
                <input
                  type="text"
                  required
                  maxLength={50}
                  value={nuevoClienteForm.apellidoMaterno}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, apellidoMaterno: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Fecha de Nacimiento *</label>
                <input
                  type="date"
                  required
                  value={nuevoClienteForm.fechaNacimiento}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, fechaNacimiento: e.target.value })}
                  style={{ width: '100%', padding: '0.4rem 0.6rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Sexo *</label>
                <select
                  value={nuevoClienteForm.sexo}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, sexo: e.target.value })}
                  style={{ width: '100%', padding: '0.4rem 0.6rem' }}
                >
                  {SEXOS.map((s) => (
                    <option key={s.value} value={s.value}>
                      {s.label}
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Estado Civil *</label>
                <select
                  value={nuevoClienteForm.estadoCivil}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, estadoCivil: e.target.value })}
                  style={{ width: '100%', padding: '0.4rem 0.6rem' }}
                >
                  {ESTADOS_CIVILES.map((ec) => (
                    <option key={ec.value} value={ec.value}>
                      {ec.label}
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>CURP (18 dígitos) *</label>
                <input
                  type="text"
                  required
                  maxLength={18}
                  value={nuevoClienteForm.curp}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, curp: e.target.value.toUpperCase() })}
                  style={{ width: '100%', padding: '0.4rem 0.6rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>RFC (12-13 caracteres) *</label>
                <input
                  type="text"
                  required
                  maxLength={13}
                  value={nuevoClienteForm.rfc}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, rfc: e.target.value.toUpperCase() })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
            </div>
            </div>

            {/* SECCIÓN 2: CONTACTO */}
            <div className="modal-section">
            <h4 className="modal-section-title">
              <span className="modal-step-badge">2</span> Datos de Contacto
            </h4>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(210px, 1fr))', gap: '0.85rem' }}>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Correo Electrónico *</label>
                <input
                  type="email"
                  required
                  maxLength={120}
                  value={nuevoClienteForm.correo}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, correo: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Teléfono Móvil (10 dígitos) *</label>
                <input
                  type="tel"
                  required
                  maxLength={10}
                  value={nuevoClienteForm.telefonoMovil}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, telefonoMovil: e.target.value.replace(/\D/g, '') })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
            </div>
            </div>

            {/* SECCIÓN 3: DOMICILIO */}
            <div className="modal-section">
            <h4 className="modal-section-title">
              <span className="modal-step-badge">3</span> Domicilio
            </h4>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(190px, 1fr))', gap: '0.85rem' }}>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Calle *</label>
                <input
                  type="text"
                  required
                  maxLength={120}
                  value={nuevoClienteForm.calle}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, calle: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Número Exterior *</label>
                <input
                  type="text"
                  required
                  maxLength={20}
                  value={nuevoClienteForm.numeroExterior}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, numeroExterior: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Colonia *</label>
                <input
                  type="text"
                  required
                  maxLength={100}
                  value={nuevoClienteForm.colonia}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, colonia: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Municipio / Alcaldía *</label>
                <input
                  type="text"
                  required
                  maxLength={100}
                  value={nuevoClienteForm.municipio}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, municipio: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Estado *</label>
                <select
                  value={nuevoClienteForm.estado}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, estado: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                >
                  <option value="">Selecciona un estado…</option>
                  {ESTADOS_MEXICO.map((edo) => (
                    <option key={edo} value={edo}>
                      {edo}
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Código Postal (5 dígitos) *</label>
                <input
                  type="text"
                  required
                  maxLength={5}
                  value={nuevoClienteForm.codigoPostal}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, codigoPostal: e.target.value.replace(/\D/g, '') })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
            </div>
            </div>

            {/* SECCIÓN 4: INFORMACIÓN LABORAL Y SEGURIDAD */}
            <div className="modal-section" style={{ marginBottom: 0 }}>
            <h4 className="modal-section-title">
              <span className="modal-step-badge">4</span> Laboral y Seguridad
            </h4>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(210px, 1fr))', gap: '0.85rem' }}>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Ocupación *</label>
                <input
                  type="text"
                  required
                  maxLength={80}
                  value={nuevoClienteForm.ocupacion}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, ocupacion: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Empresa *</label>
                <input
                  type="text"
                  required
                  maxLength={100}
                  value={nuevoClienteForm.empresa}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, empresa: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Ingreso Mensual ($ MXN) *</label>
                <input
                  type="number"
                  required
                  min="1"
                  step="0.01"
                  value={nuevoClienteForm.ingresoMensual}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, ingresoMensual: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem' }}
                />
              </div>
              <div>
                <label htmlFor="admin-cli-pwd" style={{ display: 'block', fontSize: '0.8rem', fontWeight: 600, color: '#475569' }}>Contraseña Inicial *</label>
                <PasswordInput
                  id="admin-cli-pwd"
                  required
                  maxLength={72}
                  value={nuevoClienteForm.password}
                  onChange={(e) => setNuevoClienteForm({ ...nuevoClienteForm, password: e.target.value })}
                  style={{ width: '100%', padding: '0.45rem 0.65rem', fontFamily: 'monospace' }}
                />
              </div>
            </div>
            </div>
          </form>
        </Dialog>
      )}
    </div>
  );
}
