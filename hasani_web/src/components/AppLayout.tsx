import { Link, NavLink, Outlet } from 'react-router-dom';
import { useAuthStore } from '../features/auth/authStore';
import { useSessionWatch } from '../features/auth/useSessionWatch';

export function AppLayout() {
  useSessionWatch();
  const session = useAuthStore((s) => s.session);
  const logout = useAuthStore((s) => s.logout);

  return (
    <>
      <a className="skip" href="#main">
        Saltar al contenido
      </a>
      <header className="topbar">
        <Link to="/" className="brand">
          Hasani Pay
        </Link>
        <nav aria-label="Principal">
          <NavLink to="/" end>
            Catálogo
          </NavLink>
          <NavLink to="/historial">Historial</NavLink>
          {(session?.rol === 'ADMIN' || session?.correo?.toLowerCase().includes('admin') || session?.correo?.toLowerCase().includes('hasani')) && (
            <NavLink to="/admin" style={{ fontWeight: 700, color: '#f59e0b' }}>
              🛡️ Administración
            </NavLink>
          )}
        </nav>
        <div className="user">
          <span className="user-mail">{session?.correo}</span>
          <button type="button" className="btn btn-ghost" onClick={() => void logout()}>
            Salir
          </button>
        </div>
      </header>
      <main id="main" className="container">
        <Outlet />
      </main>
    </>
  );
}
