import { apiClient } from '../core/apiClient';
import { config } from '../core/config';
import type { LoginRequest, LoginResponse, VerifyResponse } from '../domain/types';

export interface RegistroRequest {
  nombre: string;
  segundoNombre?: string;
  apellidoPaterno: string;
  apellidoMaterno: string;
  fechaNacimiento: string;
  sexo: string;
  estadoCivil: string;
  curp: string;
  rfc: string;
  correo: string;
  telefonoMovil?: string;
  domicilio: {
    calle: string;
    numeroExterior: string;
    colonia: string;
    municipio: string;
    estado: string;
    codigoPostal: string;
  };
  ocupacion: string;
  empresa: string;
  ingresoMensual: number;
  password: string;
}

export interface CodigoPostalInfo {
  codigoPostal: string;
  estado: string;
  municipio: string;
  colonias: string[];
  calles: string[];
  callesPorColonia?: Record<string, string[]>;
}

const COLONIAS_BASE = [
  'Ampliación Granada', 'Benito Juárez', 'Condesa', 'Crédito Constructor',
  'Cuauhtémoc', 'Del Carmen', 'Del Valle Centro', 'Del Valle Norte',
  'Del Valle Sur', 'Doctores', 'Granada', 'Insurgentes Mixcoac', 'Juárez',
  'Lomas de Chapultepec', 'Nápoles', 'Narvarte Oriente', 'Narvarte Poniente',
  'Polanco', 'Roma Norte', 'Roma Sur', 'San José Insurgentes',
  'San Pedro de los Pinos', 'Santa María la Ribera', 'Tlacoquemécatl'
];

const COLONIAS_MUNICIPIO_DICT: Record<string, string[]> = {
  cuauhtemoc: [
    'Juárez', 'Cuauhtémoc', 'Roma Norte', 'Roma Sur', 'Condesa',
    'Hipódromo Condesa', 'Hipódromo', 'Centro', 'Doctores',
    'Santa María la Ribera', 'San Rafael', 'Tabacalera', 'Buenavista',
    'Obrera', 'Peralvillo', 'Morelos', 'Paulino Navarro', 'Vista Alegre',
    'Asturias', 'Tránsito', 'Esperanza', 'Algarín', 'Valle Gómez',
    'Ex Hipódromo de Peralvillo', 'Atlampa', 'San Simón Tolnáhuac',
    'Maza', 'Felipe Pescador', 'Nonoalco Tlatelolco'
  ],
  'benito juarez': [
    'Crédito Constructor', 'San José Insurgentes', 'Actipan', 'Del Valle Centro',
    'Del Valle Norte', 'Del Valle Sur', 'Nápoles', 'Narvarte Oriente',
    'Narvarte Poniente', 'Insurgentes Mixcoac', 'San Pedro de los Pinos',
    'Tlacoquemécatl', 'Santa Cruz Atoyac', 'Portales', 'Portales Norte',
    'Portales Sur', 'Portales Oriente', 'Álamos', 'Postal', 'Moderna',
    'Nativitas', 'Niños Héroes', 'San Simón Ticumac', 'Letrán Valle'
  ],
  'miguel hidalgo': [
    'Polanco', 'Granada', 'Ampliación Granada', 'Lomas de Chapultepec',
    'Bosques de las Lomas', 'Anzures', 'Verónica Anzures', 'Tacubaya',
    'Escandón I Sección', 'Escandón II Sección', 'San Miguel Chapultepec'
  ],
  'san felipe': [
    'Centro', 'La Joya', 'San Antonio', 'Arboledas', 'Los Reyes', 'San Juan',
    'El Cerrito', 'Valle Dorado', 'La Cruz', 'Santa Anita', 'Guadalupe',
    'San Miguel', 'Independencia', 'Obregón', 'El Caracol'
  ],
  leon: [
    'Centro', 'Campestre', 'Jardines del Moral', 'León Moderno', 'Andrade', 'Panorama',
    'San Jerónimo', 'Gran Jardín', 'Valle del Campestre', 'La Martinica', 'Bugambilias'
  ],
  irapuato: [
    'Centro', 'Las Reynas', 'Villas de Irapuato', 'La Hacienda', 'San Pedro', 'Colón',
    'Plutarco Elías Calles', 'La Pradera', 'Campestre Irapuato'
  ],
  celaya: [
    'Centro', 'Alameda', 'Las Fuentes', 'Arboledas', 'Residencial Celaya', 'Renacimiento',
    'El Vergel', 'Campestre', 'San Antonio', 'Girasoles'
  ],
  guadalajara: [
    'Centro', 'Americana', 'Ladrón de Guevara', 'Arcos Vallarta', 'Providencia',
    'Moderna', 'Chapultepec Country', 'Lafayette', 'Oblatos', 'Santa Teresita'
  ],
  zapopan: [
    'Puerta de Hierro', 'Valle Real', 'Ciudad Granja', 'Jardines Vallarta', 'Lomas del Valle',
    'Paseos del Sol', 'La Estancia', 'Chapalita Zapopan', 'Santa Margarita'
  ],
  monterrey: [
    'Centro', 'Obrera', 'Independencia', 'Mitras Centro', 'Mitras Norte', 'Mitras Sur',
    'Cumbres', 'San Jerónimo', 'Obispado', 'Tecnológico', 'Bella Vista'
  ],
  puebla: [
    'Centro Histórico', 'El Carmen', 'La Paz', 'Anzures', 'Humboldt', 'San Manuel'
  ],
  queretaro: [
    'Centro Histórico', 'Álamos', 'Juriquilla', 'El Campanario', 'Carretas', 'Cimatario'
  ],
  toluca: [
    'Centro', 'San Sebastián', 'La Merced', 'San Bernardino', 'Universidad'
  ],
};

function resolverCpOffline(cp: string): CodigoPostalInfo {
  let estado = 'Ciudad de México';
  let municipio = 'Cuauhtémoc';
  let calles = ['Av. Paseo de la Reforma', 'Calle Florencia', 'Calle Hamburgo', 'Calle Londres', 'Calle Génova'];

  if (cp === '06600') {
    estado = 'Ciudad de México';
    municipio = 'Cuauhtémoc';
  } else if (cp === '03940' || cp === '03100') {
    estado = 'Ciudad de México';
    municipio = 'Benito Juárez';
    calles = ['Av. Insurgentes Sur', 'Calle Minerva', 'Calle Hera', 'Calle Ceres', 'Río Mixcoac'];
  } else if (cp === '37600') {
    estado = 'Guanajuato';
    municipio = 'San Felipe';
    calles = ['Av. Colón', 'Calle Hidalgo', 'Calle Juárez', 'Calle Morelos', 'Calle Allende'];
  } else if (cp.startsWith('37')) {
    estado = 'Guanajuato';
    municipio = 'León';
    calles = ['Blvd. Adolfo López Mateos', 'Blvd. Campestre', 'Calle Madero'];
  } else if (cp.startsWith('44')) {
    estado = 'Jalisco';
    municipio = 'Guadalajara';
    calles = ['Av. Vallarta', 'Av. Juárez', 'Av. Chapultepec'];
  } else if (cp.startsWith('64')) {
    estado = 'Nuevo León';
    municipio = 'Monterrey';
    calles = ['Av. Constitución', 'Av. Benito Juárez', 'Av. Cuauhtémoc'];
  }

  const munKey = municipio.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
  const colonias = COLONIAS_MUNICIPIO_DICT[munKey] || COLONIAS_BASE;
  const callesPorColonia: Record<string, string[]> = {};
  for (const c of colonias) {
    callesPorColonia[c] = calles;
  }

  return {
    codigoPostal: cp,
    estado,
    municipio,
    colonias,
    calles,
    callesPorColonia,
  };
}

export const authService = {
  getColonias: async () => {
    try {
      const res = await apiClient.get<string[]>('/clientes/colonias', { auth: false, timeoutMs: 2500 });
      if (Array.isArray(res) && res.length > 0) return res;
    } catch {}
    return COLONIAS_BASE;
  },

  getColoniasPorMunicipio: async (municipio: string) => {
    try {
      const res = await apiClient.get<string[]>(`/clientes/colonias/municipio/${encodeURIComponent(municipio)}`, { auth: false, timeoutMs: 2500 });
      if (Array.isArray(res) && res.length > 0) return res;
    } catch {}
    const munKey = municipio.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
    for (const key of Object.keys(COLONIAS_MUNICIPIO_DICT)) {
      if (munKey.includes(key) || key.includes(munKey)) {
        return COLONIAS_MUNICIPIO_DICT[key];
      }
    }
    return COLONIAS_BASE;
  },

  getOcupaciones: async () => {
    try {
      const res = await apiClient.get<string[]>('/clientes/ocupaciones', { auth: false, timeoutMs: 2500 });
      if (Array.isArray(res) && res.length > 0) return res;
    } catch {}
    return [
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
    ];
  },

  getCodigoPostalInfo: async (cp: string) => {
    try {
      const res = await apiClient.get<CodigoPostalInfo>(`/clientes/codigo-postal/${encodeURIComponent(cp)}`, { auth: false, timeoutMs: 2500 });
      if (res && res.colonias && res.colonias.length > 0) return res;
    } catch {}
    return resolverCpOffline(cp);
  },

  checkDisponibilidad: async (params: { correo?: string; curp?: string; rfc?: string }) => {
    const query = new URLSearchParams();
    if (params.correo?.trim()) query.set('correo', params.correo.trim());
    if (params.curp?.trim()) query.set('curp', params.curp.trim().toUpperCase());
    if (params.rfc?.trim()) query.set('rfc', params.rfc.trim().toUpperCase());
    const qs = query.toString();
    if (!qs) return {} as { correoDisponible?: boolean; curpDisponible?: boolean; rfcDisponible?: boolean };
    return apiClient.get<{ correoDisponible?: boolean; curpDisponible?: boolean; rfcDisponible?: boolean }>(
      `/clientes/disponibilidad?${qs}`,
      { auth: false, timeoutMs: 3500 },
    );
  },

  register: (body: RegistroRequest) =>
    apiClient.post<unknown>('/clientes', body, { auth: false }),

  login: (correo: string, password: string, forzarCierreSesion?: boolean) => {
    const body: LoginRequest = {
      correo: correo.trim(),
      password,
      plataforma: config.plataforma,
      ...(forzarCierreSesion ? { forzarCierreSesion: true } : {}),
    };
    return apiClient.post<LoginResponse>('/auth/login', body, { auth: false });
  },

  verify: (challengeId: string, codigoOtp: string) =>
    apiClient.post<VerifyResponse>(
      '/auth/2fa/verify',
      { challengeId, codigoOtp, plataforma: config.plataforma },
      { auth: false },
    ),

  forgotPassword: (correo: string) =>
    apiClient.post<{ mensaje?: string }>('/auth/password/forgot', { correo: correo.trim() }, { auth: false }),

  resetPassword: (correo: string, codigo: string, nuevaPassword: string) =>
    apiClient.post<{ mensaje?: string }>(
      '/auth/password/reset',
      { correo: correo.trim(), codigo, nuevaPassword },
      { auth: false },
    ),

  sessionStatus: () => apiClient.get<{ activa: boolean; mensaje?: string }>('/auth/session-status', { timeoutMs: 3_000 }),

  logout: () => apiClient.post<void>('/auth/logout', undefined, { timeoutMs: 2_000 }),
};
