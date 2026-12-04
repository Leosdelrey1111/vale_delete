/// <reference types="vitest/config" />
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// Cabeceras de seguridad para dev/preview (en producción las aplica nginx.conf).
const securityHeaders = {
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'DENY',
  'Referrer-Policy': 'no-referrer',
};

export default defineConfig({
  plugins: [react()],
  server: {
    headers: securityHeaders,
    proxy: {
      '/auth': 'http://localhost:8088',
      '/clientes': 'http://localhost:8088',
      '/productos': 'http://localhost:8088',
      '/gestopago': 'http://localhost:8088',
      '/pagos': 'http://localhost:8088',
      '/actuator': 'http://localhost:8088',
    },
  },
  preview: { headers: securityHeaders },
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: ['./src/test/setup.ts'],
    css: false,
  },
});
