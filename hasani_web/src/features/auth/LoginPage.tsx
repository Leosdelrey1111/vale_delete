import { useState } from 'react';
import type { FormEvent } from 'react';
import { Link, Navigate, useNavigate } from 'react-router-dom';
import { Dialog } from '../../components/Dialog';
import { isAppError, userMessage } from '../../core/errors';
import { firstError, loginSchema } from '../../domain/validators';
import { useAuthStore } from './authStore';

export function LoginPage() {
  const navigate = useNavigate();
  const session = useAuthStore((s) => s.session);
  const login = useAuthStore((s) => s.login);
  const logoutReason = useAuthStore((s) => s.logoutReason);

  const [correo, setCorreo] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [pending, setPending] = useState(false);
  const [conflict, setConflict] = useState<string | null>(null);

  if (session) return <Navigate to="/" replace />;

  async function run(force: boolean) {
    setPending(true);
    setError(null);
    try {
      await login(correo, password, force);
      setPassword('');
      navigate('/2fa', { replace: true });
    } catch (e) {
      if (isAppError(e) && e.kind === 'session_active') {
        const p = e.detalles?.plataformaActiva;
        setConflict(typeof p === 'string' ? p : 'otra plataforma');
      } else {
        setError(userMessage(e));
      }
    } finally {
      setPending(false);
    }
  }

  function onSubmit(ev: FormEvent) {
    ev.preventDefault();
    if (pending) return;
    const msg = firstError(loginSchema.safeParse({ correo, password }));
    if (msg) return setError(msg);
    void run(false);
  }

  return (
    <div className="auth-wrap">
      <form className="card auth-card" onSubmit={onSubmit} noValidate>
        <h1>Hasani Pay</h1>
        <p className="muted">Inicia sesión para continuar</p>
        {logoutReason && (
          <p className="alert alert-warn" role="alert">
            {logoutReason}
          </p>
        )}
        <label htmlFor="correo">Correo electrónico</label>
        <input
          id="correo"
          type="email"
          autoComplete="username"
          value={correo}
          onChange={(e) => setCorreo(e.target.value)}
          maxLength={254}
          required
        />
        <label htmlFor="password">Contraseña</label>
        <input
          id="password"
          type="password"
          autoComplete="current-password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          maxLength={128}
          required
        />
        <div aria-live="polite" className="form-error">
          {error}
        </div>
        <button type="submit" className="btn btn-primary" disabled={pending}>
          {pending ? 'Ingresando…' : 'Iniciar sesión'}
        </button>

        <Link to="/recuperar" className="btn-link">
          ¿Olvidaste tu contraseña?
        </Link>
        <Link to="/registro" className="btn-link">
          Crear cuenta
        </Link>
      </form>

      {conflict && (
        <Dialog
          title="Sesión activa detectada"
          onClose={() => setConflict(null)}
          actions={
            <>
              <button type="button" className="btn" onClick={() => setConflict(null)}>
                Cancelar
              </button>
              <button
                type="button"
                className="btn btn-primary"
                disabled={pending}
                onClick={() => {
                  setConflict(null);
                  void run(true);
                }}
              >
                Cerrar la otra sesión y continuar
              </button>
            </>
          }
        >
          <p>
            Ya tienes una sesión activa en <strong>{conflict}</strong>. Si continúas, esa sesión se cerrará.
          </p>
        </Dialog>
      )}
    </div>
  );
}
