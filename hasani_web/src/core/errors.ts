export type ErrorKind =
  | 'session' // 401 SESION_INVALIDA / TOKEN_EXPIRADO
  | 'credentials'
  | 'otp'
  | 'otp_blocked'
  | 'session_active' // 409
  | 'rate_limit'
  | 'validation'
  | 'forbidden'
  | 'not_found'
  | 'server'
  | 'network'
  | 'timeout'
  | 'unknown';

export class AppError extends Error {
  readonly kind: ErrorKind;
  readonly status?: number;
  readonly codigo?: string;
  readonly detalles?: Record<string, unknown>;

  constructor(
    kind: ErrorKind,
    message: string,
    opts: { status?: number; codigo?: string; detalles?: Record<string, unknown> } = {},
  ) {
    super(message);
    this.name = 'AppError';
    this.kind = kind;
    this.status = opts.status;
    this.codigo = opts.codigo;
    this.detalles = opts.detalles;
  }
}

export const isAppError = (e: unknown): e is AppError => e instanceof AppError;

const BY_CODE: Record<string, ErrorKind> = {
  SESION_ACTIVA: 'session_active',
  SESION_INVALIDA: 'session',
  TOKEN_EXPIRADO: 'session',
  CREDENCIALES_INVALIDAS: 'credentials',
  OTP_INVALIDO: 'otp',
  OTP_BLOQUEADO: 'otp_blocked',
  DEMASIADAS_SOLICITUDES: 'rate_limit',
  VALIDACION: 'validation',
  NO_ENCONTRADO: 'not_found',
  ERROR_INTERNO: 'server',
};

const DEFAULT_MESSAGES: Record<ErrorKind, string> = {
  session: 'Tu sesión ya no es válida. Inicia sesión de nuevo.',
  credentials: 'Correo o contraseña incorrectos.',
  otp: 'Código incorrecto o expirado.',
  otp_blocked: 'Demasiados intentos. Vuelve a iniciar sesión.',
  session_active: 'Ya existe una sesión activa en otra plataforma.',
  rate_limit: 'Demasiadas solicitudes. Espera un momento e inténtalo de nuevo.',
  validation: 'Los datos enviados no son válidos.',
  forbidden: 'No tienes permiso para realizar esta operación.',
  not_found: 'Recurso no encontrado.',
  server: 'Error del servidor. Inténtalo más tarde.',
  network: 'No se pudo conectar con el servidor.',
  timeout: 'El servidor tardó demasiado en responder.',
  unknown: 'Ocurrió un error inesperado.',
};

export function kindFromResponse(status: number, codigo?: string): ErrorKind {
  if (codigo && BY_CODE[codigo]) return BY_CODE[codigo];
  if (status === 401) return 'session';
  if (status === 408) return 'timeout';
  if (status === 409) return 'validation';
  if (status === 423) return 'otp_blocked';
  if (status === 429) return 'rate_limit';
  if (status === 403) return 'forbidden';
  if (status === 404) return 'not_found';
  if (status === 400 || status === 422) return 'validation';
  if (status >= 500) return 'server';
  return 'unknown';
}

export function defaultMessage(kind: ErrorKind): string {
  return DEFAULT_MESSAGES[kind];
}

/** Mensaje seguro para mostrar al usuario. */
export function userMessage(e: unknown): string {
  return isAppError(e) ? e.message : DEFAULT_MESSAGES.unknown;
}
