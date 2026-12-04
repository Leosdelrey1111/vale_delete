import type { Payment } from './types';

/** Resultado normalizado de un pago, independiente de cómo lo nombre el backend. */
export type PaymentState = 'success' | 'rejected' | 'pending';

export type TicketTone = 'success' | 'rejected' | 'pending';

export interface TicketRow {
  label: string;
  value: string;
  mono?: boolean;
}

export interface TicketView {
  tone: TicketTone;
  title: string;
  statusLabel: string;
  amount?: number;
  rows: TicketRow[];
  legend?: string;
}

const SUCCESS = new Set(['EXITOSA', 'EXITOSO', 'APROBADA', 'APROBADO']);
const REJECTED = new Set(['RECHAZADA', 'RECHAZADO', 'REVERSADA', 'FALLIDA']);

/**
 * Clasifica un pago. Regla de negocio: un código de GestoPago negativo (p. ej. -1) o
 * `exitoso === false` con estatus final es SIEMPRE un rechazo; el estatus textual manda
 * cuando es explícito. Devuelve `null` si el pago sigue en proceso (hay que consultar).
 */
export function classifyPayment(p: Payment): PaymentState | null {
  const status = String(p.estatusTransaccion ?? '').toUpperCase();
  if (SUCCESS.has(status)) return 'success';
  if (REJECTED.has(status)) return 'rejected';
  if (typeof p.codigo === 'number' && p.codigo < 0) return 'rejected';
  return null;
}

/** Mensaje claro para un rechazo, incluyendo el código devuelto por GestoPago. */
export function rejectionMessage(p: Payment): string {
  if (p.mensaje) return p.mensaje;
  const code = typeof p.codigo === 'number' ? ` (Código ${p.codigo})` : '';
  return `La operación fue rechazada por GestoPago${code}. No se aplicó ningún cargo a tu cuenta.`;
}

const mxDate = new Intl.DateTimeFormat('es-MX', { dateStyle: 'medium', timeStyle: 'medium' });

function formatDateTime(iso: string | undefined): string | undefined {
  if (!iso) return undefined;
  const d = new Date(iso);
  return Number.isNaN(d.getTime()) ? undefined : mxDate.format(d);
}

/**
 * Construye la vista del ticket combinando `payment.ticket` (fuente oficial del backend)
 * con los campos planos del pago como respaldo. Mismos datos que el comprobante por correo.
 */
export function buildTicketView(p: Payment): TicketView {
  const t = p.ticket;
  const state = classifyPayment(p);
  const tone: TicketTone = state ?? 'pending';

  const defaultTitle: Record<TicketTone, string> = {
    success: 'COMPROBANTE OFICIAL DE PAGO',
    rejected: 'COMPROBANTE DE PAGO RECHAZADO',
    pending: 'COMPROBANTE DE PAGO EN PROCESO',
  };
  const defaultStatus: Record<TicketTone, string> = {
    success: 'PAGADO / APROBADO',
    rejected: 'RECHAZADA',
    pending: 'EN CONCILIACIÓN',
  };

  const folio = t?.folio ?? p.folioTransaccion;
  const code = t?.codigoRespuesta ?? p.codigo;

  const candidates: Array<TicketRow | null> = [
    code !== undefined ? { label: 'Código GestoPago', value: String(code), mono: true } : null,
    folio ? { label: 'Folio de Control', value: `#${folio}`, mono: true } : null,
    t?.servicio ? { label: 'Servicio', value: t.servicio } : null,
    t?.producto ?? p.productoDescripcion ? { label: 'Producto', value: (t?.producto ?? p.productoDescripcion)! } : null,
    t?.referencia ?? p.telefonoReferencia
      ? { label: 'Referencia / Teléfono', value: (t?.referencia ?? p.telefonoReferencia)! }
      : null,
    t?.upc ? { label: 'Código UPC', value: t.upc, mono: true } : null,
    t?.numeroAutorizacion ? { label: 'No. Autorización', value: t.numeroAutorizacion, mono: true } : null,
    t?.idTransaccionProveedor
      ? { label: 'ID Transacción Proveedor', value: t.idTransaccionProveedor, mono: true }
      : null,
    t?.numeroCuenta ?? p.numeroCuenta
      ? { label: 'Cuenta Bancaria', value: (t?.numeroCuenta ?? p.numeroCuenta)!, mono: true }
      : null,
    (() => {
      const when = formatDateTime(t?.fechaOperacion ?? p.fechaHora);
      return when ? { label: 'Fecha y Hora', value: when } : null;
    })(),
  ];

  return {
    tone,
    title: t?.titulo ?? defaultTitle[tone],
    statusLabel: t?.estatus ?? defaultStatus[tone],
    amount: t?.monto ?? p.precioPagado,
    rows: candidates.filter((r): r is TicketRow => r !== null),
    legend: t?.leyenda,
  };
}
