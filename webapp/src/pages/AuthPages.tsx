import { useState, type FormEvent } from "react";
import { ArrowRight, Eye, EyeOff, KeyRound, LockKeyhole, Mail, UserRound } from "lucide-react";
import { Link, useLocation, useNavigate, useSearchParams } from "react-router-dom";
import { useAuth } from "../auth";
import { authApi } from "../api";
import { ErrorMessage, SuccessMessage } from "../components/Feedback";

export function AuthPage({ mode }: { mode: "login" | "register" }) {
  const isRegister = mode === "register";
  const { signIn, signUp } = useAuth();
  const location = useLocation();
  const navigate = useNavigate();
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [form, setForm] = useState({ email: "", password: "", first_name: "", last_name: "" });

  async function submit(event: FormEvent) {
    event.preventDefault();
    setError("");
    setBusy(true);
    try {
      if (isRegister) await signUp(form);
      else await signIn(form.email, form.password);
      const from = (location.state as { from?: { pathname?: string } } | null)?.from?.pathname;
      navigate(from || "/", { replace: true });
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : "Unable to continue. Try again.");
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="auth-page">
      <div className="auth-panel">
        <div className="eyebrow">{isRegister ? "A better way home" : "Welcome back"}</div>
        <h1>{isRegister ? "Make yourself at home." : "Good to see you again."}</h1>
        <p className="auth-intro">{isRegister ? "Create an account to save places, request viewings, and keep your search moving." : "Sign in to pick up where you left off."}</p>
        <ErrorMessage>{error}</ErrorMessage>
        <form className="form-stack" onSubmit={submit}>
          {isRegister && (
            <div className="form-grid-two">
              <label>First name<input required autoComplete="given-name" value={form.first_name} onChange={(e) => setForm({ ...form, first_name: e.target.value })} /></label>
              <label>Last name<input required autoComplete="family-name" value={form.last_name} onChange={(e) => setForm({ ...form, last_name: e.target.value })} /></label>
            </div>
          )}
          <label>Email address<span className="input-icon"><Mail size={17} /><input type="email" required autoComplete="email" value={form.email} onChange={(e) => setForm({ ...form, email: e.target.value })} /></span></label>
          <label>Password<span className="input-icon"><LockKeyhole size={17} /><input type={showPassword ? "text" : "password"} required minLength={8} autoComplete={isRegister ? "new-password" : "current-password"} value={form.password} onChange={(e) => setForm({ ...form, password: e.target.value })} /><button className="inline-icon" type="button" onClick={() => setShowPassword((value) => !value)} aria-label={showPassword ? "Hide password" : "Show password"}>{showPassword ? <EyeOff size={17} /> : <Eye size={17} />}</button></span></label>
          {!isRegister && <div className="form-trailing"><Link to="/forgot-password">Forgot password?</Link></div>}
          <button className="button button-dark button-wide" type="submit" disabled={busy}>
            {busy ? "Please wait…" : isRegister ? "Create account" : "Sign in"} <ArrowRight size={17} />
          </button>
        </form>
        <p className="auth-switch">{isRegister ? "Already have an account?" : "New to StayNest?"} <Link to={isRegister ? "/login" : "/register"}>{isRegister ? "Sign in" : "Create an account"}</Link></p>
      </div>
      <div className="auth-art">
        <div className="auth-art-copy">
          <span className="eyebrow eyebrow-light">ROOM TO GROW</span>
          <h2>Find the place that feels like yours.</h2>
          <p>Thoughtful rentals. Transparent details. A simpler move.</p>
        </div>
        <div className="auth-art-shape shape-one" /><div className="auth-art-shape shape-two" />
      </div>
    </div>
  );
}

export function ForgotPasswordPage() {
  const [email, setEmail] = useState("");
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit(event: FormEvent) {
    event.preventDefault();
    setError("");
    setSuccess("");
    setBusy(true);
    try {
      const result = await authApi.requestPasswordReset(email);
      setSuccess(result.detail);
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : "Could not request a reset link.");
    } finally {
      setBusy(false);
    }
  }

  return (
    <section className="centered-form">
      <div className="form-icon"><KeyRound size={23} /></div>
      <div className="eyebrow">Account recovery</div>
      <h1>Reset your password</h1>
      <p>Enter your email and we’ll send a reset link if there’s an account for it.</p>
      <ErrorMessage>{error}</ErrorMessage><SuccessMessage>{success}</SuccessMessage>
      <form className="form-stack" onSubmit={submit}>
        <label>Email address<input type="email" required autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} /></label>
        <button className="button button-dark button-wide" disabled={busy}>{busy ? "Sending…" : "Send reset link"}</button>
      </form>
      <Link to="/login" className="back-link"><UserRound size={16} /> Back to sign in</Link>
    </section>
  );
}

export function ResetPasswordPage() {
  const [query] = useSearchParams();
  const uid = query.get("uid") || "";
  const token = query.get("token") || "";
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit(event: FormEvent) {
    event.preventDefault();
    setError("");
    setSuccess("");
    if (!uid || !token) {
      setError("This password reset link is incomplete. Request a new one.");
      return;
    }
    if (password !== confirmPassword) {
      setError("The passwords do not match.");
      return;
    }
    setBusy(true);
    try {
      const result = await authApi.confirmPasswordReset(uid, token, password);
      setSuccess(result.detail);
    } catch (reason) {
      setError(reason instanceof Error ? reason.message : "Could not reset the password.");
    } finally {
      setBusy(false);
    }
  }

  return (
    <section className="centered-form">
      <div className="form-icon"><KeyRound size={23} /></div>
      <div className="eyebrow">Account recovery</div>
      <h1>Choose a new password</h1>
      <p>Use at least eight characters. You can sign in once your password is updated.</p>
      <ErrorMessage>{error}</ErrorMessage>
      <SuccessMessage>{success}</SuccessMessage>
      <form className="form-stack" onSubmit={submit}>
        <label>New password<input type="password" required minLength={8} autoComplete="new-password" value={password} onChange={(e) => setPassword(e.target.value)} /></label>
        <label>Confirm new password<input type="password" required minLength={8} autoComplete="new-password" value={confirmPassword} onChange={(e) => setConfirmPassword(e.target.value)} /></label>
        <button className="button button-dark button-wide" disabled={busy || Boolean(success)}>{busy ? "Updating…" : "Reset password"}</button>
      </form>
      {success && <Link className="back-link" to="/login">Back to sign in</Link>}
    </section>
  );
}
