import { config } from './config';
import { createApiClient } from './createApiClient';
import type { AppError } from './errors';
import { getToken } from './tokenStorage';

type UnauthorizedHandler = (e: AppError) => void;
let handler: UnauthorizedHandler = () => {};

/** El store de auth registra aquí el logout global (evita dependencias circulares). */
export function setUnauthorizedHandler(h: UnauthorizedHandler): void {
  handler = h;
}

export const apiClient = createApiClient({
  baseUrl: config.apiBaseUrl,
  getToken,
  onUnauthorized: (e) => handler(e),
  defaultTimeoutMs: config.requestTimeoutMs,
});
