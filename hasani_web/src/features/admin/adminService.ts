import { apiClient } from '../../core/apiClient';

export interface AdminUsuario {
  id: number;
  correo: string;
  clienteId: number | null;
  nombreCliente: string;
  numCuenta: string | null;
  saldo: number;
  rol: string;
  activo: boolean;
  pinSeguridad: string;
}

export interface AdminDashboard {
  totalUsuarios: number;
  saldoTotalSistema: number;
  totalTransacciones: number;
  transaccionesExitosas: number;
}

export interface AdminTransaccion {
  id: number;
  folio: string;
  fechaCreacion: string;
  clienteId: number | null;
  numeroCuenta: string;
  idProducto: number;
  telefonoReferencia: string;
  precio: number;
  comision: number;
  estatus: string;
  autorizacion: string | null;
  mensaje: string | null;
}

export const adminService = {
  async getDashboard(): Promise<AdminDashboard> {
    return apiClient.get<AdminDashboard>('/admin/dashboard');
  },

  async getUsuarios(): Promise<AdminUsuario[]> {
    return apiClient.get<AdminUsuario[]>('/admin/usuarios');
  },

  async getTransacciones(): Promise<AdminTransaccion[]> {
    return apiClient.get<AdminTransaccion[]>('/admin/transacciones');
  },

  async recargarSaldo(usuarioId: number, monto: number): Promise<AdminUsuario> {
    return apiClient.post<AdminUsuario>(`/admin/usuarios/${usuarioId}/saldo`, { monto });
  },

  async regenerarPin(usuarioId: number): Promise<{ pinSeguridad: string; mensaje: string }> {
    return apiClient.post<{ pinSeguridad: string; mensaje: string }>(`/admin/usuarios/${usuarioId}/regenerar-pin`, {});
  },

  async cambiarEstadoUsuario(usuarioId: number, activo: boolean): Promise<AdminUsuario> {
    return apiClient.post<AdminUsuario>(`/admin/usuarios/${usuarioId}/estado?activo=${activo}`, {});
  },

  async crearUsuario(data: {
    nombre: string;
    apellidoPaterno: string;
    apellidoMaterno?: string;
    correo: string;
    password: string;
    telefono?: string;
    saldoInicial?: number;
    rol?: string;
  }): Promise<AdminUsuario> {
    return apiClient.post<AdminUsuario>('/admin/usuarios/crear', data);
  },
};
