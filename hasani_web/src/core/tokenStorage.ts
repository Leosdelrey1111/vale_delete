import type { Session } from '../domain/types';

/**
 * Token en memoria + sessionStorage (sobrevive a recargas, no a cerrar la pestaña).
 * Tradeoff: un XSS podría leerlo; una cookie httpOnly+SameSite lo evitaría pero
 * requiere soporte del backend. Mitigaciones: CSP estricta, sin dangerouslySetInnerHTML,
 * sesión única en servidor y expiración corta.
 */
const KEY = 'hasani.session';
let memory: Session | null = null;

function isSession(v: unknown): v is Session {
  if (!v || typeof v !== 'object') return false;
  const s = v as Record<string, unknown>;
  return (
    typeof s.token === 'string' &&
    typeof s.correo === 'string' &&
    typeof s.numCuenta === 'string' &&
    typeof s.clienteId === 'number' &&
    typeof s.expiresAt === 'number'
  );
}

export function saveSession(s: Session): void {
  memory = s;
  try {
    sessionStorage.setItem(KEY, JSON.stringify(s));
  } catch {
    /* almacenamiento no disponible: solo memoria */
  }
}

export function loadSession(): Session | null {
  if (!memory) {
    try {
      const raw = sessionStorage.getItem(KEY);
      const parsed: unknown = raw ? JSON.parse(raw) : null;
      if (isSession(parsed)) memory = parsed;
    } catch {
      memory = null;
    }
  }
  if (memory && memory.expiresAt <= Date.now()) {
    clearSession();
    return null;
  }
  return memory;
}

export function clearSession(): void {
  memory = null;
  try {
    sessionStorage.removeItem(KEY);
  } catch {
    /* noop */
  }
}

export const getToken = (): string | null => loadSession()?.token ?? null;
