const env = import.meta.env;

function intFromEnv(value: string | undefined, fallback: number): number {
  const n = Number(value);
  return Number.isInteger(n) && n > 0 ? n : fallback;
}

/** Configuración del cliente. Nunca incluir secretos aquí (se publica en el bundle). */
export const config = {
  // Vacío => mismo origen (útil detrás de un proxy inverso).
  apiBaseUrl: String(env.VITE_API_BASE_URL ?? '').replace(/\/+$/, ''),
  plataforma: 'WEB' as const,
  requestTimeoutMs: 15_000,
  sessionPollMs: 30_000,
  idServicio: intFromEnv(env.VITE_ID_SERVICIO, 101),
  distribuidor: intFromEnv(env.VITE_DISTRIBUIDOR, 1001),
  catalogCacheMs: 5 * 60_000,
  paymentPollDelayMs: 3_000,
  paymentPollMax: 5,
};
