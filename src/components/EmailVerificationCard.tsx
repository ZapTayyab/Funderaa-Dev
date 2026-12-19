import React, { useEffect, useRef, useState } from 'react';
import { ArrowLeft, CheckCircle2, MailCheck, RefreshCw } from 'lucide-react';

interface EmailVerificationCardProps {
  email: string;
  dispatchedCode?: string;
  onVerify: (code: string) => { ok: boolean; error?: string };
  onResend: () => { ok: boolean; code?: string; error?: string };
  onBack: () => void;
  onVerifiedSuccess: () => void;
}

export const EmailVerificationCard: React.FC<EmailVerificationCardProps> = ({
  email,
  dispatchedCode,
  onVerify,
  onResend,
  onBack,
  onVerifiedSuccess,
}) => {
  const [digits, setDigits] = useState<string[]>(['', '', '', '', '', '']);
  const [activeCodeHint, setActiveCodeHint] = useState<string | undefined>(dispatchedCode);
  const [error, setError] = useState<string | null>(null);
  const [resendCooldown, setResendCooldown] = useState(30);
  const [resentNotice, setResentNotice] = useState(false);
  const [verifiedSuccess, setVerifiedSuccess] = useState(false);
  const inputsRef = useRef<(HTMLInputElement | null)[]>([]);

  useEffect(() => {
    setActiveCodeHint(dispatchedCode);
  }, [dispatchedCode]);

  useEffect(() => {
    inputsRef.current[0]?.focus();
  }, []);

  useEffect(() => {
    if (resendCooldown <= 0) return;
    const id = window.setInterval(() => {
      setResendCooldown((prev) => (prev > 0 ? prev - 1 : 0));
    }, 1000);
    return () => window.clearInterval(id);
  }, [resendCooldown]);

  const handleDigitChange = (index: number, rawValue: string) => {
    const cleaned = rawValue.replace(/\D/g, '');
    setError(null);

    if (!cleaned) {
      const next = [...digits];
      next[index] = '';
      setDigits(next);
      return;
    }

    if (cleaned.length > 1) {
      const sliced = cleaned.slice(0, 6).split('');
      const next = ['', '', '', '', '', ''];
      sliced.forEach((char, idx) => {
        next[idx] = char;
      });
      setDigits(next);
      const focusIdx = Math.min(sliced.length, 5);
      inputsRef.current[focusIdx]?.focus();
      return;
    }

    const next = [...digits];
    next[index] = cleaned;
    setDigits(next);
    if (index < 5) {
      inputsRef.current[index + 1]?.focus();
    }
  };

  const handleKeyDown = (index: number, e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.key === 'Backspace' && !digits[index] && index > 0) {
      inputsRef.current[index - 1]?.focus();
    } else if (e.key === 'ArrowLeft' && index > 0) {
      inputsRef.current[index - 1]?.focus();
    } else if (e.key === 'ArrowRight' && index < 5) {
      inputsRef.current[index + 1]?.focus();
    }
  };

  const handlePaste = (e: React.ClipboardEvent<HTMLInputElement>) => {
    e.preventDefault();
    const pasted = e.clipboardData.getData('text').replace(/\D/g, '').slice(0, 6);
    if (!pasted) return;
    const next = ['', '', '', '', '', ''];
    pasted.split('').forEach((char, idx) => {
      next[idx] = char;
    });
    setDigits(next);
    setError(null);
    inputsRef.current[Math.min(pasted.length, 5)]?.focus();
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const code = digits.join('');
    const res = onVerify(code);
    if (!res.ok) {
      setError(res.error ?? 'Invalid verification code.');
      return;
    }
    setVerifiedSuccess(true);
    window.setTimeout(() => {
      onVerifiedSuccess();
    }, 550);
  };

  const handleResend = () => {
    if (resendCooldown > 0) return;
    const res = onResend();
    if (!res.ok) {
      setError(res.error ?? 'Could not resend code.');
      return;
    }
    setActiveCodeHint(res.code);
    setDigits(['', '', '', '', '', '']);
    setError(null);
    setResentNotice(true);
    setResendCooldown(30);
    inputsRef.current[0]?.focus();
    window.setTimeout(() => setResentNotice(false), 3500);
  };

  const handleAutoFill = () => {
    if (!activeCodeHint || activeCodeHint.length !== 6) return;
    setDigits(activeCodeHint.split(''));
    setError(null);
    inputsRef.current[5]?.focus();
  };

  return (
    <div
      data-auth-card
      className="rounded-[28px] border border-white/75 bg-white/50 p-7 shadow-[0_28px_70px_-18px_rgba(15,23,42,0.12),inset_0_1px_0_rgba(255,255,255,0.92),inset_0_0_0_1px_rgba(15,23,42,0.03)] backdrop-blur-2xl backdrop-saturate-[1.35] sm:p-8"
    >
      <div className="flex flex-col items-center text-center">
        <div className="flex h-12 w-12 items-center justify-center rounded-2xl border border-white/75 bg-white/60 text-[#1A1A1A] shadow-[inset_0_1px_0_rgba(255,255,255,0.9)] backdrop-blur-md">
          {verifiedSuccess ? (
            <CheckCircle2 className="h-6 w-6 text-[#10B981]" />
          ) : (
            <MailCheck className="h-5 w-5 text-[#1A1A1A]" />
          )}
        </div>
        <h1 className="mt-4 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[24px] font-semibold tracking-[-0.03em] text-[#1A1A1A]">
          {verifiedSuccess ? 'Email Verified' : 'Verify your email'}
        </h1>
        <p className="mt-1.5 max-w-[320px] font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13px] leading-[1.5] text-[#525A66]">
          Enter the 6-digit verification code dispatched to{' '}
          <span className="font-medium text-[#1A1A1A]">{email}</span>
        </p>
      </div>

      {/* Simulated Inbox Dispatch Box for Instant Verification */}
      {activeCodeHint && !verifiedSuccess && (
        <div className="mt-5 flex items-center justify-between gap-3 rounded-2xl border border-white/75 bg-white/48 px-4 py-3 backdrop-blur-md">
          <div className="min-w-0">
            <div className="text-[11px] font-medium text-[#525A66]">
              Inbox preview · Verification code
            </div>
            <div className="font-mono-num mt-0.5 text-[15px] font-semibold tracking-[0.2em] text-[#1A1A1A]">
              {activeCodeHint}
            </div>
          </div>
          <button
            type="button"
            onClick={handleAutoFill}
            className="shrink-0 rounded-full border border-white/80 bg-white/75 px-3.5 py-1.5 text-[11.5px] font-medium whitespace-nowrap text-[#1A1A1A] shadow-[0_2px_6px_rgba(15,23,42,0.05)] transition hover:bg-[#1A1A1A] hover:text-white focus-visible:ring-2 focus-visible:ring-[#1A1A1A] focus-visible:outline-none"
          >
            Auto-fill
          </button>
        </div>
      )}

      {error && (
        <div className="mt-4 rounded-xl border border-red-200/80 bg-red-50/75 px-3.5 py-2.5 text-[12px] font-medium text-red-700 backdrop-blur-md">
          {error}
        </div>
      )}

      {resentNotice && !error && (
        <div className="mt-4 rounded-xl border border-emerald-200/80 bg-emerald-50/75 px-3.5 py-2.5 text-[12px] font-medium text-emerald-700 backdrop-blur-md">
          A fresh 6-digit verification code has been dispatched.
        </div>
      )}

      <form onSubmit={handleSubmit} className="mt-6">
        <div className="grid grid-cols-6 gap-2 sm:gap-2.5">
          {digits.map((digit, index) => (
            <input
              key={index}
              ref={(el) => {
                inputsRef.current[index] = el;
              }}
              type="text"
              inputMode="numeric"
              maxLength={6}
              aria-label={`Verification digit ${index + 1}`}
              value={digit}
              onChange={(e) => handleDigitChange(index, e.target.value)}
              onKeyDown={(e) => handleKeyDown(index, e)}
              onPaste={handlePaste}
              disabled={verifiedSuccess}
              className="font-mono-num h-12 w-full rounded-xl border border-black/[0.08] bg-white/55 text-center text-[18px] font-semibold text-[#1A1A1A] shadow-[inset_0_1px_2px_rgba(15,23,42,0.03)] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white/88 focus:ring-2 focus:ring-[#1A1A1A]/10 focus:outline-none disabled:opacity-60"
            />
          ))}
        </div>

        <button
          type="submit"
          disabled={verifiedSuccess}
          className="mt-6 flex min-h-[46px] w-full items-center justify-center rounded-full bg-[#1A1A1A]/92 px-6 py-3 text-[13.5px] font-medium whitespace-nowrap text-white shadow-[0_14px_26px_-8px_rgba(0,0,0,0.3),inset_0_1px_0_rgba(255,255,255,0.14)] backdrop-blur-md transition hover:bg-[#1A1A1A] focus-visible:ring-2 focus-visible:ring-[#1A1A1A] focus-visible:ring-offset-2 focus-visible:outline-none disabled:opacity-70"
        >
          {verifiedSuccess ? 'Activating Account...' : 'Verify & Launch Portal'}
        </button>
      </form>

      <div className="mt-5 flex items-center justify-between gap-3 border-t border-black/[0.07] pt-4 text-[12px]">
        <button
          type="button"
          onClick={onBack}
          className="inline-flex items-center gap-1.5 font-medium whitespace-nowrap text-[#525A66] transition hover:text-[#1A1A1A]"
        >
          <ArrowLeft className="h-3.5 w-3.5" />
          Change email
        </button>

        <button
          type="button"
          onClick={handleResend}
          disabled={resendCooldown > 0 || verifiedSuccess}
          className="font-mono-num inline-flex items-center gap-1.5 font-medium whitespace-nowrap text-[#1A1A1A] transition hover:text-[#3B82F6] disabled:cursor-not-allowed disabled:text-[#8A929E]"
        >
          <RefreshCw className="h-3 w-3" />
          {resendCooldown > 0 ? `Resend in ${resendCooldown}s` : 'Resend code'}
        </button>
      </div>
    </div>
  );
};
