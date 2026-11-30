export type Plataforma = 'WEB' | 'MOBILE';

export interface LoginRequest {
  correo: string;
  password: string;
  plataforma: Plataforma;
  forzarCierreSesion?: boolean;
}

export interface LoginResponse {
  requiere2fa: boolean;
  challengeId: string;
  requiereEnrolamiento: boolean;
  otpauthUri?: string;
  secretoBase32?: string;
  codigosRespaldo?: string[];
  mensaje?: string;
}

export interface VerifyResponse {
  token: string;
  tipoToken: string;
  correo: string;
  clienteId: number;
  numCuenta: string;
  saldo?: number;
  pinSeguridad?: string;
  rol?: string;
  sessionId: string;
  plataforma: Plataforma;
  expiraEnMs: number;
}

export interface Session {
  token: string;
  correo: string;
  clienteId: number;
  numCuenta: string;
  saldo?: number;
  pinSeguridad?: string;
  rol?: string;
  sessionId: string;
  plataforma: Plataforma;
  expiresAt: number;
}

export interface Product {
  idProducto: number;
  codigo: string;
  descripcion: string;
  categoria: string;
  montoMinimo?: number;
  montoMaximo?: number;
  comision?: number;
  activo: boolean;
  imagenUrl?: string;
}

export type PaymentStatus = 'EXITOSA' | 'RECHAZADA' | 'PENDIENTE' | 'PENDIENTE_CONCILIACION';

export interface PaymentRequest {
  numCuenta: string;
  clienteId: number;
  idServicio: number;
  idProducto: number;
  precio: number;
  distribuidor: number;
  telefonoReferencia: string;
  bandera: string;
  pin: string;
}

export interface Payment {
  idTransaccion?: number;
  exitoso?: boolean;
  estatusTransaccion: PaymentStatus | string;
  codigo?: number;
  mensaje?: string;
  folioTransaccion?: string;
  numeroCuenta?: string;
  precioPagado?: number;
  saldoAnterior?: number;
  saldoRestante?: number;
  telefonoReferencia?: string;
  fechaHora?: string;
  productoDescripcion?: string;
}

export interface Page<T> {
  content: T[];
  page: number;
  size: number;
  totalElements: number;
  totalPages: number;
}
