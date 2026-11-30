import { useCallback, useEffect, useRef, useState } from 'react';
import { Dialog } from '../../components/Dialog';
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
        const ok = (res.content ?? []).filter((x) => x.estatusTransaccion === 'EXITOSA');
        setItems((prev) => (p === 0 ? ok : [...prev, ...ok]));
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
💳 HASANI PAY - COMPROBANTE OFICIAL
━━━━━━━━━━━━━━━━━━━━━━━━━━━━
${esAbono ? '⚡ DEPÓSITO SPEI RECIBIDO' : '✅ PAGO DE SERVICIO EXITOSO'}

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
    showToast('📲 ¡Comprobante copiado al portapapeles listo para compartir!');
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
                return (
                  <tr key={p.idTransaccion ?? `${p.folioTransaccion}-${i}`}>
                    <td>{formatDate(p.fechaHora)}</td>
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <span style={{ fontSize: '18px' }}>{esAbono ? '📥' : '🛍️'}</span>
                        <div>
                          <strong>{p.productoDescripcion ?? (esAbono ? 'Depósito diario SPEI' : 'Servicio')}</strong>
                          {p.telefonoReferencia && (
                            <div style={{ fontSize: '12px', color: '#64748b' }}>Ref: {p.telefonoReferencia}</div>
                          )}
                        </div>
                      </div>
                    </td>
                    <td className="num">
                      <strong style={{ color: esAbono ? '#16a34a' : '#1e293b', fontSize: '15px' }}>
                        {esAbono ? '+' : '-'}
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
      {!loading && !error && items.length === 0 && <EmptyState>Aún no tienes pagos exitosos.</EmptyState>}

      {hasMore && !loading && !error && (
        <button type="button" className="btn" onClick={() => void loadPage(page + 1)}>
          Cargar más
        </button>
      )}

      {selected && (
        <Dialog title="Comprobante Oficial de Operación" onClose={() => setSelected(null)}>
          <div style={{ padding: '8px 0' }}>
            <div
              style={{
                textAlign: 'center',
                padding: '16px',
                background: '#f8fafc',
                borderRadius: '12px',
                border: '1px solid #e2e8f0',
                marginBottom: '16px',
              }}
            >
              <div style={{ fontSize: '32px', marginBottom: '8px' }}>
                {selected.folioTransaccion?.startsWith('SPEI') ? '📥' : '✅'}
              </div>
              <div style={{ fontSize: '13px', color: '#64748b', fontWeight: 600, textTransform: 'uppercase' }}>
                {selected.folioTransaccion?.startsWith('SPEI') ? 'Depósito SPEI Hasani' : 'Comprobante de Pago'}
              </div>
              <div
                style={{
                  fontSize: '28px',
                  fontWeight: 900,
                  color: selected.folioTransaccion?.startsWith('SPEI') ? '#16a34a' : '#0f172a',
                  marginTop: '4px',
                }}
              >
                {formatMoney(selected.precioPagado)} MXN
              </div>
            </div>

            <dl className="details" style={{ marginBottom: '20px' }}>
              <dt>Titular</dt>
              <dd>
                <strong>Valeria Guadalupe Calvillo Mendoza</strong>
              </dd>
              <dt>Fecha</dt>
              <dd>{formatDate(selected.fechaHora)}</dd>
              <dt>Concepto / Producto</dt>
              <dd>{selected.productoDescripcion ?? 'Pago de Servicio'}</dd>
              <dt>Folio de Autorización</dt>
              <dd>
                <code style={{ background: '#f1f5f9', padding: '2px 6px', borderRadius: '4px', fontWeight: 'bold' }}>
                  {selected.folioTransaccion ?? '—'}
                </code>
              </dd>
              <dt>Referencia del servicio</dt>
              <dd>{selected.telefonoReferencia ?? '—'}</dd>
              <dt>Estatus</dt>
              <dd>
                <span
                  style={{
                    color: '#16a34a',
                    background: '#dcfce7',
                    padding: '2px 8px',
                    borderRadius: '6px',
                    fontWeight: 700,
                    fontSize: '12px',
                  }}
                >
                  {selected.estatusTransaccion}
                </span>
              </dd>
              <dt>Comisión</dt>
              <dd>$0.00 MXN</dd>
            </dl>

            <button
              type="button"
              className="btn btn-primary"
              onClick={() => compartirComprobante(selected)}
              style={{
                width: '100%',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: '8px',
                fontWeight: 700,
                fontSize: '14px',
              }}
            >
              📲 Compartir Comprobante
            </button>
          </div>
        </Dialog>
      )}
    </section>
  );
}
