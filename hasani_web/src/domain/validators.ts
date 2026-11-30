import { z } from 'zod';

export const loginSchema = z.object({
  correo: z.string().trim().min(1, 'El correo no puede estar vacío ni contener solo espacios').max(254, 'Correo demasiado largo').email('Correo con formato inválido'),
  password: z
    .string()
    .refine((v) => v.trim().length > 0, 'La contraseña no puede contener únicamente espacios en blanco')
    .refine((v) => v.length >= 8, 'La contraseña debe contener al menos 8 caracteres')
    .max(128, 'Contraseña demasiado larga'),
});

const TOTP = /^\d{6}$/;
const BACKUP = /^[A-Za-z0-9]{4}-[A-Za-z0-9]{4}$/;

export function normalizeOtp(raw: string): string {
  return raw.trim().replace(/\s+/g, '').toUpperCase();
}

export const otpSchema = z
  .string()
  .transform(normalizeOtp)
  .pipe(z.string().refine((v) => TOTP.test(v) || BACKUP.test(v), 'Ingresa 6 dígitos o un código de respaldo XXXX-XXXX'));

export const totpOnlySchema = z
  .string()
  .transform(normalizeOtp)
  .pipe(z.string().regex(TOTP, 'Ingresa los 6 dígitos'));

export const codigoRecuperacionSchema = z
  .string()
  .trim()
  .min(1, 'El código o PIN no puede estar vacío ni contener solo espacios')
  .regex(/^[A-Za-z0-9]{4,10}$/, 'El código o PIN debe contener entre 4 y 10 caracteres alfanuméricos');

export const referenciaSchema = z
  .string()
  .trim()
  .min(1, 'La referencia no puede estar vacía ni contener solo espacios')
  .regex(/^[0-9A-Za-z-]{6,30}$/, 'Entre 6 y 30 caracteres alfanuméricos o guion');

export const pinSchema = z
  .string()
  .trim()
  .min(1, 'El PIN no puede estar vacío ni contener solo espacios')
  .regex(/^\d{4}$/, 'El PIN debe contener exactamente 4 dígitos numéricos')
  .max(32, 'PIN demasiado largo');

export function montoSchema(min?: number, max?: number) {
  return z
    .string()
    .trim()
    .regex(/^\d{1,10}(\.\d{1,2})?$/, 'Monto inválido (máx. 2 decimales)')
    .transform(Number)
    .pipe(
      z
        .number()
        .min(0.01, 'El monto debe ser mayor a cero')
        .refine((n) => min === undefined || min <= 0 || n >= min, `El monto mínimo es ${min}`)
        .refine((n) => max === undefined || max <= 0 || n <= max, `El monto máximo es ${max}`),
    );
}

/** Devuelve el primer mensaje de error o null. */
export function firstError(result: { success: boolean; error?: z.ZodError }): string | null {
  if (result.success) return null;
  return result.error?.issues[0]?.message ?? 'Dato inválido';
}

export function isSafeImageUrl(url: string | undefined): url is string {
  if (!url) return false;
  if (url.startsWith('/') || url.startsWith('data:image/')) return true;
  try {
    const u = new URL(url);
    return u.protocol === 'https:' || u.protocol === 'http:';
  } catch {
    return false;
  }
}
