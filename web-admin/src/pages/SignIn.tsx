import { useEffect, useState } from 'react';
import { sendPasswordResetEmail, signInWithEmailAndPassword } from 'firebase/auth';
import { auth } from '../firebase';
import { Brand } from '../components/Icon';

function friendlyAuthError(error: unknown): string {
  const code = (error as { code?: string })?.code ?? '';
  switch (code) {
    case 'auth/invalid-credential':
    case 'auth/wrong-password':
    case 'auth/user-not-found':
      return 'Incorrect email or password.';
    case 'auth/invalid-email':
      return 'Enter a valid email address.';
    case 'auth/user-disabled':
      return 'This account has been disabled. Contact the administrator.';
    case 'auth/too-many-requests':
      return 'Too many failed attempts. Wait a few minutes and try again.';
    case 'auth/network-request-failed':
      return 'Network error. Check your connection and try again.';
    default:
      return 'Sign-in failed. Please try again.';
  }
}

export default function SignIn({ notice, clearNotice }: {
  /** Message from App, e.g. a signed-in account without dashboard access. */
  notice?: string | null;
  clearNotice?: () => void;
}) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [resetNotice, setResetNotice] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [resetting, setResetting] = useState(false);

  // App rejected the account after sign-in (no dashboard role): stop loading.
  useEffect(() => {
    if (notice) setSubmitting(false);
  }, [notice]);

  const shownError = error ?? notice ?? null;

  return (
    <main className="sign-in">
      <section className="sign-in-card">
        <Brand />
        <h1>Welcome back</h1>
        <p>Sign in with your department or administration account. Your workspace is set by your account role.</p>
        <form onSubmit={async (e) => {
          e.preventDefault();
          setError(null);
          clearNotice?.();
          setSubmitting(true);
          try {
            // App's onAuthStateChanged listener reads users/{uid} and routes
            // to the workspace for the account's role (or signs back out
            // with a notice when the account has no dashboard access).
            await signInWithEmailAndPassword(auth, email.trim(), password);
          } catch (err) {
            setError(friendlyAuthError(err));
            setSubmitting(false);
          }
        }}>
          <label>
            Email
            <input type="email" required autoComplete="email"
              placeholder="nadia.raza@roads.fixly.pk" disabled={submitting}
              value={email} onChange={(e) => setEmail(e.target.value)} />
          </label>
          <label>
            Password
            <input type="password" required autoComplete="current-password"
              placeholder="••••••••" disabled={submitting}
              value={password} onChange={(e) => setPassword(e.target.value)} />
          </label>
          {shownError && <p className="sign-in-error" role="alert">{shownError}</p>}
          {resetNotice && <p className="notice-success" role="status">{resetNotice}</p>}
          <button type="submit" className="btn-primary wide" disabled={submitting}>
            {submitting ? 'Signing in…' : 'Sign in'}
          </button>
          <button type="button" className="link-btn" disabled={submitting || resetting}
            onClick={async () => {
              setError(null);
              setResetNotice(null);
              clearNotice?.();
              if (!email.trim()) {
                setError('Enter your email above first, then tap “Forgot password”.');
                return;
              }
              setResetting(true);
              try {
                await sendPasswordResetEmail(auth, email.trim());
              } catch (err) {
                const code = (err as { code?: string })?.code ?? '';
                // Do not reveal whether the account exists.
                if (code !== 'auth/user-not-found') {
                  setError(friendlyAuthError(err));
                  setResetting(false);
                  return;
                }
              }
              setResetNotice(
                'If an account exists for that email, a password-reset link '
                + 'has been sent. Check your inbox (and spam folder).',
              );
              setResetting(false);
            }}>
            {resetting ? 'Sending reset email…' : 'Forgot password?'}
          </button>
        </form>
        <p className="sign-in-note">
          Dashboard accounts are created by the administrator — there is no
          public sign-up. Citizens use the Fixly mobile app.
        </p>
      </section>
    </main>
  );
}
