import { useEffect, useState } from 'react';
import type { FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { Dialog } from '../../components/Dialog';
import { PasswordInput } from '../../components/PasswordInput';
import { TicketCard } from '../../components/TicketCard';
import { formatMoney } from '../../components/format';
import { config } from '../../core/config';
import { paymentService } from '../../data/paymentService';
import type { PaymentApi } from '../../data/paymentService';
import type { Product } from '../../domain/types';
import { firstError, getReferenciaRule, montoSchema, pinSchema, referenciaSchemaFor } from '../../domain/validators';
import { useAuthStore } from '../auth/authStore';
import { UNRESOLVED, usePurchase } from './usePurchase';

interface Props {
  product: Product;
  api?: PaymentApi;
  pollDelayMs?: number;
  maxPolls?: number;
}

export function PurchasePanel({ product, api = paymentService, pollDelayMs, maxPolls }: Props) {
  const session = useAuthStore((s) => s.session);
  const updateSaldo = useAuthStore((s) => s.updateSaldo);
  const { phase, outcome, submit, reset, busy } = usePurchase({ api, pollDelayMs, maxPolls });

  const refRule = getReferenciaRule(product);
  const isFixedPrice =
    product.montoMinimo !== undefined &&
    product.montoMaximo !== undefined &&
    product.montoMinimo > 0 &&
    product.montoMinimo === product.montoMaximo;

  const initialMonto = isFixedPrice
    ? String(product.montoMinimo)
    : product.montoMinimo !== undefined
      ? String(product.montoMinimo)
      : '';

  const [monto, setMonto] = useState(initialMonto);
  const [referencia, setReferencia] = useState('');
  const [pin, setPin] = useState('');
  const [montoErr, setMontoErr] = useState<string | null>(null);
  const [refErr, setRefErr] = useState<string | null>(null);
  const [pinErr, setPinErr] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [confirming, setConfirming] = useState(false);
  const [ticketModalOpen, setTicketModalOpen] = useState(false);
  const [pinErrorModal, setPinErrorModal] = useState<string | null>(null);

  const validateMonto = (v: string) =>
    isFixedPrice ? null : firstError(montoSchema(product.montoMinimo, product.montoMaximo).safeParse(v));
  const validateRef = (v: string) => firstError(referenciaSchemaFor(product).safeParse(v));
  const validatePin = (v: string) => firstError(pinSchema.safeParse(v));

  function onSubmit(ev: FormEvent) {
    ev.preventDefault();
    if (busy) return;
    const mErr = validateMonto(monto);
    const rErr = validateRef(referencia);
    const pErr = validatePin(pin);
    setMontoErr(mErr);
    setRefErr(rErr);
    setPinErr(pErr);
    if (mErr || rErr || pErr) {
      setError(null);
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
    if (busy) return;
    setConfirming(false);
    if (!session || !session.numCuenta || !session.clienteId) {
      setError('Tu sesión no tiene una cuenta bancaria válida asociada. Inicia sesión de nuevo.');
      return;
    }
    const parsed = montoSchema(product.montoMinimo, product.montoMaximo).parse(monto);
    const pinValue = pin;
    setPin('');
    void submit({
      numCuenta: session.numCuenta,
      clienteId: session.clienteId,
      idServicio: product.idServicio ?? config.idServicio,
      idProducto: product.idProducto,
      precio: parsed,
      distribuidor: config.distribuidor,
      telefonoReferencia: referencia.trim(),
      bandera: '0',
      pin: pinValue,
    });
  }

  useEffect(() => {
    if (outcome?.kind === 'success' && typeof outcome.payment?.saldoRestante === 'number') {
      updateSaldo(outcome.payment.saldoRestante);
    }
    if (outcome?.kind === 'error' && /pin|nip|pass seguro|c[oó]digo de seguridad|autorizaci[oó]n/i.test(outcome.message)) {
      setPinErrorModal(outcome.message);
      reset();
      return;
    }
    if (outcome?.payment) {
      setTicketModalOpen(true);
    }
  }, [outcome, updateSaldo, reset]);

  const showForm = phase === 'idle' || phase === 'submitting' || phase === 'polling';

  return (
    <div className="card purchase">
      <div className="purchase-head">
        <span className="login-form-eyebrow" style={{ marginBottom: '0.2rem' }}>Pago con Tarjeta Hasani</span>
        <h2 style={{ margin: 0, fontSize: '1.25rem' }}>Realizar pago</h2>
      </div>

      {showForm && (
        <form onSubmit={onSubmit} noValidate>
          <div className="pay-account-bar">
            <div>
              <span className="pay-account-label">Cuenta / Tarjeta</span>
              <strong className="pay-account-val">{session?.numCuenta ?? 'N/A'}</strong>
            </div>
            <div style={{ textAlign: 'right' }}>
              <span className="pay-account-label">Saldo disponible</span>
              <strong className="pay-account-saldo">
                {session?.saldo !== undefined ? formatMoney(session.saldo) : 'Consultando...'}
              </strong>
            </div>
          </div>
          <label htmlFor="monto">{isFixedPrice ? 'Monto fijo ($)' : 'Monto ($)'}</label>
          <input
            id="monto"
            inputMode="decimal"
            maxLength={13}
            placeholder={`Entre $${product.montoMinimo} y $${product.montoMaximo}`}
            value={monto}
            readOnly={isFixedPrice}
            disabled={busy || isFixedPrice}
            style={isFixedPrice ? { backgroundColor: '#f1f5f9', color: '#334155', fontWeight: 700, cursor: 'not-allowed' } : undefined}
            onChange={(e) => {
              if (isFixedPrice) return;
              let v = e.target.value.replace(/[^0-9.]/g, '');
              const parts = v.split('.');
              if (parts.length > 2) v = `${parts[0]}.${parts.slice(1).join('')}`;
              if (parts[1] && parts[1].length > 2) v = `${parts[0]}.${parts[1].slice(0, 2)}`;
              const next = v.slice(0, 13);
              setMonto(next);
              setMontoErr(next.length > 0 ? validateMonto(next) : null);
            }}
            onBlur={() => setMontoErr(validateMonto(monto))}
            autoComplete="off"
          />
          {montoErr && <div className="form-error">{montoErr}</div>}
          <label htmlFor="referencia">
            {refRule.label} <span style={{ color: '#64748b', fontWeight: 500, fontSize: '0.78rem' }}>· {refRule.tipo}</span>
          </label>
          <input
            id="referencia"
            inputMode={refRule.digitsOnly ? 'numeric' : 'text'}
            placeholder={refRule.placeholder}
            value={referencia}
            onChange={(e) => {
              const raw = e.target.value;
              const cleaned = refRule.digitsOnly
                ? raw.replace(/\D/g, '')
                : raw.replace(/[^0-9A-Za-z-]/g, '');
              const next = cleaned.slice(0, refRule.max);
              setReferencia(next);
              setRefErr(next.length > 0 ? validateRef(next) : null);
            }}
            onBlur={() => setRefErr(validateRef(referencia))}
            maxLength={refRule.max}
            disabled={busy}
            autoComplete="off"
          />
          {refErr && <div className="form-error">{refErr}</div>}
          <label htmlFor="pin">PIN de seguridad (4 dígitos)</label>
          <PasswordInput
            id="pin"
            inputMode="numeric"
            placeholder="4 dígitos"
            value={pin}
            onChange={(e) => {
              const next = e.target.value.replace(/\D/g, '').slice(0, 4);
              setPin(next);
              setPinErr(next.length > 0 ? validatePin(next) : null);
            }}
            onBlur={() => setPinErr(validatePin(pin))}
            maxLength={4}
            disabled={busy}
            autoComplete="off"
          />
          {pinErr && <div className="form-error">{pinErr}</div>}
          <small style={{ display: 'block', marginTop: '6px', color: '#64748b', fontSize: '13px', lineHeight: 1.5 }}>
            Para autorizar el pago, ingresa el <strong>PIN de 4 dígitos</strong> enviado a tu correo electrónico.
          </small>
          {busy && (
            <div className="processing-banner" role="status">
              <span className="spinner" aria-hidden="true" />
              <div>
                <div style={{ fontWeight: 700, fontSize: '0.9rem' }}>
                  {phase === 'submitting' ? 'Procesando pago con GestoPago…' : 'Confirmando estado de la transacción…'}
                </div>
                <div style={{ fontSize: '0.78rem', color: '#475569' }}>
                  No cierres esta ventana; estamos validando la respuesta del proveedor.
                </div>
              </div>
            </div>
          )}
          <div aria-live="polite" className="form-error">
            {error}
          </div>
          <button type="submit" className="btn btn-primary" disabled={busy} style={{ width: '100%' }}>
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
          <div style={{ display: 'flex', gap: '0.6rem', flexWrap: 'wrap', marginTop: '0.85rem' }}>
            {outcome.payment && (
              <button type="button" className="btn btn-primary" onClick={() => setTicketModalOpen(true)}>
                Ver comprobante
              </button>
            )}
            {UNRESOLVED.includes(outcome.kind) ? (
              <Link to="/historial" className="btn">
                Ver historial
              </Link>
            ) : (
              <>
                <button
                  type="button"
                  className="btn"
                  onClick={() => {
                    setTicketModalOpen(false);
                    const wasSuccess = outcome.kind === 'success';
                    reset();
                    setPin('');
                    if (wasSuccess) {
                      setMonto(initialMonto);
                      setReferencia('');
                    } else if (isFixedPrice) {
                      setMonto(initialMonto);
                    }
                  }}
                >
                  {outcome.kind === 'success' ? 'Nuevo pago' : 'Intentar de nuevo'}
                </button>
                <Link to="/historial" className="btn btn-ghost">
                  Ver en historial
                </Link>
              </>
            )}
          </div>
        </div>
      )}

      {pinErrorModal && (
        <Dialog
          title="PIN o autorización inválida"
          onClose={() => setPinErrorModal(null)}
          actions={
            <button type="button" className="btn btn-primary" onClick={() => setPinErrorModal(null)}>
              Corregir PIN
            </button>
          }
        >
          <p style={{ margin: 0, color: '#991b1b', fontWeight: 600 }}>{pinErrorModal}</p>
          <p className="small muted" style={{ marginTop: '0.6rem', marginBottom: 0 }}>
            Tus datos de monto y referencia se conservan para que solo ingreses el PIN correcto.
          </p>
        </Dialog>
      )}

      {ticketModalOpen && outcome?.payment && (
        <Dialog
          title="Comprobante Oficial de Operación"
          onClose={() => setTicketModalOpen(false)}
          actions={
            <>
              <Link to="/historial" className="btn" onClick={() => setTicketModalOpen(false)}>
                Ver en historial
              </Link>
              <button type="button" className="btn btn-primary" onClick={() => setTicketModalOpen(false)}>
                Cerrar
              </button>
            </>
          }
        >
          <TicketCard payment={outcome.payment} />
        </Dialog>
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
