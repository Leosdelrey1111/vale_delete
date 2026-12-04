import { z } from 'zod';

export const loginSchema = z.object({
  correo: z.string().trim().min(1, 'El correo no puede estar vacío ni contener solo espacios').max(120, 'Correo demasiado largo').email('Correo con formato inválido'),
  password: z
    .string()
    .refine((v) => v.trim().length > 0, 'La contraseña no puede contener únicamente espacios en blanco')
    .refine((v) => v.length >= 8, 'La contraseña debe contener al menos 8 caracteres')
    .max(72, 'Contraseña demasiado larga'),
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

export interface ReferenciaRule {
  tipo: string;
  label: string;
  placeholder: string;
  min: number;
  max: number;
  digitsOnly: boolean;
}

export function getReferenciaRule(product?: { categoria?: string; descripcion?: string }): ReferenciaRule {
  const cat = (product?.categoria ?? '').toUpperCase();
  const desc = (product?.descripcion ?? '').toLowerCase();

  if (
    cat === 'TELEFONIA' ||
    cat === 'TELCO' ||
    desc.includes('telcel') ||
    desc.includes('at&t') ||
    desc.includes('att') ||
    desc.includes('movistar') ||
    desc.includes('bait') ||
    desc.includes('unefon') ||
    desc.includes('virgin') ||
    desc.includes('recarga tiempo aire') ||
    desc.includes('recarga')
  ) {
    return {
      tipo: 'Telefonía móvil',
      label: 'Teléfono o referencia (10 dígitos)',
      placeholder: 'Ej. 5512345678',
      min: 10,
      max: 10,
      digitsOnly: true,
    };
  }
  if (desc.includes('telmex')) {
    return {
      tipo: 'Telefonía / Internet Telmex',
      label: 'Número Telmex (10 dígitos)',
      placeholder: 'Ej. 5512345678',
      min: 10,
      max: 10,
      digitsOnly: true,
    };
  }
  if (desc.includes('cfe')) {
    return {
      tipo: 'Energía eléctrica CFE',
      label: 'Número de servicio CFE / RPU (12 a 30 dígitos)',
      placeholder: 'Ej. 123456789012',
      min: 12,
      max: 30,
      digitsOnly: true,
    };
  }
  if (desc.includes('izzi') || desc.includes('totalplay')) {
    return {
      tipo: 'Internet / TV de paga',
      label: 'Número de contrato o cuenta (8 a 16 dígitos)',
      placeholder: 'Ej. 1234567890',
      min: 8,
      max: 16,
      digitsOnly: true,
    };
  }
  if (cat === 'ENTRETENIMIENTO' || cat === 'METODO_PAGO') {
    return {
      tipo: cat === 'METODO_PAGO' ? 'Método de pago' : 'Entretenimiento',
      label: 'Referencia o identificador (6 a 20 caracteres)',
      placeholder: 'Ej. 5512345678',
      min: 6,
      max: 20,
      digitsOnly: false,
    };
  }
  return {
    tipo: 'Servicio',
    label: 'Referencia del servicio (6 a 30 caracteres)',
    placeholder: 'Ej. 5512345678',
    min: 6,
    max: 30,
    digitsOnly: false,
  };
}

export const referenciaSchema = z
  .string()
  .trim()
  .min(1, 'La referencia no puede estar vacía ni contener solo espacios')
  .regex(/^[0-9A-Za-z-]{6,30}$/, 'Entre 6 y 30 caracteres alfanuméricos o guion');

export function referenciaSchemaFor(product?: { categoria?: string; descripcion?: string }) {
  const rule = getReferenciaRule(product);
  const pattern = rule.digitsOnly
    ? new RegExp(`^\\d{${rule.min},${rule.max}}$`)
    : new RegExp(`^[0-9A-Za-z-]{${rule.min},${rule.max}}$`);
  const msg =
    rule.min === rule.max
      ? `${rule.tipo}: ingresa exactamente ${rule.min} ${rule.digitsOnly ? 'dígitos numéricos' : 'caracteres'}`
      : `${rule.tipo}: ingresa entre ${rule.min} y ${rule.max} ${rule.digitsOnly ? 'dígitos numéricos' : 'caracteres alfanuméricos o guion'}`;
  return z
    .string()
    .trim()
    .min(1, 'La referencia no puede estar vacía ni contener solo espacios')
    .regex(pattern, msg);
}

export const pinSchema = z
  .string()
  .trim()
  .min(1, 'El PIN no puede estar vacío ni contener solo espacios')
  .regex(/^\d{4}$/, 'Ingresa tu PIN de seguridad de 4 dígitos numéricos');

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
