import { describe, expect, it } from 'vitest';
import {
  firstError,
  isSafeImageUrl,
  loginSchema,
  montoSchema,
  otpSchema,
  pinSchema,
  referenciaSchema,
  totpOnlySchema,
} from '../domain/validators';

describe('validators', () => {
  it('login', () => {
    expect(loginSchema.safeParse({ correo: 'a@b.com', password: 'Password1!' }).success).toBe(true);
    expect(firstError(loginSchema.safeParse({ correo: 'nope', password: 'Password1!' }))).toBe('Correo con formato inválido');
    expect(loginSchema.safeParse({ correo: 'a@b.com', password: '' }).success).toBe(false);
    expect(loginSchema.safeParse({ correo: 'a@b.com', password: 'short' }).success).toBe(false);
  });

  it('otp TOTP y respaldo', () => {
    expect(totpOnlySchema.safeParse('123456').success).toBe(true);
    expect(totpOnlySchema.safeParse('12345').success).toBe(false);
    expect(totpOnlySchema.safeParse('abcdef').success).toBe(false);
    expect(otpSchema.safeParse('ab12-cd34').success).toBe(true);
    expect(otpSchema.parse(' ab12-cd34 ')).toBe('AB12-CD34');
    expect(otpSchema.safeParse('ab12cd34').success).toBe(false);
  });

  it('referencia', () => {
    expect(referenciaSchema.safeParse('5512345678').success).toBe(true);
    expect(referenciaSchema.safeParse('abc').success).toBe(false);
    expect(referenciaSchema.safeParse('<script>alert(1)</script>').success).toBe(false);
  });

  it('monto con rango', () => {
    const s = montoSchema(10, 100);
    expect(s.parse('50.5')).toBe(50.5);
    expect(s.safeParse('5').success).toBe(false);
    expect(s.safeParse('101').success).toBe(false);
    expect(s.safeParse('1.234').success).toBe(false);
    expect(s.safeParse('-3').success).toBe(false);
    expect(s.safeParse('abc').success).toBe(false);
  });

  it('pin e imágenes', () => {
    expect(pinSchema.safeParse('').success).toBe(false);
    expect(pinSchema.safeParse('1234').success).toBe(true);
    expect(isSafeImageUrl('https://x.com/a.png')).toBe(true);
    expect(isSafeImageUrl('javascript:alert(1)')).toBe(false);
    expect(isSafeImageUrl(undefined)).toBe(false);
  });
});
