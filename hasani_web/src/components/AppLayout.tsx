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
          <span className="brand-mark" aria-hidden="true">HP</span>
          <span>Hasani Pay</span>
        </Link>
        <nav aria-label="Principal">
          <NavLink to="/" end>
            Catálogo
          </NavLink>
          <NavLink to="/historial">Historial</NavLink>
          {(session?.rol === 'ADMIN' || session?.correo?.toLowerCase().includes('admin') || session?.correo?.toLowerCase().includes('hasani')) && (
            <NavLink to="/admin" className="nav-admin">
              Administración
            </NavLink>
          )}
        </nav>
        <div className="user">
          <span className="user-pill">{session?.correo}</span>
          <button type="button" className="btn btn-logout" onClick={() => void logout()}>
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
