import { beforeEach, describe, expect, it, vi } from 'vitest';
import { MemoryRouter } from 'react-router-dom';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { AppError } from '../core/errors';
import type { PaymentApi } from '../data/paymentService';
import type { Payment, Product } from '../domain/types';
import { useAuthStore } from '../features/auth/authStore';
import { PurchasePanel } from '../features/purchase/PurchasePanel';

const product: Product = { idProducto: 5, codigo: 'P5', descripcion: 'Recarga', categoria: 'Telco', montoMinimo: 10, montoMaximo: 500, activo: true };

beforeEach(() => {
  useAuthStore.setState({
    session: { token: 't', correo: 'a@b.com', clienteId: 7, numCuenta: '1234567890', sessionId: 's', plataforma: 'WEB', expiresAt: Date.now() + 60_000 },
  });
});

async function fillAndConfirm(user: ReturnType<typeof userEvent.setup>) {
  await user.clear(screen.getByLabelText(/Monto/i));
  await user.type(screen.getByLabelText(/Monto/i), '50');
  await user.type(screen.getByLabelText(/Teléfono o referencia/i), '5512345678');
  await user.type(screen.getByLabelText(/PIN de seguridad/i), '1234');
  await user.click(screen.getByRole('button', { name: 'Pagar' }));
  await screen.findByRole('dialog');
}

function setup(api: PaymentApi, extra = {}) {
  const user = userEvent.setup();
  render(
    <MemoryRouter>
      <PurchasePanel product={product} api={api} pollDelayMs={1} maxPolls={3} {...extra} />
    </MemoryRouter>,
  );
  return user;
}

describe('purchase', () => {
  it('doble clic en confirmar envía una sola petición con UUID v4 y datos de la sesión', async () => {
    let resolve!: (p: Payment) => void;
    const pay = vi.fn(() => new Promise<Payment>((r) => (resolve = r)));
    const user = setup({ pay, get: vi.fn() });
    await fillAndConfirm(user);

    const confirm = screen.getByRole('button', { name: 'Confirmar pago' });
    await user.dblClick(confirm);

    expect(pay).toHaveBeenCalledTimes(1);
    const [req, key] = pay.mock.calls[0] as unknown as [Record<string, unknown>, string];
    expect(key).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
    expect(req).toMatchObject({ numCuenta: '1234567890', clienteId: 7, idProducto: 5, precio: 50, telefonoReferencia: '5512345678' });
    expect(screen.getByRole('button', { name: 'Procesando…' })).toBeDisabled();

    resolve({ estatusTransaccion: 'EXITOSA', folioTransaccion: 'F1', precioPagado: 50 });
    const out = await screen.findByTestId('outcome');
    expect(out).toHaveAttribute('data-kind', 'success');
    expect(pay).toHaveBeenCalledTimes(1);
  });

  it('timeout: no reenvía y ofrece ir al historial', async () => {
    const pay = vi.fn().mockRejectedValue(new AppError('timeout', 't'));
    const user = setup({ pay, get: vi.fn() });
    await fillAndConfirm(user);
    await user.click(screen.getByRole('button', { name: 'Confirmar pago' }));
    const out = await screen.findByTestId('outcome');
    expect(out).toHaveAttribute('data-kind', 'timeout');
    expect(screen.queryByRole('button', { name: /pagar|intentar|nuevo/i })).toBeNull();
    expect(screen.getByRole('link', { name: 'Ver historial' })).toBeInTheDocument();
    expect(pay).toHaveBeenCalledTimes(1);
  });

  it('pendiente: consulta GET por id (sin reenviar POST) hasta resolver', async () => {
    const pay = vi.fn().mockResolvedValue({ idTransaccion: 9, estatusTransaccion: 'PENDIENTE' });
    const get = vi
      .fn()
      .mockResolvedValueOnce({ idTransaccion: 9, estatusTransaccion: 'PENDIENTE_CONCILIACION' })
      .mockResolvedValueOnce({ idTransaccion: 9, estatusTransaccion: 'EXITOSA', folioTransaccion: 'F9' });
    const user = setup({ pay, get });
    await fillAndConfirm(user);
    await user.click(screen.getByRole('button', { name: 'Confirmar pago' }));
    await waitFor(() => expect(screen.getByTestId('outcome')).toHaveAttribute('data-kind', 'success'));
    expect(pay).toHaveBeenCalledTimes(1);
    expect(get).toHaveBeenCalledTimes(2);
    expect(get).toHaveBeenCalledWith(9);
  });

  it('pendiente tras agotar reintentos queda pendiente', async () => {
    const pay = vi.fn().mockResolvedValue({ idTransaccion: 9, estatusTransaccion: 'PENDIENTE' });
    const get = vi.fn().mockResolvedValue({ idTransaccion: 9, estatusTransaccion: 'PENDIENTE' });
    const user = setup({ pay, get });
    await fillAndConfirm(user);
    await user.click(screen.getByRole('button', { name: 'Confirmar pago' }));
    await waitFor(() => expect(screen.getByTestId('outcome')).toHaveAttribute('data-kind', 'pending'));
    expect(get).toHaveBeenCalledTimes(3);
    expect(pay).toHaveBeenCalledTimes(1);
  });

  it('rechazado permite nueva intención con nueva clave', async () => {
    const pay = vi
      .fn()
      .mockResolvedValueOnce({ estatusTransaccion: 'RECHAZADA', mensaje: 'Fondos insuficientes' })
      .mockResolvedValueOnce({ estatusTransaccion: 'EXITOSA' });
    const user = setup({ pay, get: vi.fn() });
    await fillAndConfirm(user);
    await user.click(screen.getByRole('button', { name: 'Confirmar pago' }));
    expect(await screen.findByText('Fondos insuficientes')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'Intentar de nuevo' }));
    await fillAndConfirm(user);
    await user.click(screen.getByRole('button', { name: 'Confirmar pago' }));
    await screen.findByText('Pago exitoso');
    expect(pay.mock.calls[0][1]).not.toBe(pay.mock.calls[1][1]);
  });

  it('rechazo -1 de GestoPago muestra el ticket de rechazo con sus datos', async () => {
    const pay = vi.fn().mockResolvedValue({
      idTransaccion: 3,
      estatusTransaccion: 'RECHAZADA',
      codigo: -1,
      mensaje: 'Transacción rechazada por GestoPago (Código -1)',
      precioPagado: 50,
      ticket: {
        titulo: 'COMPROBANTE DE PAGO RECHAZADO',
        estatus: 'RECHAZADA',
        leyenda: 'No se aplicó ningún cargo a su cuenta.',
        folio: 'AUT-1',
        upc: '000000000005',
        codigoRespuesta: -1,
      },
    });
    const user = setup({ pay, get: vi.fn() });
    await fillAndConfirm(user);
    await user.click(screen.getByRole('button', { name: 'Confirmar pago' }));
    const out = await screen.findByTestId('outcome');
    expect(out).toHaveAttribute('data-kind', 'rejected');
    const ticket = await screen.findByTestId('ticket');
    expect(ticket).toHaveTextContent('COMPROBANTE DE PAGO RECHAZADO');
    expect(ticket).toHaveTextContent('-1');
    expect(ticket).toHaveTextContent('000000000005');
    expect(ticket).toHaveTextContent('No se aplicó ningún cargo');
    expect(screen.getByRole('button', { name: 'Intentar de nuevo' })).toBeInTheDocument();
  });

  it('valida monto fuera de rango sin abrir diálogo', async () => {
    const pay = vi.fn();
    const user = setup({ pay, get: vi.fn() });
    await user.clear(screen.getByLabelText(/Monto/i));
    await user.type(screen.getByLabelText(/Monto/i), '5');
    await user.type(screen.getByLabelText(/Teléfono o referencia/i), '5512345678');
    await user.type(screen.getByLabelText(/PIN de seguridad/i), '1');
    await user.click(screen.getByRole('button', { name: 'Pagar' }));
    expect(screen.queryByRole('dialog')).toBeNull();
    expect(screen.getByText(/monto mínimo/i)).toBeInTheDocument();
    expect(pay).not.toHaveBeenCalled();
  });
});
