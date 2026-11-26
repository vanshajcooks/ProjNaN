import { Link } from "react-router-dom";

function Navbar() {
  return (
    <nav className="navbar">
      <Link to="/" className="navbar-logo">
        PROJ<span>NaN.</span>
      </Link>

      <div className="nav-links">
        <a href="#how-it-sorts">§ 01: HOW IT BUILDS</a>
        <a href="#pipeline">§ 02: PIPELINE</a>
        <a href="#accountability">§ 03: ZERO FREE-RIDERS</a>
        <a href="#architecture">§ 04: ARCHITECTURE</a>
      </div>

      <div className="nav-actions">
        <Link to="/login" className="nav-login-pill">
          Sign in
        </Link>

        <Link to="/register" className="nav-signup-pill">
          Start Building →
        </Link>
      </div>
    </nav>
  );
}

export default Navbar;