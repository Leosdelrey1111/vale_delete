import { useCallback, useEffect, useRef, useState } from 'react';
import { config } from '../../core/config';
import { isAppError, userMessage } from '../../core/errors';
import type { PaymentApi } from '../../data/paymentService';
import { classifyPayment, rejectionMessage } from '../../domain/ticket';
import type { Payment, PaymentRequest } from '../../domain/types';

export type OutcomeKind = 'success' | 'rejected' | 'pending' | 'comm_error' | 'timeout' | 'error';

export interface Outcome {
  kind: OutcomeKind;
  message: string;
  payment?: Payment;
}

export type Phase = 'idle' | 'submitting' | 'polling' | 'done';

/** Resultados que NO permiten reenviar: el pago podría haberse aplicado. */
export const UNRESOLVED: OutcomeKind[] = ['pending', 'comm_error', 'timeout'];

const sleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms));

function classify(p: Payment): Outcome | null {
  switch (classifyPayment(p)) {
    case 'success':
      return { kind: 'success', message: p.mensaje ?? 'Pago realizado con éxito.', payment: p };
    case 'rejected':
      return { kind: 'rejected', message: rejectionMessage(p), payment: p };
    default:
      return null;
  }
}

interface Options {
  api: PaymentApi;
  pollDelayMs?: number;
  maxPolls?: number;
}

/**
 * Una "intención" de pago = una clave de idempotencia (UUID v4). La clave se conserva
 * hasta que se llama reset(); un doble clic o reintento jamás envía una segunda petición
 * mientras la primera está en curso (lock síncrono vía ref).
 */
export function usePurchase({ api, pollDelayMs = config.paymentPollDelayMs, maxPolls = config.paymentPollMax }: Options) {
  const [phase, setPhase] = useState<Phase>('idle');
  const [outcome, setOutcome] = useState<Outcome | null>(null);
  const lock = useRef(false);
  const keyRef = useRef<string | null>(null);
  const alive = useRef(true);

  useEffect(() => {
    alive.current = true;
    return () => {
      alive.current = false;
    };
  }, []);

  const finish = useCallback((o: Outcome) => {
    if (!alive.current) return;
    setOutcome(o);
    setPhase('done');
  }, []);

  const submit = useCallback(
    async (req: PaymentRequest) => {
      if (lock.current) return;
      lock.current = true;
      keyRef.current ??= crypto.randomUUID();
      setOutcome(null);
      setPhase('submitting');
      try {
        const res = await api.pay(req, keyRef.current);
        const done = classify(res);
        if (done) return finish(done);

        // PENDIENTE / PENDIENTE_CONCILIACION: nunca reenviar; consultar estado.
        if (res.idTransaccion === undefined) {
          return finish({ kind: 'pending', message: res.mensaje ?? 'El pago está en proceso.', payment: res });
        }
        if (alive.current) setPhase('polling');
        for (let i = 0; i < maxPolls && alive.current; i++) {
          await sleep(pollDelayMs);
          try {
            const st = await api.get(res.idTransaccion);
            const d = classify(st);
            if (d) return finish(d);
          } catch (e) {
            if (isAppError(e) && e.kind === 'session') {
              finish({ kind: 'error', message: userMessage(e) });
              return;
            }
          }
        }
        finish({
          kind: 'pending',
          message: 'El pago sigue en proceso de conciliación. No lo repitas; revisa tu historial más tarde.',
          payment: res,
        });
      } catch (e) {
        if (isAppError(e) && e.kind === 'timeout') {
          finish({
            kind: 'timeout',
            message: 'El servidor no respondió a tiempo. No repitas el pago: verifica tu historial antes de continuar.',
          });
        } else if (isAppError(e) && e.kind === 'network') {
          finish({
            kind: 'comm_error',
            message: 'Error de comunicación. El pago pudo haberse procesado: verifica tu historial antes de reintentar.',
          });
        } else {
          keyRef.current = null; // fallo definitivo (4xx/5xx): nueva intención permitida
          finish({ kind: 'error', message: userMessage(e) });
        }
      } finally {
        lock.current = false;
      }
    },
    [api, finish, maxPolls, pollDelayMs],
  );

  const reset = useCallback(() => {
    if (lock.current) return;
    keyRef.current = null;
    setOutcome(null);
    setPhase('idle');
  }, []);

  return { phase, outcome, submit, reset, busy: phase === 'submitting' || phase === 'polling' };
}
