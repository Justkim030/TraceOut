import { useState } from "react";
import {
  Bell,
  Building2,
  Heart,
  House,
  LogIn,
  LogOut,
  Map,
  Menu,
  MessageCircle,
  UserRound,
  X,
} from "lucide-react";
import { Link, NavLink, Outlet, useNavigate } from "react-router-dom";
import { useAuth } from "../auth";

export function AppShell() {
  const { user, signOut } = useAuth();
  const [menuOpen, setMenuOpen] = useState(false);
  const navigate = useNavigate();

  function logout() {
    signOut();
    setMenuOpen(false);
    navigate("/");
  }

  const closeMenu = () => setMenuOpen(false);

  return (
    <div className="site">
      <header className="topbar">
        <div className="topbar-inner">
          <Link className="brand" to="/" onClick={closeMenu} aria-label="StayNest home">
            <span className="brand-mark"><House size={20} fill="currentColor" /></span>
            <span>staynest<span className="brand-period">.</span></span>
          </Link>
          <button
            className="mobile-menu-toggle"
            type="button"
            aria-label={menuOpen ? "Close navigation" : "Open navigation"}
            onClick={() => setMenuOpen((open) => !open)}
          >
            {menuOpen ? <X size={21} /> : <Menu size={21} />}
          </button>
          <nav className={`main-nav ${menuOpen ? "is-open" : ""}`}>
            <NavLink to="/" end onClick={closeMenu}>Discover</NavLink>
            <NavLink to="/map" onClick={closeMenu}><Map size={16} /> Map</NavLink>
            {user && <NavLink to="/favorites" onClick={closeMenu}><Heart size={16} /> Saved</NavLink>}
            {user && <NavLink to="/bookings" onClick={closeMenu}>Bookings</NavLink>}
            {user && <NavLink to="/messages" onClick={closeMenu}><MessageCircle size={16} /> Messages</NavLink>}
            {user && <NavLink to="/notifications" onClick={closeMenu}><Bell size={16} /> Updates</NavLink>}
            {user && ["admin", "landlord"].includes(user.role) &&
              <NavLink to="/listings" onClick={closeMenu}><Building2 size={16} /> My listings</NavLink>}
            {user?.role === "admin" && <NavLink to="/admin" onClick={closeMenu}>Admin</NavLink>}
          </nav>
          <div className="account-nav">
            {user ? (
              <>
                <Link className="account-link" to="/profile" title="Profile">
                  <UserRound size={17} /><span>{user.first_name || user.email.split("@")[0]}</span>
                </Link>
                <button className="icon-button" onClick={logout} aria-label="Sign out" title="Sign out">
                  <LogOut size={17} />
                </button>
              </>
            ) : (
              <Link className="button button-dark button-small" to="/login">
                <LogIn size={16} /> Sign in
              </Link>
            )}
          </div>
        </div>
      </header>
      <main className="page-container"><Outlet /></main>
      <footer className="footer">
        <Link className="brand brand-footer" to="/"><span className="brand-mark"><House size={16} /></span>staynest.</Link>
        <span>Find a place to call home, across Kenya.</span>
        <span>© {new Date().getFullYear()} StayNest</span>
      </footer>
    </div>
  );
}
