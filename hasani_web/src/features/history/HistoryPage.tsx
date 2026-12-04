import { useCallback, useEffect, useRef, useState } from 'react';
import { Dialog } from '../../components/Dialog';
import { TicketCard } from '../../components/TicketCard';
import { EmptyState, ErrorState, Loading } from '../../components/States';
import { formatDate, formatMoney } from '../../components/format';
import { userMessage } from '../../core/errors';
import { paymentService } from '../../data/paymentService';
import type { Page, Payment } from '../../domain/types';

const SIZE = 20;

interface Props {
  fetchPage?: (page: number, size: number) => Promise<Page<Payment>>;
}

export function HistoryPage({ fetchPage = paymentService.history }: Props) {
  const [items, setItems] = useState<Payment[]>([]);
  const [page, setPage] = useState(-1);
  const [totalPages, setTotalPages] = useState(1);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selected, setSelected] = useState<Payment | null>(null);
  const [toastMsg, setToastMsg] = useState<string | null>(null);
  const busy = useRef(false);

  const loadPage = useCallback(
    async (p: number) => {
      if (busy.current) return;
      busy.current = true;
      setLoading(true);
      setError(null);
      try {
        const res = await fetchPage(p, SIZE);
        const lista = res.content ?? [];
        setItems((prev) => (p === 0 ? lista : [...prev, ...lista]));
        setPage(res.page ?? p);
        setTotalPages(res.totalPages ?? 1);
      } catch (e) {
        setError(userMessage(e));
      } finally {
        busy.current = false;
        setLoading(false);
      }
    },
    [fetchPage],
  );

  useEffect(() => {
    void loadPage(0);
  }, [loadPage]);

  function showToast(msg: string) {
    setToastMsg(msg);
    setTimeout(() => setToastMsg(null), 3500);
  }

  function compartirComprobante(p: Payment) {
    const esAbono =
      (p.mensaje?.toUpperCase().includes('DEPÓSITO') || p.folioTransaccion?.startsWith('SPEI')) ?? false;
    const texto = `━━━━━━━━━━━━━━━━━━━━━━━━━━━━
HASANI PAY - COMPROBANTE OFICIAL
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
${esAbono ? 'DEPÓSITO SPEI RECIBIDO' : 'PAGO DE SERVICIO EXITOSO'}

Titular: Valeria Guadalupe Calvillo Mendoza
Folio de Autorización: ${p.folioTransaccion ?? 'N/A'}
Concepto / Producto: ${p.productoDescripcion ?? (esAbono ? 'Depósito SPEI Diario' : 'Servicio Digital')}
Referencia: ${p.telefonoReferencia ?? 'Directo en cuenta'}
Monto: ${formatMoney(p.precioPagado)} MXN
Fecha y Hora: ${formatDate(p.fechaHora)}
Estatus: EXITOSA
Comisión: $0.00 MXN
Operación validada y respaldada por la red Hasani Pay.
━━━━━━━━━━━━━━━━━━━━━━━━━━━━`;

    navigator.clipboard.writeText(texto);
    showToast('Comprobante copiado al portapapeles listo para compartir.');
  }

  const hasMore = page + 1 < totalPages;

  return (
    <section>
      {toastMsg && (
        <div
          style={{
            position: 'fixed',
            top: '20px',
            right: '20px',
            backgroundColor: '#0f172a',
            color: '#fff',
            padding: '12px 20px',
            borderRadius: '10px',
            boxShadow: '0 10px 25px rgba(0,0,0,0.3)',
            zIndex: 9999,
            fontWeight: 600,
            fontSize: '14px',
            border: '1px solid #334155',
          }}
        >
          {toastMsg}
        </div>
      )}

      <h1>Historial y Comprobantes de Pago</h1>
      {items.length > 0 && (
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th scope="col">Fecha</th>
                <th scope="col">Concepto / Producto</th>
                <th scope="col">Estatus</th>
                <th scope="col" className="num">
                  Monto
                </th>
                <th scope="col">Folio</th>
                <th scope="col">
                  <span className="sr-only">Detalle</span>
                </th>
              </tr>
            </thead>
            <tbody>
              {items.map((p, i) => {
                const esAbono =
                  (p.mensaje?.toUpperCase().includes('DEPÓSITO') || p.folioTransaccion?.startsWith('SPEI')) ?? false;
                const est = (p.estatusTransaccion ?? '').toUpperCase();
                const esRechazada =
                  est === 'RECHAZADA' || est === 'REVERSADA' || p.codigo === -1 || p.exitoso === false;
                const esPendiente = est === 'PENDIENTE' || est === 'EN_CONCILIACION';
                return (
                  <tr key={p.idTransaccion ?? `${p.folioTransaccion}-${i}`}>
                    <td>{formatDate(p.fechaHora)}</td>
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span
                          style={{
                            fontSize: '10px',
                            fontWeight: 700,
                            padding: '2px 6px',
                            borderRadius: '4px',
                            background: esAbono ? '#dcfce7' : esRechazada ? '#fee2e2' : '#e0e7ff',
                            color: esAbono ? '#15803d' : esRechazada ? '#991b1b' : '#3730a3',
                          }}
                        >
                          {esAbono ? 'SPEI' : 'PAGO'}
                        </span>
                        <div>
                          <strong>{p.productoDescripcion ?? (esAbono ? 'Depósito diario SPEI' : 'Servicio')}</strong>
                          {p.telefonoReferencia && (
                            <div style={{ fontSize: '12px', color: '#64748b' }}>Ref: {p.telefonoReferencia}</div>
                          )}
                        </div>
                      </div>
                    </td>
                    <td>
                      <span className={`status-pill ${esRechazada ? 'bad' : esPendiente ? 'wait' : 'ok'}`}>
                        {esRechazada ? 'Rechazada' : esPendiente ? 'En proceso' : 'Aprobada'}
                      </span>
                    </td>
                    <td className="num">
                      <strong
                        style={{
                          color: esRechazada ? '#94a3b8' : esAbono ? '#16a34a' : '#1e293b',
                          fontSize: '15px',
                          textDecoration: esRechazada ? 'line-through' : 'none',
                        }}
                      >
                        {esAbono ? '+' : esRechazada ? '' : '-'}
                        {formatMoney(p.precioPagado)}
                      </strong>
                    </td>
                    <td style={{ fontFamily: 'monospace', fontSize: '13px' }}>{p.folioTransaccion ?? '—'}</td>
                    <td>
                      <button
                        type="button"
                        className="btn btn-ghost"
                        onClick={() => setSelected(p)}
                        style={{ fontWeight: 600 }}
                      >
                        Ver Comprobante
                      </button>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}

      {loading && <Loading label="Cargando historial…" />}
      {error && <ErrorState message={error} onRetry={() => void loadPage(Math.max(page + 1, 0))} />}
      {!loading && !error && items.length === 0 && <EmptyState>Aún no tienes pagos ni transacciones registradas.</EmptyState>}

      {hasMore && !loading && !error && (
        <button type="button" className="btn" onClick={() => void loadPage(page + 1)}>
          Cargar más
        </button>
      )}

      {selected && (
        <Dialog
          title="Comprobante Oficial de Operación"
          onClose={() => setSelected(null)}
          actions={
            <>
              <button
                type="button"
                className="btn btn-primary"
                onClick={() => compartirComprobante(selected)}
              >
                Compartir Comprobante
              </button>
              <button type="button" className="btn" onClick={() => setSelected(null)}>
                Cerrar
              </button>
            </>
          }
        >
          <TicketCard payment={selected} />
        </Dialog>
      )}
    </section>
  );
}
