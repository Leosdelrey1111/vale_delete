import { useEffect } from 'react';
import { config } from '../../core/config';
import { isAppError } from '../../core/errors';
import { authService } from '../../data/authService';
import { useAuthStore } from './authStore';

/** Sondea /auth/session-status cada 30 s y al recuperar foco; fuerza logout si deja de ser activa. */
export function useSessionWatch(): void {
  const active = useAuthStore((s) => s.session !== null);

  useEffect(() => {
    if (!active) return;
    let stopped = false;

    const check = async () => {
      try {
        const r = await authService.sessionStatus();
        if (!stopped && r && r.activa === false) {
          useAuthStore
            .getState()
            .forceLogout('Tu sesión fue cerrada porque se inició sesión en otro dispositivo.');
        }
      } catch (e) {
        // 401 ya dispara logout global en apiClient; errores de red se ignoran (reintento en el próximo ciclo).
        if (isAppError(e) && e.kind === 'session') return;
      }
    };

    const id = window.setInterval(check, config.sessionPollMs);
    const onFocus = () => void check();
    window.addEventListener('focus', onFocus);
    return () => {
      stopped = true;
      window.clearInterval(id);
      window.removeEventListener('focus', onFocus);
    };
  }, [active]);
}
