import { describe, expect, it, vi } from 'vitest';
import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { AppError } from '../core/errors';
import type { Page, Payment } from '../domain/types';
import { HistoryPage } from '../features/history/HistoryPage';

const pay = (i: number): Payment => ({
  idTransaccion: i,
  estatusTransaccion: 'EXITOSA',
  precioPagado: 100 + i,
  folioTransaccion: `FOLIO-${i}`,
  productoDescripcion: `Producto ${i}`,
  fechaHora: '2026-01-15T10:30:00',
});

const page = (p: number, totalPages: number, content: Payment[]): Page<Payment> => ({
  content,
  page: p,
  size: 20,
  totalElements: 3,
  totalPages,
});

describe('HistoryPage', () => {
  it('renderiza filas, paginación "cargar más" y detalle', async () => {
    const fetchPage = vi
      .fn()
      .mockResolvedValueOnce(page(0, 2, [pay(1), pay(2)]))
      .mockResolvedValueOnce(page(1, 2, [pay(3)]));
    const user = userEvent.setup();
    render(<HistoryPage fetchPage={fetchPage} />);

    expect(screen.getByRole('status')).toHaveTextContent('Cargando');
    expect(await screen.findByText('Producto 1')).toBeInTheDocument();
    expect(screen.getByText('FOLIO-2')).toBeInTheDocument();
    expect(fetchPage).toHaveBeenCalledWith(0, 20);

    await user.click(screen.getByRole('button', { name: 'Cargar más' }));
    expect(await screen.findByText('Producto 3')).toBeInTheDocument();
    expect(fetchPage).toHaveBeenLastCalledWith(1, 20);
    expect(screen.queryByRole('button', { name: 'Cargar más' })).toBeNull();

    await user.click(screen.getAllByRole('button', { name: 'Ver Comprobante' })[0]);
    const dlg = screen.getByRole('dialog');
    expect(within(dlg).getByText('#FOLIO-1')).toBeInTheDocument();
  });

  it('muestra también operaciones rechazadas y pendientes para conciliación', async () => {
    const fetchPage = vi
      .fn()
      .mockResolvedValue(page(0, 1, [pay(1), { ...pay(2), estatusTransaccion: 'RECHAZADA' }]));
    render(<HistoryPage fetchPage={fetchPage} />);
    await screen.findByText('Producto 1');
    expect(screen.getByText('Producto 2')).toBeInTheDocument();
  });

  it('estado vacío', async () => {
    render(<HistoryPage fetchPage={vi.fn().mockResolvedValue(page(0, 1, []))} />);
    expect(await screen.findByText(/Aún no tienes pagos/)).toBeInTheDocument();
  });

  it('estado de error con reintento', async () => {
    const fetchPage = vi
      .fn()
      .mockRejectedValueOnce(new AppError('server', 'Error del servidor. Inténtalo más tarde.'))
      .mockResolvedValueOnce(page(0, 1, [pay(1)]));
    const user = userEvent.setup();
    render(<HistoryPage fetchPage={fetchPage} />);
    expect(await screen.findByRole('alert')).toHaveTextContent('Error del servidor');
    await user.click(screen.getByRole('button', { name: 'Reintentar' }));
    await waitFor(() => expect(screen.getByText('Producto 1')).toBeInTheDocument());
  });
});
