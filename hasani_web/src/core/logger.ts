const SENSITIVE =
  /pass|pin|token|secret|secreto|otp|codigo|authorization|respaldo|otpauth|key/i;

export function redact(value: unknown, depth = 0): unknown {
  if (depth > 4) return '[…]';
  if (Array.isArray(value)) return value.map((v) => redact(v, depth + 1));
  if (value && typeof value === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      out[k] = SENSITIVE.test(k) ? '[REDACTED]' : redact(v, depth + 1);
    }
    return out;
  }
  return value;
}

type Level = 'debug' | 'info' | 'warn' | 'error';

function emit(level: Level, msg: string, ctx?: unknown) {
  if (import.meta.env.MODE === 'test') return;
  if (level === 'debug' && !import.meta.env.DEV) return;
  const safe = ctx === undefined ? '' : redact(ctx);
  console[level](`[hasani] ${msg}`, safe);
}

export const logger = {
  debug: (m: string, c?: unknown) => emit('debug', m, c),
  info: (m: string, c?: unknown) => emit('info', m, c),
  warn: (m: string, c?: unknown) => emit('warn', m, c),
  error: (m: string, c?: unknown) => emit('error', m, c),
};
