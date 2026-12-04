import { useState } from 'react';
import type { FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { z } from 'zod';
import { userMessage } from '../../core/errors';
import { PasswordInput } from '../../components/PasswordInput';
import { authService } from '../../data/authService';
import { firstError, loginSchema, codigoRecuperacionSchema } from '../../domain/validators';

const passwordSchema = z
  .string()
  .refine((v) => v.trim().length > 0, 'La contraseña no puede contener solo espacios')
  .regex(
    /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&._#-])[A-Za-z\d@$!%*?&._#-]{8,128}$/,
    'Mínimo 8 caracteres con mayúscula, minúscula, número y un símbolo (@$!%*?&._#-)',
  );

/** Recuperación de contraseña en dos pasos: 1) pedir código por correo, 2) código + nueva contraseña. */
export function ForgotPasswordPage() {
  const navigate = useNavigate();
  const [step, setStep] = useState<1 | 2>(1);
  const [correo, setCorreo] = useState('');
  const [codigo, setCodigo] = useState('');
  const [nueva, setNueva] = useState('');
  const [confirmar, setConfirmar] = useState('');
  const [info, setInfo] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [pending, setPending] = useState(false);

  async function onRequest(ev: FormEvent) {
    ev.preventDefault();
    if (pending) return;
    const msg = firstError(loginSchema.shape.correo.safeParse(correo));
    if (msg) return setError(msg);
    setPending(true);
    setError(null);
    try {
      const r = await authService.forgotPassword(correo.trim());
      setInfo(r.mensaje ?? 'Te hemos enviado tu código con letras y tu PIN en 2 correos separados.');
      setStep(2);
    } catch (e) {
      setError(userMessage(e));
    } finally {
      setPending(false);
    }
  }

  async function onReset(ev: FormEvent) {
    ev.preventDefault();
    if (pending) return;
    const msg = firstError(codigoRecuperacionSchema.safeParse(codigo.trim())) ?? firstError(passwordSchema.safeParse(nueva));
    if (msg) return setError(msg);
    if (nueva !== confirmar) {
      return setError('Las contraseñas ingresadas no coinciden');
    }
    setPending(true);
    setError(null);
    try {
      await authService.resetPassword(correo.trim(), codigo.trim().toUpperCase(), nueva);
      navigate('/login', { replace: true });
    } catch (e) {
      setError(userMessage(e));
    } finally {
      setPending(false);
    }
  }

  return (
    <div className="auth-wrap">
      {step === 1 ? (
        <form className="card auth-card" onSubmit={(e) => void onRequest(e)} noValidate>
          <h1>Recuperar contraseña</h1>
          <p className="muted">Te enviaremos tu código/PIN con letras en correos separados para restablecer tu cuenta.</p>
          <label htmlFor="correo">Correo electrónico</label>
          <input
            id="correo"
            type="email"
            autoComplete="username"
            value={correo}
            onChange={(e) => {
              const val = e.target.value.replace(/^\s+/, '');
              setCorreo(val);
              setError(val.length > 0 ? firstError(loginSchema.shape.correo.safeParse(val)) : null);
            }}
            onBlur={() => setError(firstError(loginSchema.shape.correo.safeParse(correo)))}
            maxLength={254}
            required
          />
          <div aria-live="polite" className="form-error">
            {error}
          </div>
          <button type="submit" className="btn btn-primary" disabled={pending}>
            {pending ? 'Enviando…' : 'Enviar código a mi correo'}
          </button>
          <Link to="/login" className="btn-link">
            Volver al inicio de sesión
          </Link>
        </form>
      ) : (
        <form className="card auth-card" onSubmit={(e) => void onReset(e)} noValidate>
          <h1>Nueva contraseña</h1>
          {info && <p className="muted">{info}</p>}
          <label htmlFor="codigo">Código / PIN con letras recibido en tu correo</label>
          <input
            id="codigo"
            value={codigo}
            onChange={(e) => {
              const val = e.target.value.replace(/[^A-Za-z0-9]/g, '').toUpperCase();
              setCodigo(val);
              setError(val.length > 0 ? firstError(codigoRecuperacionSchema.safeParse(val)) : null);
            }}
            onBlur={() => setError(firstError(codigoRecuperacionSchema.safeParse(codigo.trim())))}
            autoComplete="one-time-code"
            maxLength={10}
            placeholder="Ej. H7K2P9"
            autoFocus
          />
          <label htmlFor="nueva">Nueva contraseña</label>
          <PasswordInput
            id="nueva"
            autoComplete="new-password"
            value={nueva}
            onChange={(e) => {
              const val = e.target.value;
              setNueva(val);
              setError(val.length > 0 ? firstError(passwordSchema.safeParse(val)) : null);
            }}
            onBlur={() => setError(firstError(passwordSchema.safeParse(nueva)))}
            maxLength={128}
          />
          <label htmlFor="confirmar">Confirmar nueva contraseña</label>
          <PasswordInput
            id="confirmar"
            autoComplete="new-password"
            value={confirmar}
            onChange={(e) => {
              const val = e.target.value;
              setConfirmar(val);
              setError(val.length > 0 && val !== nueva ? 'Las contraseñas ingresadas no coinciden' : null);
            }}
            onBlur={() => setError(confirmar !== nueva ? 'Las contraseñas ingresadas no coinciden' : null)}
            maxLength={128}
          />
          <div aria-live="polite" className="form-error">
            {error}
          </div>
          <button type="submit" className="btn btn-primary" disabled={pending}>
            {pending ? 'Guardando…' : 'Cambiar contraseña'}
          </button>
          <Link to="/login" className="btn-link">
            Cancelar
          </Link>
        </form>
      )}
    </div>
  );
}
