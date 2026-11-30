import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { loadSession } from '../core/tokenStorage';
import { useAuthStore } from '../features/auth/authStore';

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

const verifyOk = {
  token: 'jwt-token',
  tipoToken: 'Bearer',
  correo: 'a@b.com',
  clienteId: 7,
  numCuenta: '1234567890',
  sessionId: 's1',
  plataforma: 'WEB',
  expiraEnMs: 60_000,
};

beforeEach(() => {
  useAuthStore.setState({ session: null, challenge: null, logoutReason: null });
});
afterEach(() => vi.unstubAllGlobals());

describe('auth store', () => {
  it('login guarda el reto sin persistir secretos y verify crea la sesión', async () => {
    const f = vi
      .fn()
      .mockResolvedValueOnce(
        json(200, { requiere2fa: true, challengeId: 'c1', requiereEnrolamiento: true, secretoBase32: 'SECRET' }),
      )
      .mockResolvedValueOnce(json(200, verifyOk));
    vi.stubGlobal('fetch', f);

    await useAuthStore.getState().login('a@b.com', 'pw');
    expect(useAuthStore.getState().challenge?.challengeId).toBe('c1');
    expect(JSON.stringify(sessionStorage)).not.toContain('SECRET');
    expect(JSON.parse(f.mock.calls[0][1].body)).toMatchObject({ plataforma: 'WEB' });

    await useAuthStore.getState().verify('123456');
    const s = useAuthStore.getState();
    expect(s.session?.token).toBe('jwt-token');
    expect(s.challenge).toBeNull();
    expect(loadSession()?.numCuenta).toBe('1234567890');
    expect(sessionStorage.getItem('hasani.session')).toContain('jwt-token');
  });

  it('login reintenta con forzarCierreSesion:true', async () => {
    const f = vi.fn().mockResolvedValue(json(200, { requiere2fa: true, challengeId: 'c', requiereEnrolamiento: false }));
    vi.stubGlobal('fetch', f);
    await useAuthStore.getState().login('a@b.com', 'pw', true);
    expect(JSON.parse(f.mock.calls[0][1].body).forzarCierreSesion).toBe(true);
  });

  it('401 SESION_INVALIDA en un endpoint protegido fuerza logout con mensaje', async () => {
    const f = vi
      .fn()
      .mockResolvedValueOnce(json(200, { requiere2fa: true, challengeId: 'c', requiereEnrolamiento: false }))
      .mockResolvedValueOnce(json(200, verifyOk))
      .mockResolvedValueOnce(json(401, { codigo: 'SESION_INVALIDA', mensaje: 'x' }));
    vi.stubGlobal('fetch', f);
    const { authService } = await import('../data/authService');
    await useAuthStore.getState().login('a@b.com', 'pw');
    await useAuthStore.getState().verify('123456');
    await expect(authService.sessionStatus()).rejects.toBeTruthy();
    expect(useAuthStore.getState().session).toBeNull();
    expect(useAuthStore.getState().logoutReason).toMatch(/otro dispositivo/);
    expect(loadSession()).toBeNull();
  });

  it('OTP_BLOQUEADO limpia el reto', async () => {
    const f = vi
      .fn()
      .mockResolvedValueOnce(json(200, { requiere2fa: true, challengeId: 'c', requiereEnrolamiento: false }))
      .mockResolvedValueOnce(json(423, { codigo: 'OTP_BLOQUEADO', mensaje: 'bloqueado' }));
    vi.stubGlobal('fetch', f);
    await useAuthStore.getState().login('a@b.com', 'pw');
    await expect(useAuthStore.getState().verify('000000')).rejects.toMatchObject({ kind: 'otp_blocked' });
    expect(useAuthStore.getState().challenge).toBeNull();
  });

  it('logout limpia sesión aunque el servidor falle', async () => {
    useAuthStore.setState({
      session: { token: 't', correo: 'a', clienteId: 1, numCuenta: '1', sessionId: 's', plataforma: 'WEB', expiresAt: Date.now() + 1000 },
    });
    vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new TypeError('x')));
    await useAuthStore.getState().logout();
    expect(useAuthStore.getState().session).toBeNull();
  });
});
