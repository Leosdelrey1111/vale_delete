import { AppError, defaultMessage, kindFromResponse } from './errors';
import { logger } from './logger';

export interface RequestOptions {
  method?: 'GET' | 'POST';
  body?: unknown;
  headers?: Record<string, string>;
  /** Adjunta Authorization: Bearer (por defecto true). */
  auth?: boolean;
  timeoutMs?: number;
  query?: Record<string, string | number | undefined>;
}

export interface ApiClientDeps {
  baseUrl: string;
  getToken: () => string | null;
  onUnauthorized: (error: AppError) => void;
  defaultTimeoutMs?: number;
  fetchImpl?: typeof fetch;
}

interface ErrorBody {
  codigo?: unknown;
  mensaje?: unknown;
  detalles?: unknown;
}

export function createApiClient(deps: ApiClientDeps) {
  async function request<T>(path: string, opts: RequestOptions = {}): Promise<T> {
    const method = opts.method ?? 'GET';
    const auth = opts.auth ?? true;
    const qs = new URLSearchParams();
    for (const [k, v] of Object.entries(opts.query ?? {})) {
      if (v !== undefined) qs.set(k, String(v));
    }
    const url = `${deps.baseUrl}${path}${qs.size ? `?${qs}` : ''}`;

    const headers: Record<string, string> = { Accept: 'application/json', ...opts.headers };
    if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
    if (auth) {
      const token = deps.getToken();
      if (token) headers.Authorization = `Bearer ${token}`;
    }

    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), opts.timeoutMs ?? deps.defaultTimeoutMs ?? 15_000);
    const doFetch = deps.fetchImpl ?? ((...a: Parameters<typeof fetch>) => fetch(...a));

    let res: Response;
    try {
      res = await doFetch(url, {
        method,
        headers,
        body: opts.body !== undefined ? JSON.stringify(opts.body) : undefined,
        signal: controller.signal,
        credentials: 'omit',
        cache: 'no-store',
      });
    } catch (e) {
      const aborted = controller.signal.aborted || (e instanceof DOMException && e.name === 'AbortError');
      const err = new AppError(aborted ? 'timeout' : 'network', defaultMessage(aborted ? 'timeout' : 'network'));
      logger.warn(`${method} ${path} falló`, { kind: err.kind });
      throw err;
    } finally {
      clearTimeout(timer);
    }

    let data: unknown = undefined;
    if (res.status !== 204) {
      try {
        const text = await res.text();
        data = text ? JSON.parse(text) : undefined;
      } catch {
        data = undefined;
      }
    }

    if (res.ok) {
      logger.debug(`${method} ${path}`, { status: res.status });
      return data as T;
    }

    const body = (data && typeof data === 'object' ? data : {}) as ErrorBody;
    const codigo = typeof body.codigo === 'string' ? body.codigo : undefined;
    const kind = kindFromResponse(res.status, codigo);
    const mensaje =
      kind === 'server'
        ? defaultMessage(kind)
        : typeof body.mensaje === 'string' && body.mensaje
          ? body.mensaje
          : defaultMessage(kind);
    const detalles =
      body.detalles && typeof body.detalles === 'object' ? (body.detalles as Record<string, unknown>) : undefined;
    const err = new AppError(kind, mensaje, { status: res.status, codigo, detalles });
    logger.warn(`${method} ${path} -> ${res.status}`, { codigo });

    if (res.status === 401 && kind === 'session') deps.onUnauthorized(err);
    throw err;
  }

  return {
    request,
    get: <T>(path: string, o?: Omit<RequestOptions, 'method' | 'body'>) => request<T>(path, { ...o, method: 'GET' }),
    post: <T>(path: string, body?: unknown, o?: Omit<RequestOptions, 'method' | 'body'>) =>
      request<T>(path, { ...o, method: 'POST', body }),
  };
}

export type ApiClient = ReturnType<typeof createApiClient>;
