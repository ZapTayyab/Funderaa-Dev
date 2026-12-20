import React, { useEffect, useState } from 'react';
import { useNavigate, useParams, useSearchParams } from 'react-router-dom';
import {
  ArrowLeft,
  Building2,
  CheckCircle2,
  ExternalLink,
  Globe,
  Loader2,
  MapPin,
  Rocket,
  Search,
  ShieldCheck,
  StopCircle,
  Users,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { paymentRailService } from '../services/paymentRailService';
import {
  calculateOwnershipBasisPoints,
  calculateOwnershipPercent,
  calculateRoundProgress,
  formatCurrency,
  isRoundOpen,
} from '../utils/calculators';
import type { FundingRoundModel } from '../types/funderaa';
import { TxHashBadge } from '../components/TxHashBadge';
import { LaunchRoundModal } from '../components/LaunchRoundModal';
import { StartupCard } from '../components/StartupCard';

export const StartupsPage: React.FC = () => {
  const { startupId } = useParams();
  const [searchParams, setSearchParams] = useSearchParams();
  const navigate = useNavigate();
  const {
    currentUser,
    startups,
    rounds,
    investments,
    submitInvestment,
    createFundingRound,
    closeFundingRound,
  } = useApp();

  const [query, setQuery] = useState('');
  const [industryFilter, setIndustryFilter] = useState('All');

  // Invest Modal State
  const [selectedRound, setSelectedRound] = useState<FundingRoundModel | null>(null);
  const [amountInput, setAmountInput] = useState('5000');
  const [paymentMethod, setPaymentMethod] = useState<'safepay' | 'manual_bank' | 'easypaisa'>(
    'safepay',
  );
  const [paymentRef, setPaymentRef] = useState('HBL-TXN-2026-901');
  const [checkoutLoading, setCheckoutLoading] = useState(false);
  const [checkoutError, setCheckoutError] = useState<string | null>(null);
  const [investSuccessMsg, setInvestSuccessMsg] = useState<string | null>(null);

  // Founder / Admin Round Controls State
  const [launchModalOpen, setLaunchModalOpen] = useState(false);
  const [confirmCloseRoundId, setConfirmCloseRoundId] = useState<string | null>(null);

  // Open Invest modal automatically when arriving via ?invest=<roundId>
  const investParam = searchParams.get('invest');
  useEffect(() => {
    if (!startupId || !investParam) return;
    const match = rounds.find(
      (r) => r.id === investParam && r.startupId === startupId && isRoundOpen(r),
    );
    if (match) {
      setSelectedRound(match);
      setAmountInput(String(match.minInvestment * 2));
      setCheckoutError(null);
      const next = new URLSearchParams(searchParams);
      next.delete('invest');
      setSearchParams(next, { replace: true });
    }
  }, [startupId, investParam, rounds, searchParams, setSearchParams]);

  const approvedStartups = startups.filter((s) => s.status === 'approved');
  const industries = ['All', ...Array.from(new Set(approvedStartups.map((s) => s.industry)))];

  // Detail View when /startups/:startupId is active
  if (startupId) {
    const startup = startups.find((s) => s.id === startupId);
    if (!startup) {
      return (
        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-8 text-center">
          <p className="text-sm font-semibold text-[#64748B]">Startup not found.</p>
          <button
            type="button"
            onClick={() => navigate('/startups')}
            className="mt-4 text-xs font-bold text-[#1A73E8] hover:underline"
          >
            Back to Startups
          </button>
        </div>
      );
    }

    const startupRounds = rounds.filter((r) => r.startupId === startup.id);
    const liveRound = startupRounds.find(isRoundOpen) ?? null;
    const canManageRounds =
      Boolean(currentUser) &&
      (currentUser!.uid === startup.founderId || currentUser!.role === 'admin');
    const canLaunchRound =
      Boolean(currentUser) &&
      startup.status === 'approved' &&
      !liveRound &&
      (currentUser!.role === 'admin' ||
        (currentUser!.role === 'entrepreneur' &&
          currentUser!.isVerified &&
          currentUser!.uid === startup.founderId));
    const myStartupInvestments = currentUser
      ? investments.filter(
          (inv) =>
            inv.startupId === startup.id &&
            inv.investorId === currentUser.uid &&
            inv.paymentStatus === 'approved' &&
            Boolean(inv.blockchainTxHash),
        )
      : [];
    const amountNum = Number(amountInput) || 0;
    const projectedTotal = (selectedRound?.raisedAmount ?? 0) + amountNum;
    const estOwnership = selectedRound
      ? calculateOwnershipPercent(amountNum, Math.max(projectedTotal, 1))
      : 0;
    const estBps = selectedRound
      ? calculateOwnershipBasisPoints(amountNum, Math.max(projectedTotal, 1))
      : 0;

    const handleInvestSubmit = async (e: React.FormEvent) => {
      e.preventDefault();
      if (!selectedRound || !currentUser || amountNum < selectedRound.minInvestment) return;

      setCheckoutError(null);
      setCheckoutLoading(true);
      const result = await paymentRailService.initiateCheckout({
        roundId: selectedRound.id,
        startupId: startup.id,
        userId: currentUser.uid,
        amountPkr: amountNum,
        investorEmail: currentUser.email,
        paymentMethod,
        manualReference: paymentRef,
      });
      setCheckoutLoading(false);

      if (!result.ok) {
        setCheckoutError(result.error);
        return;
      }

      if (result.rail === 'safepay') {
        submitInvestment({
          roundId: selectedRound.id,
          amount: amountNum,
          paymentMethod: 'safepay',
          paymentRail: 'safepay',
          trackerToken: result.trackerToken,
          paymentReference: result.trackerToken,
        });
        window.location.assign(result.checkoutUrl);
        return;
      }

      const created = submitInvestment({
        roundId: selectedRound.id,
        amount: amountNum,
        paymentMethod,
        paymentRail: 'manual',
        paymentReference: result.paymentReference,
      });
      if (created) {
        setInvestSuccessMsg(
          `Manual escrow proof (${created.paymentReference}) queued for admin verification.`,
        );
        setSelectedRound(null);
      }
    };

    return (
      <div className="space-y-6">
        <button
          type="button"
          onClick={() => navigate('/startups')}
          className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#475569] hover:text-[#0F172A]"
        >
          <ArrowLeft className="h-4 w-4" />
          Back to Marketplace
        </button>

        {investSuccessMsg && (
          <div className="flex items-center justify-between rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
            <div className="flex items-center gap-2">
              <CheckCircle2 className="h-4 w-4" />
              <span>{investSuccessMsg}</span>
            </div>
            <button
              type="button"
              onClick={() => navigate('/my-investments')}
              className="underline"
            >
              View Portfolio
            </button>
          </div>
        )}

        {/* Startup Hero Card */}
        <div className="overflow-hidden rounded-[24px] border border-black/[0.06] bg-white shadow-[0_10px_32px_-16px_rgba(15,23,42,0.12)]">
          {startup.bannerUrl && (
            <div className="relative aspect-[21/7] max-h-[260px] w-full overflow-hidden bg-[#F1F5F9]">
              <img
                src={startup.bannerUrl}
                alt={`${startup.name} banner`}
                className="h-full w-full object-cover"
              />
              <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-black/40 via-transparent to-black/10" />
            </div>
          )}

          <div className="p-6 lg:p-8">
          <div className="flex flex-wrap items-start justify-between gap-4">
            <div>
              <div className="flex flex-wrap items-center gap-2">
                <span className="rounded-md bg-[#E8F0FE] px-2.5 py-1 text-xs font-bold text-[#1A73E8]">
                  {startup.startupNumber}
                </span>
                <span className="rounded-full bg-[#F1F5F9] px-3 py-1 text-xs font-semibold text-[#475569]">
                  {startup.industry}
                </span>
                <span className="inline-flex items-center gap-1 rounded-full bg-[#F0FDF4] px-3 py-1 text-xs font-bold text-[#16A34A]">
                  <ShieldCheck className="h-3.5 w-3.5" />
                  {startup.status}
                </span>
              </div>
              <h1 className="mt-3 text-2xl font-extrabold text-[#0F172A] lg:text-3xl">
                {startup.name}
              </h1>
              <p className="mt-2 max-w-2xl text-sm leading-relaxed text-[#475569]">
                {startup.description}
              </p>
            </div>

            <div className="flex flex-col items-end gap-3">
              <div className="rounded-2xl border border-[#E2E8F0] bg-[#F8FAFC] px-5 py-4 text-right">
                <div className="text-[11px] font-bold text-[#64748B] uppercase">Valuation</div>
                <div className="font-mono-num mt-0.5 text-2xl font-extrabold text-[#0F172A]">
                  {formatCurrency(startup.valuation)}
                </div>
                <div className="mt-1 text-xs font-semibold text-[#1A73E8]">
                  {startup.equityOffered}% Equity Offered
                </div>
              </div>
              {canLaunchRound && (
                <button
                  type="button"
                  onClick={() => setLaunchModalOpen(true)}
                  className="inline-flex min-h-[42px] items-center gap-1.5 rounded-xl bg-[#1A1A1A] px-4 py-2 text-xs font-semibold text-white shadow-xs transition hover:bg-[#2E2E2E]"
                >
                  <Rocket className="h-4 w-4" />
                  Open Funding Round
                </button>
              )}
            </div>
          </div>

          <div className="mt-6 grid grid-cols-2 gap-4 border-t border-[#E2E8F0] pt-6 sm:grid-cols-4">
            <div className="flex items-center gap-2.5 text-xs text-[#475569]">
              <MapPin className="h-4 w-4 text-[#94A3B8]" />
              <span>{startup.location}</span>
            </div>
            <div className="flex items-center gap-2.5 text-xs text-[#475569]">
              <Users className="h-4 w-4 text-[#94A3B8]" />
              <span>{startup.teamSize} team members</span>
            </div>
            <div className="flex items-center gap-2.5 text-xs text-[#475569]">
              <Building2 className="h-4 w-4 text-[#94A3B8]" />
              <span>Reg: {startup.businessRegNumber || 'Verified'}</span>
            </div>
            {startup.website && (
              <a
                href={startup.website}
                target="_blank"
                rel="noreferrer"
                className="flex items-center gap-1.5 text-xs font-semibold text-[#1A73E8] hover:underline"
              >
                <Globe className="h-4 w-4" />
                <span>Website</span>
                <ExternalLink className="h-3 w-3" />
              </a>
            )}
          </div>
          </div>
        </div>

        {/* Funding Rounds for this Startup */}
        <section className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <h2 className="text-lg font-extrabold text-[#0F172A]">Funding Rounds</h2>
            {canLaunchRound && (
              <button
                type="button"
                onClick={() => setLaunchModalOpen(true)}
                className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl bg-[#1A1A1A] px-3.5 py-1.5 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
              >
                <Rocket className="h-3.5 w-3.5" />
                Open Funding Round
              </button>
            )}
          </div>
          {startupRounds.length === 0 ? (
            <div className="flex flex-col items-start justify-between gap-4 rounded-2xl border border-[#E2E8F0] bg-white p-6 text-sm text-[#64748B] sm:flex-row sm:items-center">
              <span>No funding rounds opened for this startup yet.</span>
              {canLaunchRound && (
                <button
                  type="button"
                  onClick={() => setLaunchModalOpen(true)}
                  className="inline-flex min-h-[40px] items-center gap-1.5 rounded-xl bg-[#1A1A1A] px-4 py-2 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                >
                  <Rocket className="h-4 w-4" />
                  Open Funding Round
                </button>
              )}
            </div>
          ) : (
            <div className="grid gap-4 md:grid-cols-2">
              {startupRounds.map((round) => {
                const pct = calculateRoundProgress(round);
                const open = isRoundOpen(round);
                const roundEquity = round.equityOffered ?? startup.equityOffered;
                return (
                  <div
                    key={round.id}
                    className="rounded-2xl border border-white/80 bg-white/90 p-6 shadow-xs backdrop-blur-xl"
                  >
                    <div className="flex items-start justify-between gap-2">
                      <div>
                        <span
                          className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold uppercase ${
                            open
                              ? 'bg-[#EFF6FF] text-[#1D4ED8]'
                              : 'bg-[#F1F5F9] text-[#64748B]'
                          }`}
                        >
                          {open ? 'Live Round' : round.status}
                        </span>
                        <h3 className="mt-2 text-base font-bold text-[#1A1A1A]">{round.title}</h3>
                      </div>
                      <div className="text-right text-xs text-[#64748B]">
                        <div>
                          Min: <strong className="text-[#1A1A1A]">{formatCurrency(round.minInvestment)}</strong>
                        </div>
                        <div className="mt-0.5 text-[11px] font-semibold text-[#3B82F6]">
                          {roundEquity}% Equity
                        </div>
                      </div>
                    </div>

                    <div className="mt-4">
                      <div className="flex justify-between text-xs font-semibold">
                        <span className="font-mono-num text-[#1A1A1A]">
                          {formatCurrency(round.raisedAmount)} raised
                        </span>
                        <span className="font-mono-num text-[#64748B]">
                          Goal {formatCurrency(round.targetAmount)} ({pct.toFixed(1)}%)
                        </span>
                      </div>
                      <div className="mt-2 h-2.5 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                        <div
                          className="h-full rounded-full bg-gradient-to-r from-[#3B82F6] to-[#00C896]"
                          style={{ width: `${pct}%` }}
                        />
                      </div>
                    </div>

                    <div className="mt-5 flex flex-wrap items-center justify-between gap-2">
                      <span className="text-xs text-[#64748B]">
                        {round.investorCount} investors
                      </span>
                      {open && (
                        <div className="flex flex-wrap items-center gap-2">
                          {canManageRounds &&
                            (confirmCloseRoundId === round.id ? (
                              <>
                                <button
                                  type="button"
                                  onClick={() => {
                                    closeFundingRound(round.id);
                                    setConfirmCloseRoundId(null);
                                    setInvestSuccessMsg(`Closed "${round.title}".`);
                                  }}
                                  className="min-h-[36px] rounded-xl bg-[#DC2626] px-3 py-1.5 text-xs font-bold text-white"
                                >
                                  Confirm Close
                                </button>
                                <button
                                  type="button"
                                  onClick={() => setConfirmCloseRoundId(null)}
                                  className="min-h-[36px] rounded-xl border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-xs font-semibold text-[#475569]"
                                >
                                  Cancel
                                </button>
                              </>
                            ) : (
                              <button
                                type="button"
                                onClick={() => setConfirmCloseRoundId(round.id)}
                                className="inline-flex min-h-[36px] items-center gap-1 rounded-xl border border-[#EF4444]/30 bg-[#FEF2F2] px-3 py-1.5 text-xs font-bold text-[#DC2626] transition hover:bg-[#FEE2E2]"
                              >
                                <StopCircle className="h-3.5 w-3.5" />
                                Close Round
                              </button>
                            ))}
                          <button
                            type="button"
                            onClick={() => {
                              setSelectedRound(round);
                              setAmountInput(String(round.minInvestment * 2));
                              setCheckoutError(null);
                            }}
                            className={`min-h-[36px] rounded-xl px-4 py-1.5 text-xs font-semibold transition ${
                              canManageRounds
                                ? 'border border-[#BFDBFE] bg-[#EFF6FF] text-[#1D4ED8] hover:bg-[#DBEAFE]'
                                : 'bg-[#1A1A1A] text-white hover:bg-[#2E2E2E]'
                            }`}
                          >
                            {canManageRounds ? 'Preview Investor View' : 'Invest Now'}
                          </button>
                        </div>
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </section>

        {/* Investor's Approved On-Chain Receipts for this Startup */}
        {myStartupInvestments.length > 0 && (
          <section className="space-y-3 rounded-[20px] border border-[#E2E8F0] bg-white p-6">
            <h2 className="text-base font-extrabold text-[#0F172A]">
              Your Approved Investments &amp; Blockchain Trx Hashes
            </h2>
            <div className="grid gap-3 md:grid-cols-2">
              {myStartupInvestments.map((inv) => (
                <div
                  key={inv.id}
                  className="space-y-2.5 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-4"
                >
                  <div className="flex items-center justify-between text-xs">
                    <span className="font-bold text-[#0F172A]">{inv.roundTitle}</span>
                    <span className="font-mono-num font-extrabold text-[#16A34A]">
                      {formatCurrency(inv.amount)} Approved
                    </span>
                  </div>
                  {inv.blockchainTxHash && <TxHashBadge txHash={inv.blockchainTxHash} />}
                </div>
              ))}
            </div>
          </section>
        )}

        {/* Invest Modal (Frosted Glass Bottom Sheet on Mobile) */}
        {selectedRound && (
          <div className="fixed inset-0 z-50 flex items-end justify-center bg-[#0F172A]/35 p-0 backdrop-blur-sm sm:items-center sm:p-4">
            <form
              onSubmit={handleInvestSubmit}
              className="max-h-[92dvh] w-full max-w-lg overflow-y-auto rounded-t-[28px] border border-white/80 bg-white/82 px-5 pt-3 pb-[max(1.5rem,env(safe-area-inset-bottom))] shadow-[0_28px_70px_-18px_rgba(15,23,42,0.22),inset_0_1px_0_rgba(255,255,255,0.95)] backdrop-blur-2xl backdrop-saturate-[1.35] sm:rounded-[28px] sm:p-7"
            >
              {/* Mobile drag handle indicator */}
              <div className="mx-auto mb-3 h-1 w-10 rounded-full bg-black/15 sm:hidden" />

              <h3 className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[20px] font-semibold tracking-[-0.03em] text-[#1A1A1A]">
                Invest in {selectedRound.startupName}
              </h3>
              <p className="mt-0.5 text-xs text-[#525A66]">{selectedRound.title}</p>

              <div className="mt-5">
                <label className="mb-1.5 block text-xs font-medium text-[#374151]">
                  Investment Amount (PKR) — Min {formatCurrency(selectedRound.minInvestment)}
                </label>
                <input
                  type="number"
                  inputMode="numeric"
                  min={selectedRound.minInvestment}
                  step={100}
                  value={amountInput}
                  onChange={(e) => setAmountInput(e.target.value)}
                  className="font-mono-num min-h-[48px] w-full rounded-xl border border-black/[0.08] bg-white/65 px-3.5 py-2.5 text-base font-bold text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white/95 focus:ring-2 focus:ring-[#1A1A1A]/10 focus:outline-none"
                />
              </div>

              {/* Live Ownership Preview */}
              <div className="mt-4 rounded-xl border border-white/75 bg-white/55 p-3.5 backdrop-blur-md">
                <div className="flex items-center justify-between text-xs">
                  <span className="text-[#525A66]">Estimated Round Stake</span>
                  <span className="font-mono-num font-bold text-[#1A1A1A]">
                    {estOwnership.toFixed(2)}% ({estBps} bps)
                  </span>
                </div>
              </div>

              <div className="mt-4">
                <label className="mb-1.5 block text-xs font-medium text-[#374151]">
                  Payment Rail
                </label>
                <div className="grid grid-cols-1 gap-2 sm:grid-cols-3">
                  {[
                    { id: 'safepay', label: 'Safepay Sandbox' },
                    { id: 'manual_bank', label: 'Manual Escrow (Bank)' },
                    { id: 'easypaisa', label: 'Manual Escrow (EasyPaisa)' },
                  ].map((m) => (
                    <button
                      key={m.id}
                      type="button"
                      onClick={() => {
                        setPaymentMethod(m.id as typeof paymentMethod);
                        setCheckoutError(null);
                      }}
                      className={`min-h-[44px] rounded-xl border px-3 py-2 text-xs font-semibold transition ${
                        paymentMethod === m.id
                          ? 'border-[#1A1A1A] bg-[#1A1A1A] text-white shadow-[0_8px_18px_-8px_rgba(0,0,0,0.35)]'
                          : 'border-black/[0.08] bg-white/60 text-[#374151] hover:bg-white/90'
                      }`}
                    >
                      {m.label}
                    </button>
                  ))}
                </div>
              </div>

              {paymentMethod === 'safepay' ? (
                <p className="mt-3 rounded-xl border border-[#DBEAFE] bg-[#EFF6FF]/85 px-3.5 py-2.5 text-[11.5px] leading-relaxed text-[#1E40AF]">
                  You&apos;ll be redirected to Safepay&apos;s hosted sandbox checkout (web or
                  mobile). Escrow status updates automatically after verified webhook confirmation.
                </p>
              ) : (
                <div className="mt-4">
                  <label className="mb-1.5 block text-xs font-medium text-[#374151]">
                    Transfer Reference / Receipt ID
                  </label>
                  <input
                    type="text"
                    value={paymentRef}
                    onChange={(e) => setPaymentRef(e.target.value)}
                    className="font-mono-num min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/65 px-3.5 py-2 text-xs text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white/95 focus:ring-2 focus:ring-[#1A1A1A]/10 focus:outline-none"
                  />
                  <p className="mt-1 text-[11px] text-[#525A66]">
                    Manual Payment Proof fallback: verified by Admin before minting your Sepolia
                    receipt.
                  </p>
                </div>
              )}

              {checkoutError && (
                <div className="mt-4 rounded-xl border border-amber-200/85 bg-amber-50/85 px-3.5 py-2.5 text-[11.5px] font-medium text-amber-800 backdrop-blur-md">
                  <div>{checkoutError}</div>
                  {paymentMethod === 'safepay' && (
                    <button
                      type="button"
                      onClick={() => {
                        setPaymentMethod('manual_bank');
                        setCheckoutError(null);
                      }}
                      className="mt-1.5 font-bold text-[#1A1A1A] underline"
                    >
                      Switch to Manual Payment Proof
                    </button>
                  )}
                </div>
              )}

              <div className="mt-6 flex flex-col-reverse gap-2.5 sm:flex-row sm:justify-end">
                <button
                  type="button"
                  onClick={() => {
                    setSelectedRound(null);
                    setCheckoutError(null);
                  }}
                  className="min-h-[46px] rounded-full border border-black/[0.1] bg-white/65 px-5 py-2.5 text-xs font-semibold text-[#374151] transition hover:bg-white"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={checkoutLoading || amountNum < selectedRound.minInvestment}
                  className="inline-flex min-h-[46px] items-center justify-center gap-1.5 rounded-full bg-[#1A1A1A] px-6 py-2.5 text-xs font-semibold text-white shadow-[0_12px_24px_-8px_rgba(0,0,0,0.3)] transition hover:bg-[#2E2E2E] disabled:opacity-50"
                >
                  {checkoutLoading && <Loader2 className="h-3.5 w-3.5 animate-spin" />}
                  {paymentMethod === 'safepay' ? 'Continue to Safepay' : 'Submit Proof'}
                </button>
              </div>
            </form>
          </div>
        )}

        <LaunchRoundModal
          open={launchModalOpen}
          startups={[startup]}
          initialStartupId={startup.id}
          lockStartup
          onClose={() => setLaunchModalOpen(false)}
          onSubmit={(input) => {
            const created = createFundingRound(input);
            if (created) {
              setInvestSuccessMsg(`Funding round "${created.title}" is now live.`);
            }
          }}
        />
      </div>
    );
  }

  // Marketplace List View
  const filtered = approvedStartups.filter((s) => {
    const matchesIndustry = industryFilter === 'All' || s.industry === industryFilter;
    const matchesQuery =
      !query.trim() ||
      s.name.toLowerCase().includes(query.toLowerCase()) ||
      s.description.toLowerCase().includes(query.toLowerCase()) ||
      s.startupNumber.toLowerCase().includes(query.toLowerCase());
    return matchesIndustry && matchesQuery;
  });

  return (
    <div className="space-y-6">
      <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
        <div>
          <h1 className="text-2xl font-extrabold tracking-tight text-[#0F172A]">
            Startup Funding Marketplace
          </h1>
          <p className="mt-1 text-sm text-[#64748B]">
            Explore admin-vetted ventures with active rounds and Sepolia audit receipts.
          </p>
        </div>

        <div className="relative w-full sm:w-72">
          <Search className="absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-[#94A3B8]" />
          <input
            type="text"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search name, FDR ID, sector..."
            className="w-full rounded-xl border border-[#E2E8F0] bg-white py-2.5 pr-3.5 pl-10 text-xs text-[#0F172A] focus:border-[#1A73E8] focus:outline-none"
          />
        </div>
      </div>

      <div className="flex flex-wrap gap-2">
        {industries.map((ind) => (
          <button
            key={ind}
            type="button"
            onClick={() => setIndustryFilter(ind)}
            className={`rounded-full border px-3.5 py-1.5 text-xs font-semibold transition ${
              industryFilter === ind
                ? 'border-[#1A73E8] bg-[#E8F0FE] text-[#1A73E8]'
                : 'border-[#E2E8F0] bg-white text-[#475569] hover:border-[#CBD5E1]'
            }`}
          >
            {ind}
          </button>
        ))}
      </div>

      <div className="grid gap-6 md:grid-cols-2 lg:grid-cols-3">
        {filtered.map((startup) => {
          const activeRound = rounds.find((r) => r.startupId === startup.id && isRoundOpen(r));
          return (
            <StartupCard
              key={startup.id}
              startup={startup}
              activeRound={activeRound}
              onClick={() => navigate(`/startups/${startup.id}`)}
              action={
                activeRound ? (
                  <button
                    type="button"
                    onClick={() => navigate(`/startups/${startup.id}?invest=${activeRound.id}`)}
                    className="inline-flex min-h-[38px] w-full items-center justify-center gap-1.5 rounded-xl bg-[#1A1A1A] px-4 py-2 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                  >
                    Invest Now
                  </button>
                ) : undefined
              }
            />
          );
        })}
      </div>
    </div>
  );
};
