import { create } from 'zustand';
import { setUnauthorizedHandler } from '../../core/apiClient';
import { isAppError } from '../../core/errors';
import { logger } from '../../core/logger';
import { clearSession, loadSession, saveSession } from '../../core/tokenStorage';
import { authService } from '../../data/authService';
import type { LoginResponse, Session } from '../../domain/types';

export const CHALLENGE_TTL_MS = 5 * 60_000;

interface AuthState {
  session: Session | null;
  /** Reto 2FA (incluye secreto de enrolamiento): SOLO en memoria, nunca persistido. */
  challenge: (LoginResponse & { receivedAt: number }) | null;
  logoutReason: string | null;
  login: (correo: string, password: string, force?: boolean) => Promise<void>;
  verify: (codigo: string) => Promise<void>;
  updateSaldo: (saldo: number) => void;
  logout: () => Promise<void>;
  forceLogout: (reason: string) => void;
  clearChallenge: () => void;
  clearLogoutReason: () => void;
}

export const useAuthStore = create<AuthState>((set, get) => ({
  session: loadSession(),
  challenge: null,
  logoutReason: null,

  async login(correo, password, force) {
    const res = await authService.login(correo, password, force);
    if (!res?.challengeId) throw new Error('Respuesta de login inválida');
    set({ challenge: { ...res, receivedAt: Date.now() }, logoutReason: null });
  },

  async verify(codigo) {
    const { challenge } = get();
    if (!challenge) throw new Error('No hay un reto 2FA activo');
    try {
      const r = await authService.verify(challenge.challengeId, codigo);
      const session: Session = {
        token: r.token,
        correo: r.correo,
        clienteId: r.clienteId,
        numCuenta: r.numCuenta,
        saldo: r.saldo,
        pinSeguridad: r.pinSeguridad,
        rol: r.rol ?? (r.correo?.toLowerCase().includes('admin') || r.correo?.toLowerCase().includes('hasani') ? 'ADMIN' : 'USER'),
        sessionId: r.sessionId,
        plataforma: r.plataforma,
        expiresAt: Date.now() + r.expiraEnMs,
      };
      saveSession(session);
      set({ session, challenge: null, logoutReason: null });
    } catch (e) {
      if (isAppError(e) && e.kind === 'otp_blocked') set({ challenge: null });
      throw e;
    }
  },

  updateSaldo(nuevoSaldo: number) {
    const s = get().session;
    if (!s) return;
    const updated: Session = { ...s, saldo: nuevoSaldo };
    saveSession(updated);
    set({ session: updated });
  },

  async logout() {
    if (get().session) {
      try {
        await authService.logout();
      } catch (e) {
        logger.warn('logout en servidor falló', { kind: isAppError(e) ? e.kind : 'unknown' });
      }
    }
    clearSession();
    set({ session: null, challenge: null });
  },

  forceLogout(reason) {
    if (!get().session) return;
    clearSession();
    set({ session: null, challenge: null, logoutReason: reason });
  },

  clearChallenge: () => set({ challenge: null }),
  clearLogoutReason: () => set({ logoutReason: null }),
}));

setUnauthorizedHandler((e) =>
  useAuthStore.getState().forceLogout(
    e.codigo === 'TOKEN_EXPIRADO'
      ? 'Tu sesión expiró. Inicia sesión de nuevo.'
      : 'Tu sesión fue cerrada porque se inició sesión en otro dispositivo.',
  ),
);
