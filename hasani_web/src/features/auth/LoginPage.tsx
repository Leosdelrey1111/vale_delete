import { useState } from 'react';
import type { FormEvent } from 'react';
import { Link, Navigate, useNavigate } from 'react-router-dom';
import { Dialog } from '../../components/Dialog';
import { PasswordInput } from '../../components/PasswordInput';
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
  const [correoErr, setCorreoErr] = useState<string | null>(null);
  const [passErr, setPassErr] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [pending, setPending] = useState(false);
  const [conflict, setConflict] = useState<string | null>(null);

  if (session) return <Navigate to="/" replace />;

  function validateCorreo(v: string): string | null {
    return firstError(loginSchema.shape.correo.safeParse(v));
  }

  function validatePassword(v: string): string | null {
    return firstError(loginSchema.shape.password.safeParse(v));
  }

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
      <div className="login-shell">
        <aside className="login-brand-panel" aria-label="Información Hasani Pay">
          <div>
            <div className="login-logo-row">
              <div className="login-logo-mark" aria-hidden="true">HP</div>
              <div>
                <div className="login-brand-name">HASANI PAY</div>
                <div className="login-brand-sub">Banca Digital &amp; Servicios</div>
              </div>
            </div>
          </div>

          <div>
            <h2 className="login-hero-title">Tu banca digital y pagos de servicios en un solo lugar.</h2>
            <p className="login-hero-copy">
              Administra tu cuenta, realiza recargas y paga servicios con validación en tiempo real y comprobantes oficiales.
            </p>
            <ul className="login-feature-list">
              <li><span className="login-feature-dot" aria-hidden="true" />Verificación en dos pasos (2FA) y PIN de seguridad</li>
              <li><span className="login-feature-dot" aria-hidden="true" />Catálogo GestoPago con respuesta inmediata</li>
              <li><span className="login-feature-dot" aria-hidden="true" />Comprobantes descargables y envío por correo</li>
            </ul>
          </div>

          <div className="login-trust-foot">
            Sesión protegida · Cifrado de extremo a extremo
          </div>
        </aside>

        <form className="login-form-panel" onSubmit={onSubmit} noValidate>
          <span className="login-form-eyebrow">Acceso Institucional</span>
          <h1 style={{ margin: '0.15rem 0 0.25rem' }}>Iniciar sesión</h1>
          <p className="muted" style={{ margin: '0 0 0.75rem', fontSize: '0.92rem' }}>
            Ingresa tus credenciales para acceder a tu cuenta Hasani Pay.
          </p>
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
            placeholder="nombre@correo.com"
            value={correo}
            onChange={(e) => {
              const v = e.target.value;
              setCorreo(v);
              setCorreoErr(v.length > 0 ? validateCorreo(v) : null);
              setError(null);
            }}
            onBlur={() => setCorreoErr(validateCorreo(correo))}
            maxLength={120}
            required
          />
          {correoErr && <div className="form-error">{correoErr}</div>}
          <label htmlFor="password">Contraseña</label>
          <PasswordInput
            id="password"
            autoComplete="current-password"
            placeholder="Ingresa tu contraseña"
            value={password}
            onChange={(e) => {
              const v = e.target.value;
              setPassword(v);
              setPassErr(v.length > 0 ? validatePassword(v) : null);
              setError(null);
            }}
            onBlur={() => setPassErr(validatePassword(password))}
            maxLength={72}
            required
          />
          {passErr && <div className="form-error">{passErr}</div>}
          <div aria-live="polite" className="form-error">
            {error}
          </div>
          <button type="submit" className="btn btn-primary" disabled={pending} style={{ width: '100%', padding: '0.78rem 1.1rem' }}>
            {pending ? 'Ingresando…' : 'Iniciar sesión'}
          </button>

          <div className="login-links">
            <Link to="/recuperar" className="btn-link">
              ¿Olvidaste tu contraseña?
            </Link>
            <Link to="/registro" className="btn-link" style={{ fontWeight: 700 }}>
              Crear cuenta nueva
            </Link>
          </div>
        </form>
      </div>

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
