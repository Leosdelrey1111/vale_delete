import { describe, expect, it } from 'vitest';
import { buildTicketView, classifyPayment, rejectionMessage } from '../domain/ticket';
import type { Payment } from '../domain/types';

describe('classifyPayment', () => {
  it('reconoce éxito y rechazo por estatus', () => {
    expect(classifyPayment({ estatusTransaccion: 'EXITOSA' })).toBe('success');
    expect(classifyPayment({ estatusTransaccion: 'rechazada' })).toBe('rejected');
  });

  it('un código negativo de GestoPago (-1) es rechazo aunque el estatus no sea final', () => {
    expect(classifyPayment({ estatusTransaccion: 'PENDIENTE', codigo: -1 })).toBe('rejected');
  });

  it('PENDIENTE sin código negativo sigue en proceso', () => {
    expect(classifyPayment({ estatusTransaccion: 'PENDIENTE_CONCILIACION', codigo: 0 })).toBeNull();
  });
});

describe('rejectionMessage', () => {
  it('usa el mensaje del backend o uno claro con el código', () => {
    expect(rejectionMessage({ estatusTransaccion: 'RECHAZADA', mensaje: 'X' })).toBe('X');
    expect(rejectionMessage({ estatusTransaccion: 'RECHAZADA', codigo: -1 })).toContain('Código -1');
  });
});

describe('buildTicketView', () => {
  const rejected: Payment = {
    estatusTransaccion: 'RECHAZADA',
    codigo: -1,
    folioTransaccion: 'F-1',
    precioPagado: 50,
    telefonoReferencia: '5512345678',
    ticket: {
      titulo: 'COMPROBANTE DE PAGO RECHAZADO',
      estatus: 'RECHAZADA',
      leyenda: 'No se aplicó ningún cargo a su cuenta.',
      upc: '000000000005',
      numeroAutorizacion: 'N/A',
      idTransaccionProveedor: 'N/A',
      servicio: 'Servicio #101',
      producto: 'Recarga',
      numeroCuenta: '1234567890',
    },
  };

  it('arma el ticket de rechazo con los mismos datos del correo', () => {
    const view = buildTicketView(rejected);
    expect(view.tone).toBe('rejected');
    expect(view.title).toBe('COMPROBANTE DE PAGO RECHAZADO');
    expect(view.legend).toContain('No se aplicó ningún cargo');
    const labels = view.rows.map((r) => r.label);
    expect(labels).toEqual(
      expect.arrayContaining([
        'Código GestoPago',
        'Folio de Control',
        'Servicio',
        'Producto',
        'Referencia / Teléfono',
        'Código UPC',
        'No. Autorización',
        'ID Transacción Proveedor',
        'Cuenta Bancaria',
      ]),
    );
    expect(view.rows.find((r) => r.label === 'Código GestoPago')?.value).toBe('-1');
  });

  it('funciona sin ticket usando los campos planos del pago', () => {
    const view = buildTicketView({ estatusTransaccion: 'EXITOSA', folioTransaccion: 'F9', precioPagado: 10 });
    expect(view.tone).toBe('success');
    expect(view.statusLabel).toBe('PAGADO / APROBADO');
    expect(view.rows.find((r) => r.label === 'Folio de Control')?.value).toBe('#F9');
  });
});
