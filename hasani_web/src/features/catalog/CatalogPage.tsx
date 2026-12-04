import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { EmptyState, ErrorState, Loading } from '../../components/States';
import { ProductImage } from '../../components/ProductImage';
import { formatMoney } from '../../components/format';
import { userMessage } from '../../core/errors';
import type { Product } from '../../domain/types';
import { useCatalogStore } from './catalogStore';
import { useAuthStore } from '../auth/authStore';
import { paymentService } from '../../data/paymentService';

export const PAGE_SIZE = 8;

export function filterProducts(items: Product[], search: string, category: string): Product[] {
  const q = search.trim().toLowerCase();
  return items.filter(
    (p) =>
      p.activo &&
      (!category || p.categoria === category) &&
      (!q || p.descripcion.toLowerCase().includes(q) || p.codigo.toLowerCase().includes(q)),
  );
}

export function CatalogPage() {
  const { items, status, error, load } = useCatalogStore();
  const session = useAuthStore((s) => s.session);
  const updateSaldo = useAuthStore((s) => s.updateSaldo);

  const [search, setSearch] = useState('');
  const [category, setCategory] = useState('');
  const [page, setPage] = useState(0);

  // Estados de tarjeta digital estilo Mercado Pago
  const [ocultarDatos, setOcultarDatos] = useState(true);
  const [ocultarSaldo, setOcultarSaldo] = useState(false);
  const [depositando, setDepositando] = useState(false);
  const [toastMsg, setToastMsg] = useState<string | null>(null);

  useEffect(() => {
    void load();
  }, [load]);

  function showToast(msg: string) {
    setToastMsg(msg);
    setTimeout(() => setToastMsg(null), 3500);
  }

  function copiar(texto: string, label: string) {
    if (!navigator.clipboard?.writeText) {
      showToast('No se pudo acceder al portapapeles');
      return;
    }
    void navigator.clipboard.writeText(texto)
      .then(() => showToast(`${label} copiado al portapapeles`))
      .catch(() => showToast('No se pudo copiar al portapapeles'));
  }

  async function recibirDepositoDiario() {
    if (!session || depositando) return;
    if (!session.numCuenta) {
      showToast('No tienes una cuenta bancaria asociada en tu sesión');
      return;
    }
    setDepositando(true);
    try {
      const res = await paymentService.deposit(session.numCuenta, 3000, 'Depósito diario SPEI Hasani Pay');
      const nuevo = res.saldoRestante ?? ((session.saldo ?? 0) + 3000);
      updateSaldo(nuevo);
      showToast(`Depósito de $3,000.00 MXN recibido (Folio: ${res.folioTransaccion ?? 'SPEI'})`);
    } catch (err) {
      showToast(userMessage(err));
    } finally {
      setDepositando(false);
    }
  }

  const categories = useMemo(() => [...new Set(items.map((p) => p.categoria))].sort(), [items]);
  const filtered = useMemo(() => filterProducts(items, search, category), [items, search, category]);
  const pages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const current = Math.min(page, pages - 1);
  const visible = filtered.slice(current * PAGE_SIZE, (current + 1) * PAGE_SIZE);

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

      {/* ================= PANEL DE CUENTA Y TARJETA ================= */}
      <div className="account-hero">
        <div className="wallet-card">
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: '12px' }}>
            <div>
              <div style={{ fontSize: '11px', letterSpacing: '0.14em', textTransform: 'uppercase', color: '#94a3b8', fontWeight: 700 }}>
                Hasani Pay · Tarjeta Digital
              </div>
              <div style={{ fontSize: '16px', fontWeight: 700, marginTop: '2px', color: '#f8fafc' }}>
                {session?.correo ?? 'Titular Hasani Pay'}
              </div>
            </div>
            <div style={{ display: 'flex', gap: '8px', alignItems: 'center' }}>
              <span style={{ fontSize: '10px', letterSpacing: '0.08em', background: 'rgba(255,255,255,0.16)', padding: '4px 10px', borderRadius: '999px', fontWeight: 700 }}>
                DÉBITO
              </span>
              <div style={{ display: 'flex' }} aria-hidden="true">
                <div style={{ width: '20px', height: '20px', borderRadius: '50%', background: '#eb001b', opacity: 0.9 }} />
                <div style={{ width: '20px', height: '20px', borderRadius: '50%', background: '#f79e1b', marginLeft: '-9px', opacity: 0.9 }} />
              </div>
            </div>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
            <div className="wallet-chip" aria-hidden="true" />
            <span style={{ fontSize: '10px', fontWeight: 700, letterSpacing: '0.1em', color: '#cbd5e1' }}>CONTACTLESS</span>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '10px', flexWrap: 'wrap' }}>
            <div style={{ fontFamily: 'ui-monospace, Consolas, monospace', fontSize: '18px', letterSpacing: '2.5px', fontWeight: 700 }}>
              {ocultarDatos
                ? `4152 •••• •••• ${(session?.numCuenta ?? '5798').slice(-4)}`
                : `4152 3140 ${(session?.numCuenta ?? '00755798').slice(0, 4)} ${(session?.numCuenta ?? '00755798').slice(-4)}`}
            </div>
            <div style={{ display: 'flex', gap: '6px' }}>
              <button type="button" className="wallet-btn" onClick={() => setOcultarDatos(!ocultarDatos)}>
                {ocultarDatos ? 'Ver datos' : 'Ocultar'}
              </button>
              <button type="button" className="wallet-btn" onClick={() => copiar(`41523140${session?.numCuenta ?? '00755798'}`, 'Número de tarjeta')}>
                Copiar
              </button>
            </div>
          </div>

          <div style={{ display: 'flex', gap: '24px', fontSize: '12px', color: '#cbd5e1', borderTop: '1px solid rgba(255,255,255,0.12)', paddingTop: '12px' }}>
            <div>
              <span style={{ display: 'block', fontSize: '10px', color: '#94a3b8' }}>VENCE</span>
              <strong style={{ color: '#fff' }}>11/29</strong>
            </div>
            <div>
              <span style={{ display: 'block', fontSize: '10px', color: '#94a3b8' }}>CVV</span>
              <strong style={{ color: '#fff' }}>{ocultarDatos ? '•••' : '734'}</strong>
            </div>
            <div>
              <span style={{ display: 'block', fontSize: '10px', color: '#94a3b8' }}>ESTATUS</span>
              <strong style={{ color: '#34d399' }}>Activa · 2FA</strong>
            </div>
          </div>
        </div>

        <div className="balance-panel">
          <div>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '6px' }}>
              <span className="balance-eyebrow">Saldo disponible</span>
              <button
                type="button"
                className="btn"
                style={{ padding: '0.25rem 0.65rem', fontSize: '0.75rem' }}
                onClick={() => setOcultarSaldo(!ocultarSaldo)}
              >
                {ocultarSaldo ? 'Mostrar' : 'Ocultar'}
              </button>
            </div>
            <div className="balance-amount">
              {ocultarSaldo ? '$ ••••••' : formatMoney(session?.saldo ?? 0)}
            </div>
          </div>

          <div className="balance-meta">
            <div className="balance-meta-row">
              <span className="muted">Cuenta</span>
              <strong style={{ fontFamily: 'ui-monospace, Consolas, monospace' }}>{session?.numCuenta ?? '0075875798'}</strong>
            </div>
            <div className="balance-meta-row">
              <span className="muted">CLABE Interbancaria</span>
              <span style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                <strong style={{ fontFamily: 'ui-monospace, Consolas, monospace' }}>012180007587579801</strong>
                <button
                  type="button"
                  className="btn-link"
                  style={{ padding: 0, fontSize: '0.78rem', fontWeight: 700 }}
                  onClick={() => copiar('012180007587579801', 'CLABE')}
                >
                  Copiar
                </button>
              </span>
            </div>
          </div>

          {session?.rol === 'ADMIN' ? (
            <button
              type="button"
              className="btn btn-primary"
              onClick={recibirDepositoDiario}
              disabled={depositando}
              style={{ width: '100%', background: 'linear-gradient(135deg, #10b981 0%, #059669 100%)', borderColor: '#059669' }}
            >
              {depositando ? 'Procesando depósito SPEI…' : 'Depositar Saldo (+$3,000 MXN)'}
            </button>
          ) : (
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
              <span className="small muted">Pagos inmediatos sin comisión</span>
              <Link to="/historial" className="btn" style={{ padding: '0.45rem 0.9rem', fontSize: '0.84rem' }}>
                Ver movimientos
              </Link>
            </div>
          )}
        </div>
      </div>

      <div className="catalog-header">
        <div>
          <h1>Catálogos de GestoPago</h1>
          <p className="catalog-sub">Servicios, recargas telefónicas, paquetes e internet con cargo directo a tu tarjeta</p>
        </div>
      </div>

      <div className="category-tabs" role="tablist" aria-label="Catálogos de GestoPago">
        <button
          type="button"
          className={`btn ${category === '' ? 'btn-primary' : ''}`}
          onClick={() => {
            setCategory('');
            setPage(0);
          }}
        >
          Todos ({items.length})
        </button>
        {categories.map((c) => {
          const count = items.filter((p) => p.categoria === c).length;
          const label =
            c === 'TELEFONIA'
              ? 'Telefonía y Recargas'
              : c === 'PAQUETES'
                ? 'Paquetes e Internet'
                : c === 'SERVICIOS'
                  ? 'Pago de Servicios'
                  : c === 'ENTRETENIMIENTO'
                    ? 'Entretenimiento y Pines'
                    : c === 'METODO_PAGO'
                      ? 'Métodos de Pago'
                      : c;
          return (
            <button
              key={c}
              type="button"
              className={`btn ${category === c ? 'btn-primary' : ''}`}
              onClick={() => {
                setCategory(c);
                setPage(0);
              }}
            >
              {label} ({count})
            </button>
          );
        })}
      </div>

      <div className="toolbar-card">
        <div className="filters">
          <div>
            <label htmlFor="search">Buscar servicio o compañía</label>
            <input
              id="search"
              type="search"
              placeholder="Ej. Telcel, CFE, Netflix..."
              value={search}
              maxLength={60}
              onChange={(e) => {
                setSearch(e.target.value);
                setPage(0);
              }}
            />
          </div>
          <div>
            <label htmlFor="category">Filtrar por categoría</label>
            <select
              id="category"
              value={category}
              onChange={(e) => {
                setCategory(e.target.value);
                setPage(0);
              }}
            >
              <option value="">Todas</option>
              {categories.map((c) => (
                <option key={c} value={c}>
                  {c}
                </option>
              ))}
            </select>
          </div>
        </div>
      </div>

      {status === 'loading' && items.length === 0 && <Loading label="Cargando catálogo…" />}
      {status === 'error' && <ErrorState message={error ?? 'Error al cargar'} onRetry={() => void load(true)} />}
      {status === 'ready' && filtered.length === 0 && <EmptyState>No se encontraron productos.</EmptyState>}

      <ul className="grid" aria-label="Productos">
        {visible.map((p) => (
          <li key={p.idProducto} className="card product-card">
            <ProductImage src={p.imagenUrl} name={p.descripcion} code={p.codigo} />
            <div className="product-meta">
              <span className="product-badge">
                {p.categoria === 'METODO_PAGO' ? 'MÉTODO DE PAGO' : p.categoria}
              </span>
              {p.montoMinimo !== undefined && p.montoMaximo !== undefined && (
                <span className="product-price">
                  {formatMoney(p.montoMinimo)} – {formatMoney(p.montoMaximo)}
                </span>
              )}
            </div>
            <h2>{p.descripcion}</h2>
            <Link className="btn btn-primary" to={`/producto/${p.idProducto}`}>
              Pagar con Tarjeta Hasani
            </Link>
          </li>
        ))}
      </ul>

      {filtered.length > PAGE_SIZE && (
        <nav className="pager" aria-label="Paginación">
          <button type="button" className="btn" disabled={current === 0} onClick={() => setPage(current - 1)}>
            Anterior
          </button>
          <span aria-live="polite">
            Página {current + 1} de {pages}
          </span>
          <button type="button" className="btn" disabled={current >= pages - 1} onClick={() => setPage(current + 1)}>
            Siguiente
          </button>
        </nav>
      )}
    </section>
  );
}
