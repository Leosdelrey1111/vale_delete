const money = new Intl.NumberFormat('es-MX', { style: 'currency', currency: 'MXN' });
const date = new Intl.DateTimeFormat('es-MX', { dateStyle: 'medium', timeStyle: 'short' });

export const formatMoney = (n: number | undefined): string => (typeof n === 'number' ? money.format(n) : '—');

export function formatDate(iso: string | undefined): string {
  if (!iso) return '—';
  const d = new Date(iso);
  return Number.isNaN(d.getTime()) ? '—' : date.format(d);
}
