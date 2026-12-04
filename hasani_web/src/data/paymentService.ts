import { apiClient } from '../core/apiClient';
import type { Page, Payment, PaymentRequest } from '../domain/types';
import { useAuthStore } from '../features/auth/authStore';

export interface PaymentApi {
  pay(req: PaymentRequest, idempotencyKey: string): Promise<Payment>;
  get(id: number): Promise<Payment>;
  deposit?(numeroCuenta: string, monto?: number, concepto?: string): Promise<Payment>;
}

export const paymentService = {
  pay: (req: PaymentRequest, idempotencyKey: string) =>
    apiClient.post<Payment>('/pagos', req, {
      headers: { 'X-Idempotency-Key': idempotencyKey },
    }),

  get: (id: number) => apiClient.get<Payment>(`/pagos/${encodeURIComponent(String(id))}`, { timeoutMs: 8_000 }),

  history: (page: number, size = 20, numeroCuenta?: string) => {
    const cuenta = numeroCuenta?.trim() || useAuthStore.getState().session?.numCuenta?.trim();
    return apiClient.get<Page<Payment>>('/pagos/historial', {
      query: { page, size, ...(cuenta ? { numeroCuenta: cuenta } : {}) },
    });
  },

  deposit: (numeroCuenta: string, monto = 3000, concepto = 'Depósito diario SPEI Hasani Pay') =>
    apiClient.post<Payment>('/pagos/deposito', { numeroCuenta, monto, concepto }),
};
