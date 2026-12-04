import { buildTicketView } from '../domain/ticket';
import type { Payment } from '../domain/types';
import { formatMoney } from './format';

interface Props {
  payment: Payment;
}

const ICONS = { success: '✓', rejected: '✕', pending: '•' } as const;

/**
 * Ticket/comprobante oficial de una operación (aprobada, rechazada con código de GestoPago
 * o en conciliación). Presentacional: toda la lógica de datos vive en `domain/ticket`.
 */
export function TicketCard({ payment }: Props) {
  const view = buildTicketView(payment);

  return (
    <article className={`ticket ticket-${view.tone}`} aria-label={view.title} data-testid="ticket">
      <header className="ticket-header">
        <span className="ticket-icon" aria-hidden="true">
          {ICONS[view.tone]}
        </span>
        <div>
          <div className="ticket-brand">Hasani Pay · GestoPago</div>
          <h3 className="ticket-title">{view.title}</h3>
        </div>
      </header>

      <div className="ticket-summary">
        <span className="ticket-badge">{view.statusLabel}</span>
        {view.amount !== undefined && <div className="ticket-amount">{formatMoney(view.amount)}</div>}
      </div>

      <dl className="ticket-rows">
        {view.rows.map((row) => (
          <div className="ticket-row" key={row.label}>
            <dt>{row.label}</dt>
            <dd className={row.mono ? 'mono' : undefined}>{row.value}</dd>
          </div>
        ))}
      </dl>

      {view.legend && <p className="ticket-legend">{view.legend}</p>}

      <footer className="ticket-actions no-print">
        <button type="button" className="btn" onClick={() => window.print()}>
          Imprimir / Guardar PDF
        </button>
      </footer>
    </article>
  );
}
