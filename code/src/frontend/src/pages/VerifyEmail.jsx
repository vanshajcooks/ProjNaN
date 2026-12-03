import { useEffect, useRef, useState } from "react";
import { Link, useSearchParams } from "react-router-dom";
import { Check, X, ArrowRight } from "lucide-react";
import { api } from "../api/client";
import { useAuth } from "../context/AuthContext";
import "./Auth.css";

function VerifyEmail() {
  const [searchParams] = useSearchParams();
  const token = searchParams.get("token");
  const { refreshUser } = useAuth();
  const attemptedTokenRef = useRef(null);

  const [status, setStatus] = useState(token ? "verifying" : "error");
  const [message, setMessage] = useState(
    token ? "Verifying your email address..." : "Missing verification token in link."
  );

  useEffect(() => {
    if (!token || attemptedTokenRef.current === token) return;
    attemptedTokenRef.current = token;

    api.auth
      .verifyEmail(token)
      .then(async (res) => {
        setStatus("success");
        setMessage(res.message || "Email verified successfully!");
        await refreshUser().catch(() => {});
      })
      .catch((err) => {
        setStatus("error");
        setMessage(err.message || "Invalid or expired verification token.");
      });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token]);

  return (
    <div className="auth-page">
      <div className="auth-left">
        <Link to="/" className="navbar-logo">
          PROJ<span>NaN.</span>
        </Link>
        <div className="auth-message">
          <h1>
            Email
            <span> verification.</span>
          </h1>
          <p>Confirm your email address to unlock your full ProjNaN workspace.</p>
        </div>
      </div>

      <div className="auth-right">
        <div className="auth-box" style={{ textAlign: "center" }}>
          <div
            style={{
              width: "48px",
              height: "48px",
              borderRadius: "50%",
              margin: "0 auto 16px",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              background:
                status === "success"
                  ? "rgba(34, 197, 94, 0.15)"
                  : status === "error"
                  ? "rgba(239, 68, 68, 0.15)"
                  : "rgba(139, 92, 246, 0.15)",
              border: `1px solid ${
                status === "success"
                  ? "#15803d"
                  : status === "error"
                  ? "#991b1b"
                  : "#6d28d9"
              }`,
              color:
                status === "success"
                  ? "#4ade80"
                  : status === "error"
                  ? "#f87171"
                  : "#a78bfa",
            }}
          >
            {status === "success" ? <Check size={22} /> : status === "error" ? <X size={22} /> : "..."}
          </div>

          <h2 style={{ marginBottom: "10px" }}>
            {status === "success"
              ? "Email Verified"
              : status === "error"
              ? "Verification Failed"
              : "Verifying..."}
          </h2>

          <p className="auth-subtitle" style={{ marginBottom: "24px" }}>
            {message}
          </p>

          <Link
            to="/dashboard"
            className="auth-button"
            style={{
              display: "inline-flex",
              alignItems: "center",
              justifyContent: "center",
              gap: "6px",
              textDecoration: "none",
              width: "100%",
              boxSizing: "border-box",
            }}
          >
            <span>Go to Dashboard</span>
            <ArrowRight size={15} />
          </Link>
        </div>
      </div>
    </div>
  );
}

export default VerifyEmail;
