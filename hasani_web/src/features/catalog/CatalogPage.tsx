import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { EmptyState, ErrorState, Loading } from '../../components/States';
import { ProductImage } from '../../components/ProductImage';
import { formatMoney } from '../../components/format';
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
    navigator.clipboard.writeText(texto);
    showToast(`✅ ${label} copiado al portapapeles`);
  }

  async function recibirDepositoDiario() {
    if (!session || depositando) return;
    setDepositando(true);
    try {
      const cta = session.numCuenta || '0075875798';
      const res = await paymentService.deposit(cta, 3000, 'Depósito diario SPEI Hasani Pay');
      const nuevo = res.saldoRestante ?? ((session.saldo ?? 0) + 3000);
      updateSaldo(nuevo);
      showToast(`⚡ ¡Depósito de $3,000.00 MXN recibido con éxito! (Folio: ${res.folioTransaccion ?? 'SPEI'})`);
    } catch (err: any) {
      showToast(`❌ Error al aplicar depósito: ${err.message ?? err}`);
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

      {/* ================= TARJETA FINTECH ESTILO MERCADO PAGO ================= */}
      <div
        style={{
          background: 'linear-gradient(135deg, #0284c7 0%, #0369a1 40%, #0f172a 100%)',
          borderRadius: '20px',
          padding: '24px',
          color: '#ffffff',
          marginBottom: '2rem',
          boxShadow: '0 20px 35px -10px rgba(2, 132, 199, 0.45)',
          position: 'relative',
          overflow: 'hidden',
        }}
      >
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '16px' }}>
          <div>
            <div style={{ fontSize: '12px', letterSpacing: '2px', textTransform: 'uppercase', opacity: 0.85, fontWeight: 700 }}>
              Hasani Pay Digital Card
            </div>
            <div style={{ fontSize: '20px', fontWeight: 800, letterSpacing: '0.5px' }}>
              Valeria Guadalupe Calvillo Mendoza
            </div>
          </div>
          <div style={{ display: 'flex', gap: '8px', alignItems: 'center' }}>
            <span style={{ fontSize: '11px', background: 'rgba(255,255,255,0.2)', padding: '4px 10px', borderRadius: '12px', fontWeight: 600 }}>
              DEBIT
            </span>
            <div style={{ display: 'flex' }}>
              <div style={{ width: '22px', height: '22px', borderRadius: '50%', background: '#eb001b', opacity: 0.9 }}></div>
              <div style={{ width: '22px', height: '22px', borderRadius: '50%', background: '#f79e1b', marginLeft: '-10px', opacity: 0.9 }}></div>
            </div>
          </div>
        </div>

        {/* Chip y Contactless */}
        <div style={{ display: 'flex', alignItems: 'center', gap: '12px', marginBottom: '16px' }}>
          <div
            style={{
              width: '42px',
              height: '32px',
              borderRadius: '6px',
              background: 'linear-gradient(135deg, #fcd34d 0%, #d97706 100%)',
              border: '1px solid #b45309',
              boxShadow: 'inset 0 1px 2px rgba(255,255,255,0.4)',
            }}
          />
          <span style={{ fontSize: '18px', opacity: 0.85 }}>📶</span>
        </div>

        {/* Número de Tarjeta y Botones */}
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '14px' }}>
          <div style={{ fontFamily: 'monospace', fontSize: '20px', letterSpacing: '3px', fontWeight: 700 }}>
            {ocultarDatos ? '4152 •••• •••• 5798' : '4152 3140 0075 5798'}
          </div>
          <div style={{ display: 'flex', gap: '8px' }}>
            <button
              type="button"
              onClick={() => setOcultarDatos(!ocultarDatos)}
              style={{
                background: 'rgba(255,255,255,0.15)',
                border: 'none',
                color: '#fff',
                padding: '6px 12px',
                borderRadius: '8px',
                cursor: 'pointer',
                fontSize: '12px',
                fontWeight: 600,
              }}
            >
              {ocultarDatos ? '👁️ Ver datos' : '🔒 Ocultar'}
            </button>
            <button
              type="button"
              onClick={() => copiar('4152314000755798', 'Número de tarjeta')}
              style={{
                background: 'rgba(255,255,255,0.15)',
                border: 'none',
                color: '#fff',
                padding: '6px 12px',
                borderRadius: '8px',
                cursor: 'pointer',
                fontSize: '12px',
                fontWeight: 600,
              }}
            >
              📋 Copiar
            </button>
          </div>
        </div>

        {/* Vencimiento, CVV y CLABE */}
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '20px', alignItems: 'center', marginBottom: '18px', fontSize: '13px' }}>
          <div>
            <span style={{ opacity: 0.75, display: 'block', fontSize: '11px' }}>VENCE</span>
            <strong>11/29</strong>
          </div>
          <div>
            <span style={{ opacity: 0.75, display: 'block', fontSize: '11px' }}>CVV</span>
            <strong>{ocultarDatos ? '•••' : '734'}</strong>
          </div>
          <div>
            <span style={{ opacity: 0.75, display: 'block', fontSize: '11px' }}>CLABE INTERBANCARIA</span>
            <span style={{ fontFamily: 'monospace', fontWeight: 700 }}>
              012180007587579801{' '}
              <button
                type="button"
                onClick={() => copiar('012180007587579801', 'CLABE')}
                style={{
                  background: 'none',
                  border: 'none',
                  color: '#38bdf8',
                  cursor: 'pointer',
                  fontWeight: 'bold',
                  padding: '0 4px',
                }}
              >
                (Copiar)
              </button>
            </span>
          </div>
        </div>

        {/* Saldo y Botón de Depósito Diario */}
        <div
          style={{
            borderTop: '1px solid rgba(255,255,255,0.18)',
            paddingTop: '16px',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            flexWrap: 'wrap',
            gap: '12px',
          }}
        >
          <div>
            <div style={{ fontSize: '12px', opacity: 0.8, textTransform: 'uppercase', letterSpacing: '1px' }}>
              Saldo disponible en tarjeta
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <span style={{ fontSize: '26px', fontWeight: 900, color: '#4ade80' }}>
                {ocultarSaldo ? '$ ••••••' : formatMoney(session?.saldo ?? 0)}
              </span>
              <button
                type="button"
                onClick={() => setOcultarSaldo(!ocultarSaldo)}
                style={{ background: 'none', border: 'none', color: '#fff', cursor: 'pointer', fontSize: '16px' }}
                title="Mostrar/ocultar saldo"
              >
                {ocultarSaldo ? '👁️' : '🙈'}
              </button>
            </div>
          </div>

          {session?.rol === 'ADMIN' ? (
            <button
              type="button"
              onClick={recibirDepositoDiario}
              disabled={depositando}
              style={{
                background: 'linear-gradient(135deg, #10b981 0%, #059669 100%)',
                color: '#ffffff',
                border: 'none',
                borderRadius: '12px',
                padding: '12px 22px',
                fontSize: '14px',
                fontWeight: 800,
                cursor: depositando ? 'not-allowed' : 'pointer',
                boxShadow: '0 8px 20px -4px rgba(16, 185, 129, 0.5)',
                display: 'flex',
                alignItems: 'center',
                gap: '8px',
              }}
            >
              {depositando ? 'Procesando depósito SPEI…' : '⚡ Depositar Saldo (+$3,000 MXN)'}
            </button>
          ) : (
            <div
              style={{
                background: 'rgba(255,255,255,0.12)',
                borderRadius: '10px',
                padding: '10px 16px',
                fontSize: '12px',
                color: '#e2e8f0',
                display: 'flex',
                alignItems: 'center',
                gap: '6px',
              }}
            >
              <span>🔒</span>
              <span>Solo el Administrador puede acreditar depósitos directos a esta tarjeta.</span>
            </div>
          )}
        </div>
      </div>

      <h1>Catálogo de Servicios y Recargas</h1>
      <div className="filters">
        <div>
          <label htmlFor="search">Buscar</label>
          <input
            id="search"
            type="search"
            placeholder="Ej. Telcel, CFE..."
            value={search}
            maxLength={60}
            onChange={(e) => {
              setSearch(e.target.value);
              setPage(0);
            }}
          />
        </div>
        <div>
          <label htmlFor="category">Categoría</label>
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

      {status === 'loading' && items.length === 0 && <Loading label="Cargando catálogo…" />}
      {status === 'error' && <ErrorState message={error ?? 'Error al cargar'} onRetry={() => void load(true)} />}
      {status === 'ready' && filtered.length === 0 && <EmptyState>No se encontraron productos.</EmptyState>}

      <ul className="grid" aria-label="Productos">
        {visible.map((p) => (
          <li key={p.idProducto} className="card product-card">
            <ProductImage src={p.imagenUrl} name={p.descripcion} code={p.codigo} />
            <h2>{p.descripcion}</h2>
            <p className="muted">{p.categoria}</p>
            {p.montoMinimo !== undefined && p.montoMaximo !== undefined && (
              <p className="small">
                {formatMoney(p.montoMinimo)} – {formatMoney(p.montoMaximo)}
              </p>
            )}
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
