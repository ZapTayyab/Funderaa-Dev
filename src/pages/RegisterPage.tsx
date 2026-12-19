import React, { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { ArrowLeft, Briefcase, Eye, EyeOff, Loader2, TrendingUp } from 'lucide-react';
import { AuthBackdrop } from '../components/AuthBackdrop';
import { EmailVerificationCard } from '../components/EmailVerificationCard';
import { useApp } from '../context/AppContext';
import type { UserRole } from '../types/funderaa';

export const RegisterPage: React.FC = () => {
  const { registerUser, loginWithGoogle, verifyEmailCode, resendVerificationCode } = useApp();
  const navigate = useNavigate();

  const [displayName, setDisplayName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [role, setRole] = useState<UserRole>('investor');
  const [agreed, setAgreed] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [googleLoading, setGoogleLoading] = useState(false);
  const [verificationStep, setVerificationStep] = useState<{
    email: string;
    code?: string;
  } | null>(null);

  const handleGoogleSignUp = async () => {
    setError(null);
    setGoogleLoading(true);
    const preferred = role === 'entrepreneur' ? 'entrepreneur' : 'investor';
    const res = await loginWithGoogle(preferred);
    setGoogleLoading(false);
    if (!res.ok) {
      setError(res.error ?? 'Google sign-in failed.');
      return;
    }
    navigate('/dashboard');
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmedEmail = email.trim();
    if (!displayName.trim() || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmedEmail) || password.length < 6) {
      setError('Enter your full name, a valid email address, and a password of at least 6 characters.');
      return;
    }
    if (!agreed) {
      setError('Please accept the platform terms to continue.');
      return;
    }
    const res = registerUser({ displayName, email: trimmedEmail, password, role });
    if (!res.ok) {
      setError(res.error ?? 'Registration failed');
      return;
    }
    if (res.requiresVerification && res.email) {
      setError(null);
      setVerificationStep({ email: res.email, code: res.verificationCode });
      return;
    }
    navigate('/dashboard');
  };

  return (
    <div className="relative flex min-h-[100dvh] items-center justify-center px-5 pt-[max(2.5rem,env(safe-area-inset-top))] pb-[max(2.5rem,env(safe-area-inset-bottom))] text-[#1A1A1A]">
      <AuthBackdrop />

      <div className="relative z-10 w-full max-w-[450px]">
        <div className="mb-7 flex items-center justify-start">
          <Link
            to="/"
            className="inline-flex items-center gap-1.5 text-[13px] font-medium text-[#6B7280] transition hover:text-[#1A1A1A]"
          >
            <ArrowLeft className="h-3.5 w-3.5" />
            Home
          </Link>
        </div>

        {verificationStep ? (
          <EmailVerificationCard
            email={verificationStep.email}
            dispatchedCode={verificationStep.code}
            onVerify={(code) => verifyEmailCode(verificationStep.email, code)}
            onResend={() => resendVerificationCode(verificationStep.email)}
            onBack={() => setVerificationStep(null)}
            onVerifiedSuccess={() => navigate('/dashboard')}
          />
        ) : (
          <div
            data-auth-card
            className="rounded-[28px] border border-white/75 bg-white/50 p-7 shadow-[0_28px_70px_-18px_rgba(15,23,42,0.12),inset_0_1px_0_rgba(255,255,255,0.92),inset_0_0_0_1px_rgba(15,23,42,0.03)] backdrop-blur-2xl backdrop-saturate-[1.35] sm:p-8"
          >
            <div className="text-center">
              <h1 className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[26px] font-semibold tracking-[-0.035em] text-[#1A1A1A]">
                Create your account
              </h1>
              <p className="mt-1.5 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13.5px] leading-[1.48] text-[#525A66]">
                Join Funderaa as an Investor or Startup Founder
              </p>
            </div>

            {error && (
              <div className="mt-6 rounded-xl border border-red-200/80 bg-red-50/75 px-3.5 py-2.5 text-[12px] font-medium text-red-700 backdrop-blur-md">
                {error}
              </div>
            )}

            <button
              type="button"
              onClick={handleGoogleSignUp}
              disabled={googleLoading}
              className="mt-6 flex min-h-[46px] w-full items-center justify-center gap-2.5 rounded-full border border-white/80 bg-white/60 px-5 py-2.5 text-[13.5px] font-medium whitespace-nowrap text-[#1A1A1A] shadow-[0_4px_14px_-4px_rgba(15,23,42,0.07),inset_0_1px_0_rgba(255,255,255,0.9),inset_0_0_0_1px_rgba(15,23,42,0.05)] backdrop-blur-md transition hover:bg-white/85 focus-visible:ring-2 focus-visible:ring-[#1A1A1A] focus-visible:ring-offset-2 focus-visible:outline-none disabled:cursor-not-allowed disabled:opacity-65"
            >
              {googleLoading ? (
                <Loader2 className="h-4 w-4 animate-spin text-[#6B7280]" />
              ) : (
                <svg viewBox="0 0 24 24" className="h-4 w-4 shrink-0" aria-hidden="true">
                  <path
                    fill="#4285F4"
                    d="M23.49 12.27c0-.79-.07-1.54-.2-2.27H12v4.51h6.47c-.29 1.48-1.14 2.73-2.4 3.58v3h3.86c2.26-2.09 3.56-5.17 3.56-8.82z"
                  />
                  <path
                    fill="#34A853"
                    d="M12 24c3.24 0 5.95-1.08 7.93-2.91l-3.86-3c-1.08.72-2.45 1.16-4.07 1.16-3.13 0-5.78-2.11-6.73-4.96H1.29v3.09C3.26 21.3 7.31 24 12 24z"
                  />
                  <path
                    fill="#FBBC05"
                    d="M5.27 14.29c-.25-.72-.38-1.49-.38-2.29s.14-1.57.38-2.29V6.62H1.29C.47 8.24 0 10.06 0 12s.47 3.76 1.29 5.38l3.98-3.09z"
                  />
                  <path
                    fill="#EA4335"
                    d="M12 4.75c1.77 0 3.35.61 4.6 1.8l3.42-3.42C17.95 1.19 15.24 0 12 0 7.31 0 3.26 2.7 1.29 6.62l3.98 3.09c.95-2.85 3.6-4.96 6.73-4.96z"
                  />
                </svg>
              )}
              <span>{googleLoading ? 'Connecting Google...' : 'Continue with Google'}</span>
            </button>

            <div className="my-5 flex items-center gap-3">
              <div className="h-px flex-1 bg-black/[0.08]" />
              <span className="text-[11.5px] font-medium text-[#7E8693]">or</span>
              <div className="h-px flex-1 bg-black/[0.08]" />
            </div>

            <form onSubmit={handleSubmit}>

              {/* Clean Segmented Role Selector */}
              <div className="mb-4">
                <span className="mb-1.5 block text-[12px] font-medium text-[#374151]">
                  I am joining as
                </span>
                <div className="grid grid-cols-2 gap-1 rounded-xl border border-white/60 bg-black/[0.04] p-1 backdrop-blur-md">
                  <button
                    type="button"
                    onClick={() => setRole('investor')}
                    className={`flex min-h-[40px] items-center justify-center gap-2 rounded-[9px] px-3 py-2 text-[12.5px] font-medium whitespace-nowrap transition ${
                      role === 'investor'
                        ? 'bg-white/85 text-[#1A1A1A] shadow-[0_2px_8px_rgba(15,23,42,0.07),inset_0_1px_0_rgba(255,255,255,0.95)]'
                        : 'text-[#5C6470] hover:text-[#1A1A1A]'
                    }`}
                  >
                    <TrendingUp className="h-3.5 w-3.5" />
                    Investor
                  </button>
                  <button
                    type="button"
                    onClick={() => setRole('entrepreneur')}
                    className={`flex min-h-[40px] items-center justify-center gap-2 rounded-[9px] px-3 py-2 text-[12.5px] font-medium whitespace-nowrap transition ${
                      role === 'entrepreneur'
                        ? 'bg-white/85 text-[#1A1A1A] shadow-[0_2px_8px_rgba(15,23,42,0.07),inset_0_1px_0_rgba(255,255,255,0.95)]'
                        : 'text-[#5C6470] hover:text-[#1A1A1A]'
                    }`}
                  >
                    <Briefcase className="h-3.5 w-3.5" />
                    Founder
                  </button>
                </div>
              </div>

              <div>
                <label
                  htmlFor="register-name"
                  className="mb-1.5 block text-[12px] font-medium text-[#374151]"
                >
                  Full Name
                </label>
                <input
                  id="register-name"
                  type="text"
                  value={displayName}
                  onChange={(e) => {
                    setDisplayName(e.target.value);
                    setError(null);
                  }}
                  placeholder="e.g. Bilal Siddiqui"
                  className="w-full rounded-xl border border-black/[0.08] bg-white/55 px-3.5 py-3 text-[13.5px] text-[#1A1A1A] placeholder-[#8A929E] shadow-[inset_0_1px_2px_rgba(15,23,42,0.03)] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white/85 focus:ring-2 focus:ring-[#1A1A1A]/10 focus:outline-none"
                />
              </div>

              <div className="mt-3.5">
                <label
                  htmlFor="register-email"
                  className="mb-1.5 block text-[12px] font-medium text-[#374151]"
                >
                  Email Address
                </label>
                <input
                  id="register-email"
                  type="email"
                  value={email}
                  onChange={(e) => {
                    setEmail(e.target.value);
                    setError(null);
                  }}
                  placeholder="you@example.com"
                  className="w-full rounded-xl border border-black/[0.08] bg-white/55 px-3.5 py-3 text-[13.5px] text-[#1A1A1A] placeholder-[#8A929E] shadow-[inset_0_1px_2px_rgba(15,23,42,0.03)] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white/85 focus:ring-2 focus:ring-[#1A1A1A]/10 focus:outline-none"
                />
              </div>

              <div className="mt-3.5">
                <label
                  htmlFor="register-password"
                  className="mb-1.5 block text-[12px] font-medium text-[#374151]"
                >
                  Password
                </label>
                <div className="relative">
                  <input
                    id="register-password"
                    type={showPassword ? 'text' : 'password'}
                    value={password}
                    onChange={(e) => {
                      setPassword(e.target.value);
                      setError(null);
                    }}
                    placeholder="Minimum 6 characters"
                    className="w-full rounded-xl border border-black/[0.08] bg-white/55 px-3.5 py-3 pr-10 text-[13.5px] text-[#1A1A1A] placeholder-[#8A929E] shadow-[inset_0_1px_2px_rgba(15,23,42,0.03)] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white/85 focus:ring-2 focus:ring-[#1A1A1A]/10 focus:outline-none"
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword((v) => !v)}
                    aria-label={showPassword ? 'Hide password' : 'Show password'}
                    className="absolute inset-y-0 right-3 flex items-center text-[#7E8693] transition hover:text-[#1A1A1A]"
                  >
                    {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
                  </button>
                </div>
              </div>

              <label className="mt-4 flex cursor-pointer items-start gap-2.5 text-[12px] leading-[1.45] text-[#525A66]">
                <input
                  type="checkbox"
                  checked={agreed}
                  onChange={(e) => setAgreed(e.target.checked)}
                  className="mt-0.5 h-4 w-4 rounded border-black/20 accent-[#1A1A1A]"
                />
                <span>
                  I agree to Funderaa&apos;s Terms of Service and Sepolia Audit Trail Policy
                </span>
              </label>

              <button
                type="submit"
                className="mt-5 flex min-h-[46px] w-full items-center justify-center rounded-full bg-[#1A1A1A]/92 px-6 py-3 text-[13.5px] font-medium whitespace-nowrap text-white shadow-[0_14px_26px_-8px_rgba(0,0,0,0.3),inset_0_1px_0_rgba(255,255,255,0.14)] backdrop-blur-md transition hover:bg-[#1A1A1A] focus-visible:ring-2 focus-visible:ring-[#1A1A1A] focus-visible:ring-offset-2 focus-visible:outline-none"
              >
                Create Account &amp; Verify Email
              </button>
            </form>
          </div>
        )}

        <p className="mt-6 text-center text-[13px] text-[#6B7280]">
          Already have an account?{' '}
          <Link to="/login" className="font-semibold text-[#1A1A1A] hover:underline">
            Sign In
          </Link>
        </p>
      </div>
    </div>
  );
};
