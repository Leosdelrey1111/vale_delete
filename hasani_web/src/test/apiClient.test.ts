import { afterEach, describe, expect, it, vi } from 'vitest';
import { createApiClient } from '../core/createApiClient';
import { AppError } from '../core/errors';
import { redact } from '../core/logger';

function make(fetchImpl: typeof fetch, token: string | null = 'tok') {
  const onUnauthorized = vi.fn();
  const client = createApiClient({
    baseUrl: 'http://api',
    getToken: () => token,
    onUnauthorized,
    fetchImpl,
    defaultTimeoutMs: 50,
  });
  return { client, onUnauthorized };
}

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

afterEach(() => vi.useRealTimers());

describe('apiClient', () => {
  it('adjunta Authorization y parsea JSON', async () => {
    const f = vi.fn().mockResolvedValue(json(200, { ok: 1 }));
    const { client } = make(f as unknown as typeof fetch);
    await expect(client.get('/x', { query: { a: 1 } })).resolves.toEqual({ ok: 1 });
    const [url, init] = f.mock.calls[0];
    expect(url).toBe('http://api/x?a=1');
    expect(init.headers.Authorization).toBe('Bearer tok');
  });

  it('no envía Authorization con auth:false', async () => {
    const f = vi.fn().mockResolvedValue(json(200, {}));
    const { client } = make(f as unknown as typeof fetch);
    await client.post('/auth/login', { a: 1 }, { auth: false });
    expect(f.mock.calls[0][1].headers.Authorization).toBeUndefined();
  });

  it('mapea errores del contrato a AppError tipado', async () => {
    const f = vi
      .fn()
      .mockResolvedValue(json(409, { codigo: 'SESION_ACTIVA', mensaje: 'activa', detalles: { plataformaActiva: 'MOBILE' } }));
    const { client, onUnauthorized } = make(f as unknown as typeof fetch);
    const err = (await client.post('/auth/login', {}, { auth: false }).catch((e: unknown) => e)) as AppError;
    expect(err).toBeInstanceOf(AppError);
    expect(err.kind).toBe('session_active');
    expect(err.detalles?.plataformaActiva).toBe('MOBILE');
    expect(onUnauthorized).not.toHaveBeenCalled();
  });

  it.each(['SESION_INVALIDA', 'TOKEN_EXPIRADO'])('401 %s dispara logout global', async (codigo) => {
    const f = vi.fn().mockResolvedValue(json(401, { codigo, mensaje: 'x' }));
    const { client, onUnauthorized } = make(f as unknown as typeof fetch);
    await expect(client.get('/productos')).rejects.toMatchObject({ kind: 'session' });
    expect(onUnauthorized).toHaveBeenCalledTimes(1);
  });

  it('401 CREDENCIALES_INVALIDAS no dispara logout', async () => {
    const f = vi.fn().mockResolvedValue(json(401, { codigo: 'CREDENCIALES_INVALIDAS', mensaje: 'x' }));
    const { client, onUnauthorized } = make(f as unknown as typeof fetch);
    await expect(client.post('/auth/login', {}, { auth: false })).rejects.toMatchObject({ kind: 'credentials' });
    expect(onUnauthorized).not.toHaveBeenCalled();
  });

  it('error de red => kind network', async () => {
    const f = vi.fn().mockRejectedValue(new TypeError('failed'));
    const { client } = make(f as unknown as typeof fetch);
    await expect(client.get('/x')).rejects.toMatchObject({ kind: 'network' });
  });

  it('timeout aborta con AbortController => kind timeout', async () => {
    const f = vi.fn(
      (_u: string, init: RequestInit) =>
        new Promise((_res, rej) => {
          init.signal?.addEventListener('abort', () => rej(new DOMException('aborted', 'AbortError')));
        }),
    );
    const { client } = make(f as unknown as typeof fetch);
    await expect(client.get('/x', { timeoutMs: 10 })).rejects.toMatchObject({ kind: 'timeout' });
  });

  it('204 devuelve undefined', async () => {
    const f = vi.fn().mockResolvedValue(new Response(null, { status: 204 }));
    const { client } = make(f as unknown as typeof fetch);
    await expect(client.post('/auth/logout')).resolves.toBeUndefined();
  });
});

describe('logger.redact', () => {
  it('oculta secretos', () => {
    expect(redact({ password: 'a', token: 'b', nested: { pin: '1', codigoOtp: '2', ok: 3 } })).toEqual({
      password: '[REDACTED]',
      token: '[REDACTED]',
      nested: { pin: '[REDACTED]', codigoOtp: '[REDACTED]', ok: 3 },
    });
  });
});
