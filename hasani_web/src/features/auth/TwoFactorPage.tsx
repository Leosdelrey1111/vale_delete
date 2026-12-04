import { useState } from 'react';
import type { FormEvent } from 'react';
import { Link, Navigate, useNavigate } from 'react-router-dom';
import { isAppError, userMessage } from '../../core/errors';
import { firstError, otpSchema } from '../../domain/validators';
import { CHALLENGE_TTL_MS, useAuthStore } from './authStore';

/** Segundo factor: código de 6 dígitos enviado por correo (validado siempre en el servidor). */
export function TwoFactorPage() {
  const navigate = useNavigate();
  const session = useAuthStore((s) => s.session);
  const challenge = useAuthStore((s) => s.challenge);
  const verify = useAuthStore((s) => s.verify);
  const clearChallenge = useAuthStore((s) => s.clearChallenge);

  const [code, setCode] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [pending, setPending] = useState(false);

  if (session) return <Navigate to="/" replace />;
  if (!challenge) return <Navigate to="/login" replace />;

  async function onSubmit(ev: FormEvent) {
    ev.preventDefault();
    if (pending || !challenge) return;
    if (Date.now() - challenge.receivedAt > CHALLENGE_TTL_MS) {
      clearChallenge();
      return;
    }
    const msg = firstError(otpSchema.safeParse(code));
    if (msg) return setError(msg);
    setPending(true);
    setError(null);
    try {
      await verify(code);
      navigate('/', { replace: true });
    } catch (e) {
      setCode('');
      setError(userMessage(e));
      if (isAppError(e) && e.kind === 'otp_blocked') navigate('/login', { replace: true });
    } finally {
      setPending(false);
    }
  }

  return (
    <div className="auth-wrap">
      <form className="card auth-card" onSubmit={(e) => void onSubmit(e)} noValidate>
        <h1>Verificación en dos pasos</h1>
        <p className="muted">{challenge.mensaje ?? 'Enviamos un código de 6 dígitos a tu correo electrónico.'}</p>
        <label htmlFor="otp">Código de 6 dígitos</label>
        <input
          id="otp"
          value={code}
          onChange={(e) => {
            const v = e.target.value.toUpperCase().replace(/[^A-Z0-9-]/g, '');
            setCode(v);
            setError(v.length > 0 ? firstError(otpSchema.safeParse(v)) : null);
          }}
          onBlur={() => setError(firstError(otpSchema.safeParse(code)))}
          inputMode="text"
          autoComplete="one-time-code"
          maxLength={9}
          autoFocus
        />
        <div aria-live="polite" className="form-error">
          {error}
        </div>
        <button type="submit" className="btn btn-primary" disabled={pending}>
          {pending ? 'Verificando…' : 'Verificar'}
        </button>
        <Link to="/login" className="btn-link" onClick={clearChallenge}>
          Volver al inicio de sesión
        </Link>
      </form>
    </div>
  );
}
