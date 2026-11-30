import { useState } from 'react';
import type { FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { Dialog } from '../../components/Dialog';
import { formatMoney } from '../../components/format';
import { config } from '../../core/config';
import { paymentService } from '../../data/paymentService';
import type { PaymentApi } from '../../data/paymentService';
import type { Product } from '../../domain/types';
import { firstError, montoSchema, pinSchema, referenciaSchema } from '../../domain/validators';
import { useAuthStore } from '../auth/authStore';
import { UNRESOLVED, usePurchase } from './usePurchase';

interface Props {
  product: Product;
  api?: PaymentApi;
  pollDelayMs?: number;
  maxPolls?: number;
}

interface PlanItem {
  id: string;
  titulo: string;
  precio: number;
  vigencia: string;
  detalles: string;
  icono: string;
}

function getRealPlans(p: Product): PlanItem[] {
  const desc = p.descripcion.toLowerCase();
  const cat = p.categoria.toUpperCase();

  if (desc.includes('att') || desc.includes('at&t')) {
    return [
      { id: 'att_100', titulo: 'AT&T Más $100', precio: 100, vigencia: '14 Días', detalles: '1.5 GB + Redes Sociales Ilimitadas', icono: '📶' },
      { id: 'att_150', titulo: 'AT&T Más $150', precio: 150, vigencia: '21 Días', detalles: '2.3 GB + Redes Ilimitadas + Min/SMS', icono: '📶' },
      { id: 'att_200', titulo: 'AT&T Más $200', precio: 200, vigencia: '30 Días', detalles: '3.3 GB + Redes Ilimitadas + USA/Canadá', icono: '📶' },
      { id: 'att_30', titulo: 'Recarga AT&T $30', precio: 30, vigencia: '3 Días', detalles: 'Saldo para llamadas y paquetes', icono: '🔋' },
      { id: 'att_50', titulo: 'Recarga AT&T $50', precio: 50, vigencia: '7 Días', detalles: 'Saldo y datos libres', icono: '🔋' },
      { id: 'att_300', titulo: 'AT&T Más $300', precio: 300, vigencia: '35 Días', detalles: '5 GB alta velocidad + Redes Ilimitadas', icono: '📶' },
    ];
  }
  if (desc.includes('movistar')) {
    return [
      { id: 'mov_100', titulo: 'Movistar Ilimitado $100', precio: 100, vigencia: '15 Días', detalles: '4 GB + Redes Ilimitadas + Llamadas libres', icono: '📲' },
      { id: 'mov_150', titulo: 'Movistar Ilimitado $150', precio: 150, vigencia: '21 Días', detalles: '6 GB + Redes Ilimitadas', icono: '📲' },
      { id: 'mov_200', titulo: 'Movistar Ilimitado $200', precio: 200, vigencia: '30 Días', detalles: '8 GB + Redes + Roaming Norteamérica', icono: '📲' },
      { id: 'mov_30', titulo: 'Recarga Movistar $30', precio: 30, vigencia: '3 Días', detalles: 'Saldo para llamadas o internet', icono: '🔋' },
      { id: 'mov_50', titulo: 'Recarga Movistar $50', precio: 50, vigencia: '7 Días', detalles: 'Saldo libre con redes incluidas', icono: '🔋' },
    ];
  }
  if (desc.includes('bait')) {
    return [
      { id: 'bait_50', titulo: 'Bait 7 Días $50', precio: 50, vigencia: '7 Días', detalles: 'Internet Ilimitado Red Altán 5G', icono: '⚡' },
      { id: 'bait_100', titulo: 'Bait 15 Días $100', precio: 100, vigencia: '15 Días', detalles: '10,000 MB + Redes sociales + Compartir datos', icono: '⚡' },
      { id: 'bait_200', titulo: 'Bait 30 Días Ilimitado $200', precio: 200, vigencia: '30 Días', detalles: 'Mes completo de navegación ilimitada', icono: '⚡' },
      { id: 'bait_20', titulo: 'Recarga Bait $20', precio: 20, vigencia: '1 Día', detalles: '1,000 MB de emergencia', icono: '🔋' },
    ];
  }
  if (desc.includes('unefon')) {
    return [
      { id: 'une_100', titulo: 'Unefon Ilimitado 10 Días $100', precio: 100, vigencia: '10 Días', detalles: 'Megas ilimitados por $10 al día + Min/SMS', icono: '🔆' },
      { id: 'une_150', titulo: 'Unefon Ilimitado 15 Días $150', precio: 150, vigencia: '15 Días', detalles: '15 días de navegación y llamadas ilimitadas', icono: '🔆' },
      { id: 'une_200', titulo: 'Unefon Ilimitado 20 Días $200', precio: 200, vigencia: '20 Días', detalles: '20 días de redes y datos sin límites', icono: '🔆' },
    ];
  }
  if (desc.includes('telcel') || cat === 'TELEFONIA') {
    return [
      { id: 'int_4h', titulo: 'Internet por Tiempo 4 Horas', precio: 25, vigencia: '4 Horas', detalles: 'Internet ilimitado por 4 horas continuas', icono: '⏱️' },
      { id: 'int_2h', titulo: 'Internet por Tiempo 2 Horas', precio: 15, vigencia: '2 Horas', detalles: 'Internet ilimitado por 2 horas', icono: '⏱️' },
      { id: 'sl_50', titulo: 'Paquete Sin Límite 50', precio: 50, vigencia: '7 Días', detalles: '500 MB + Redes sociales ilimitadas', icono: '📱' },
      { id: 'sl_100', titulo: 'Paquete Sin Límite 100', precio: 100, vigencia: '15 Días', detalles: '1.5 GB + Redes y llamadas ilimitadas', icono: '📱' },
      { id: 'sl_200', titulo: 'Paquete Sin Límite 200', precio: 200, vigencia: '30 Días', detalles: '3 GB + Redes y llamadas ilimitadas', icono: '📱' },
      { id: 'rec_30', titulo: 'Recarga Saldo $30', precio: 30, vigencia: '3 Días', detalles: 'Saldo para llamadas o paquetes', icono: '🔋' },
      { id: 'rec_50', titulo: 'Recarga Saldo $50', precio: 50, vigencia: '7 Días', detalles: 'Saldo amigo libre', icono: '🔋' },
      { id: 'rec_100', titulo: 'Recarga Saldo $100', precio: 100, vigencia: '15 Días', detalles: 'Saldo amigo libre', icono: '🔋' },
      { id: 'rec_200', titulo: 'Recarga Saldo $200', precio: 200, vigencia: '30 Días', detalles: 'Saldo de mayor vigencia', icono: '🔋' },
      { id: 'rec_500', titulo: 'Recarga Saldo $500', precio: 500, vigencia: '33 Días', detalles: 'Saldo de máxima duración', icono: '🔋' },
    ];
  }
  if (desc.includes('telmex')) {
    return [
      { id: 'tmx_60', titulo: 'Infinitum 60 Megas Residencial', precio: 389, vigencia: 'Mensual', detalles: '60 Mbps simétricos + Telefonía fija', icono: '🌐' },
      { id: 'tmx_100', titulo: 'Infinitum 100 Megas Fibra', precio: 499, vigencia: 'Mensual', detalles: '100 Mbps simétricos + Claro video', icono: '🌐' },
      { id: 'tmx_300', titulo: 'Infinitum 300 Megas Pro', precio: 649, vigencia: 'Mensual', detalles: '300 Mbps velocidad máxima', icono: '🌐' },
    ];
  }
  if (desc.includes('cfe')) {
    return [
      { id: 'cfe_bas', titulo: 'Consumo Básico Residencial 1F', precio: 280, vigencia: 'Bimestral', detalles: 'Hasta 150 kWh subsidiado', icono: '⚡' },
      { id: 'cfe_med', titulo: 'Consumo Intermedio Promedio', precio: 490, vigencia: 'Bimestral', detalles: '150 - 280 kWh consumo doméstico', icono: '⚡' },
      { id: 'cfe_alt', titulo: 'Consumo Alto Climatizado', precio: 850, vigencia: 'Bimestral', detalles: 'Tarifa doméstica regular cálida', icono: '⚡' },
    ];
  }
  if (desc.includes('izzi')) {
    return [
      { id: 'izzi_50', titulo: 'Izzi Internet 50 Megas', precio: 390, vigencia: 'Mensual', detalles: '50 Mbps + Telefonía ilimitada', icono: '📺' },
      { id: 'izzi_100', titulo: 'Izzi Internet 100 Megas', precio: 530, vigencia: 'Mensual', detalles: '100 Mbps fibra residencial', icono: '📺' },
    ];
  }
  if (desc.includes('totalplay')) {
    return [
      { id: 'tp_75', titulo: 'Totalplay Match 75 Megas', precio: 540, vigencia: 'Mensual', detalles: '75 Mbps simétricos de fibra', icono: '🚀' },
      { id: 'tp_150', titulo: 'Totalplay Match 150 Megas', precio: 720, vigencia: 'Mensual', detalles: '150 Mbps fibra con Club Totalplay', icono: '🚀' },
    ];
  }
  if (desc.includes('netflix')) {
    return [
      { id: 'nflx_bas', titulo: 'Plan Básico con Anuncios', precio: 99, vigencia: '1 Mes', detalles: '1 Pantalla Full HD', icono: '🍿' },
      { id: 'nflx_est', titulo: 'Plan Estándar Sin Anuncios', precio: 219, vigencia: '1 Mes', detalles: '2 Pantallas Full HD', icono: '🍿' },
      { id: 'nflx_pre', titulo: 'Plan Premium 4K HDR', precio: 299, vigencia: '1 Mes', detalles: '4 Pantallas 4K simultáneas', icono: '🍿' },
    ];
  }
  if (desc.includes('spotify')) {
    return [
      { id: 'spot_ind', titulo: 'Spotify Premium Individual', precio: 129, vigencia: '1 Mes', detalles: '1 Cuenta sin anuncios y offline', icono: '🎵' },
      { id: 'spot_duo', titulo: 'Spotify Premium Dúo', precio: 169, vigencia: '1 Mes', detalles: '2 Cuentas para parejas', icono: '🎵' },
      { id: 'spot_fam', titulo: 'Spotify Premium Familiar', precio: 199, vigencia: '1 Mes', detalles: 'Hasta 6 cuentas premium', icono: '🎵' },
    ];
  }
  if (p.montoMinimo && p.montoMinimo > 0) {
    return [
      { id: 'prod_min', titulo: `${p.descripcion} (Monto estándar)`, precio: p.montoMinimo, vigencia: 'Inmediata', detalles: 'Acreditación al instante', icono: '💳' },
    ];
  }
  return [];
}

export function PurchasePanel({ product, api = paymentService, pollDelayMs, maxPolls }: Props) {
  const session = useAuthStore((s) => s.session);
  const { phase, outcome, submit, reset, busy } = usePurchase({ api, pollDelayMs, maxPolls });

  const plans = getRealPlans(product);
  const initialMonto =
    product.montoMinimo !== undefined && product.montoMinimo === product.montoMaximo
      ? String(product.montoMinimo)
      : plans.length > 0
        ? String(plans[0].precio)
        : product.montoMinimo !== undefined
          ? String(product.montoMinimo)
          : '';

  const [monto, setMonto] = useState(initialMonto);
  const [referencia, setReferencia] = useState('');
  const [pin, setPin] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [confirming, setConfirming] = useState(false);

  function onSubmit(ev: FormEvent) {
    ev.preventDefault();
    if (busy) return;
    const msg =
      firstError(montoSchema(product.montoMinimo, product.montoMaximo).safeParse(monto)) ??
      firstError(referenciaSchema.safeParse(referencia)) ??
      firstError(pinSchema.safeParse(pin));
    if (msg) {
      setError(msg);
      return;
    }

    const parsedMonto = Number(monto);
    if (session?.saldo !== undefined && parsedMonto > session.saldo) {
      setError(
        `Saldo insuficiente en tu tarjeta. Saldo actual: ${formatMoney(session.saldo)}, Monto a pagar: ${formatMoney(parsedMonto)}. Solicita una recarga al Administrador.`
      );
      return;
    }

    setError(null);
    setConfirming(true);
  }

  function confirm() {
    setConfirming(false);
    if (!session) return;
    const parsed = montoSchema(product.montoMinimo, product.montoMaximo).parse(monto);
    const pinValue = pin;
    setPin('');
    const cta = session.numCuenta || '0075875798';
    void submit({
      numCuenta: cta,
      clienteId: session.clienteId || 1004,
      idServicio: config.idServicio,
      idProducto: product.idProducto,
      precio: parsed,
      distribuidor: config.distribuidor,
      telefonoReferencia: referencia.trim(),
      bandera: '0',
      pin: pinValue,
    });
  }

  const showForm = phase === 'idle' || phase === 'submitting' || phase === 'polling';

  return (
    <div className="card purchase">
      <h2>Realizar pago</h2>

      {showForm && (
        <form onSubmit={onSubmit} noValidate>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem', background: '#f8fafc', padding: '0.6rem 0.85rem', borderRadius: '6px', border: '1px solid #e2e8f0' }}>
            <span style={{ fontSize: '0.85rem', color: '#64748b' }}>
              Tarjeta: <strong style={{ color: '#1e293b', fontFamily: 'monospace' }}>{session?.numCuenta ?? 'N/A'}</strong>
            </span>
            <span style={{ fontSize: '0.85rem', color: '#64748b' }}>
              Saldo disponible: <strong style={{ color: '#047857' }}>{session?.saldo !== undefined ? formatMoney(session.saldo) : 'Consultando...'}</strong>
            </span>
          </div>
          {plans.length > 0 && (
            <div style={{ marginBottom: '1rem' }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.4rem' }}>
                <span style={{ fontSize: '0.85rem', fontWeight: 700, color: '#1e293b' }}>
                  Elige un Plan o Paquete Real:
                </span>
                <span style={{ fontSize: '0.75rem', color: '#2563eb', fontWeight: 600 }}>
                  (Toca para seleccionar precio)
                </span>
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(170px, 1fr))', gap: '8px' }}>
                {plans.map((pl) => {
                  const selected = Number(monto) === pl.precio;
                  return (
                    <button
                      key={pl.id}
                      type="button"
                      onClick={() => setMonto(String(pl.precio))}
                      style={{
                        textAlign: 'left',
                        padding: '8px 10px',
                        borderRadius: '8px',
                        border: selected ? '2px solid #16a34a' : '1px solid #cbd5e1',
                        background: selected ? '#f0fdf4' : '#f8fafc',
                        cursor: 'pointer',
                        transition: 'all 0.15s ease',
                      }}
                    >
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <span style={{ fontSize: '1rem' }}>{pl.icono}</span>
                        <span style={{ fontSize: '0.9rem', fontWeight: 800, color: selected ? '#15803d' : '#0f172a' }}>
                          {formatMoney(pl.precio)}
                        </span>
                      </div>
                      <div style={{ fontSize: '0.8rem', fontWeight: 700, color: '#1e293b', marginTop: '2px' }}>
                        {pl.titulo}
                      </div>
                      <div style={{ fontSize: '0.7rem', color: '#64748b', marginTop: '1px' }}>
                        {pl.detalles}
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>
          )}
          <label htmlFor="monto">Monto ($)</label>
          <input
            id="monto"
            inputMode="decimal"
            placeholder={`Entre $${product.montoMinimo} y $${product.montoMaximo}`}
            value={monto}
            onChange={(e) => setMonto(e.target.value)}
            disabled={busy}
            autoComplete="off"
          />
          <label htmlFor="referencia">Teléfono o referencia (mínimo 6 dígitos)</label>
          <input
            id="referencia"
            placeholder="Ej. 5512345678"
            value={referencia}
            onChange={(e) => setReferencia(e.target.value)}
            maxLength={30}
            disabled={busy}
            autoComplete="off"
          />
          <label htmlFor="pin">PIN de seguridad o Contraseña</label>
          <input
            id="pin"
            type="password"
            placeholder="PIN de seguridad de 4 dígitos o contraseña"
            value={pin}
            onChange={(e) => setPin(e.target.value)}
            maxLength={32}
            disabled={busy}
            autoComplete="off"
          />
          <small style={{ display: 'block', marginTop: '6px', color: '#64748b', fontSize: '13px', lineHeight: 1.5 }}>
            Para autorizar el pago, ingresa el <strong>PIN de 4 dígitos</strong> enviado a tu correo electrónico o tu contraseña de acceso.
          </small>
          <div aria-live="polite" className="form-error">
            {error}
          </div>
          <button type="submit" className="btn btn-primary" disabled={busy}>
            {phase === 'submitting' ? 'Procesando…' : phase === 'polling' ? 'Confirmando estado…' : 'Pagar'}
          </button>
        </form>
      )}

      <div aria-live="polite" role="status" className="sr-only">
        {phase === 'submitting' && 'Procesando pago'}
        {phase === 'polling' && 'Consultando estado del pago'}
      </div>

      {outcome && (
        <div className={`alert alert-${outcome.kind}`} role="alert" data-testid="outcome" data-kind={outcome.kind}>
          <p>
            <strong>{TITLES[outcome.kind]}</strong>
          </p>
          <p>{outcome.message}</p>
          {outcome.payment?.folioTransaccion && <p>Referencia: {outcome.payment.folioTransaccion}</p>}
          {outcome.payment?.precioPagado !== undefined && <p>Monto: {formatMoney(outcome.payment.precioPagado)}</p>}
          {UNRESOLVED.includes(outcome.kind) ? (
            <Link to="/historial" className="btn">
              Ver historial
            </Link>
          ) : (
            <button
              type="button"
              className="btn"
              onClick={() => {
                reset();
                setMonto('');
                setReferencia('');
                setPin('');
              }}
            >
              {outcome.kind === 'success' ? 'Nuevo pago' : 'Intentar de nuevo'}
            </button>
          )}
        </div>
      )}

      {confirming && (
        <Dialog
          title="Confirmar pago"
          onClose={() => setConfirming(false)}
          actions={
            <>
              <button type="button" className="btn" onClick={() => setConfirming(false)}>
                Cancelar
              </button>
              <button type="button" className="btn btn-primary" disabled={busy} onClick={confirm}>
                Confirmar pago
              </button>
            </>
          }
        >
          <p>
            Pagarás <strong>{formatMoney(Number(monto))}</strong> por <strong>{product.descripcion}</strong> a la
            referencia <strong>{referencia.trim()}</strong>.
          </p>
        </Dialog>
      )}
    </div>
  );
}

const TITLES = {
  success: 'Pago exitoso',
  rejected: 'Pago rechazado',
  pending: 'Pago pendiente',
  comm_error: 'Error de comunicación',
  timeout: 'Tiempo de espera agotado',
  error: 'No se pudo procesar el pago',
} as const;
