import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Briefcase,
  CheckCircle2,
  Coins,
  Eye,
  Plus,
  Rocket,
  StopCircle,
  TrendingUp,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import {
  calculateProfitDistribution,
  calculateRoundProgress,
  formatCurrency,
  isRoundOpen,
} from '../utils/calculators';
import { LaunchRoundModal } from '../components/LaunchRoundModal';

export const FounderDashboard: React.FC = () => {
  const {
    currentUser,
    startups,
    rounds,
    investments,
    createFundingRound,
    closeFundingRound,
    initiateProfitDistribution,
  } = useApp();
  const navigate = useNavigate();

  // Launch Round Modal
  const [roundModalOpen, setRoundModalOpen] = useState(false);
  const [roundStartupId, setRoundStartupId] = useState<string | undefined>(undefined);
  const [roundStartupLocked, setRoundStartupLocked] = useState(false);
  const [confirmCloseRoundId, setConfirmCloseRoundId] = useState<string | null>(null);
  const [roundBanner, setRoundBanner] = useState<string | null>(null);

  // Profit Distribution state
  const [selectedDistRoundId, setSelectedDistRoundId] = useState('');
  const [profitPoolInput, setProfitPoolInput] = useState('15000');
  const [distMessage, setDistMessage] = useState<string | null>(null);

  if (!currentUser) return null;

  const myStartups = startups.filter((s) => s.founderId === currentUser.uid);
  const approvedStartups = myStartups.filter((s) => s.status === 'approved');
  const isVerifiedFounder =
    currentUser.role === 'entrepreneur' && currentUser.isVerified;
  const myRounds = rounds.filter((r) => r.founderId === currentUser.uid);
  const activeRound =
    myRounds.find(isRoundOpen) ?? myRounds[0] ?? null;

  const totalRaised = myRounds.reduce((sum, r) => sum + r.raisedAmount, 0);
  const approvalRate =
    myStartups.length > 0 ? Math.round((approvedStartups.length / myStartups.length) * 100) : 0;

  const eligibleDistRounds = myRounds.filter((r) => r.raisedAmount > 0);
  const activeDistRound =
    eligibleDistRounds.find((r) => r.id === selectedDistRoundId) ??
    eligibleDistRounds[0] ??
    null;

  const distRoundInvs = activeDistRound
    ? investments.filter((i) => i.roundId === activeDistRound.id)
    : [];
  const profitPoolNum = Number(profitPoolInput) || 0;
  const distPreview = activeDistRound
    ? calculateProfitDistribution(distRoundInvs, activeDistRound.raisedAmount, profitPoolNum)
    : null;

  const openLaunchRoundModal = (startupId?: string, lock = false) => {
    setRoundStartupId(startupId ?? approvedStartups[0]?.id);
    setRoundStartupLocked(lock);
    setRoundModalOpen(true);
  };

  const handleDeclareProfit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!activeDistRound || profitPoolNum <= 0) return;
    const ok = initiateProfitDistribution(activeDistRound.id, profitPoolNum);
    if (ok) {
      setDistMessage(
        `Profit pool of ${formatCurrency(profitPoolNum)} declared for ${activeDistRound.startupName}. Investors can now claim payouts.`,
      );
    } else {
      setDistMessage('No eligible approved investments without pending claims found for this round.');
    }
  };

  return (
    <div className="space-y-7">
      {/* Header */}
      <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
        <div>
          <h1 className="text-2xl font-extrabold tracking-tight text-[#0F172A]">
            Founder Dashboard
          </h1>
          <p className="mt-1 text-sm text-[#64748B]">
            Welcome, {currentUser.displayName.split(' ')[0]} — manage startup verification,
            funding rounds, and profit distributions.
          </p>
        </div>

        <div className="flex flex-wrap gap-2.5">
          <button
            type="button"
            onClick={() => navigate('/startups/create')}
            className="inline-flex items-center gap-1.5 rounded-[10px] border border-[#E2E8F0] bg-white px-4 py-2.5 text-xs font-bold text-[#0F172A] transition hover:border-[#1A73E8]"
          >
            <Plus className="h-4 w-4 text-[#1A73E8]" />
            Create Startup
          </button>
          <button
            type="button"
            disabled={!isVerifiedFounder || approvedStartups.length === 0}
            title={
              !isVerifiedFounder
                ? 'Complete KYC verification to open a funding round'
                : approvedStartups.length === 0
                  ? 'Requires at least one approved startup'
                  : 'Open Funding Round'
            }
            onClick={() => openLaunchRoundModal()}
            className="inline-flex min-h-[42px] items-center gap-1.5 rounded-xl bg-[#1A1A1A] px-4 py-2 text-xs font-semibold text-white shadow-xs transition hover:bg-[#2E2E2E] disabled:opacity-50"
          >
            <Rocket className="h-4 w-4" />
            Open Funding Round
          </button>
        </div>
      </div>

      {!isVerifiedFounder && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-amber-200 bg-amber-50/90 px-4 py-3 text-xs font-semibold text-amber-900">
          <span>
            Only KYC-verified founders can launch funding rounds. Complete verification in your
            profile to unlock round launches.
          </span>
          <button
            type="button"
            onClick={() => navigate('/profile')}
            className="rounded-lg bg-[#1A1A1A] px-3 py-1.5 text-[11px] font-semibold text-white"
          >
            Verify Identity
          </button>
        </div>
      )}

      {roundBanner && (
        <div className="flex items-center justify-between gap-2 rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
          <div className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4 shrink-0" />
            <span>{roundBanner}</span>
          </div>
          <button
            type="button"
            onClick={() => setRoundBanner(null)}
            className="text-[11px] font-bold underline"
          >
            Dismiss
          </button>
        </div>
      )}

      {/* KPI Strip */}
      <div className="grid gap-4 sm:grid-cols-3">
        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="flex items-center gap-2 text-xs font-semibold text-[#64748B]">
            <TrendingUp className="h-4 w-4 text-[#1A73E8]" />
            <span>Total Capital Raised</span>
          </div>
          <div className="font-mono-num mt-2 text-2xl font-extrabold text-[#0F172A]">
            {formatCurrency(totalRaised)}
          </div>
        </div>

        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="flex items-center gap-2 text-xs font-semibold text-[#64748B]">
            <Briefcase className="h-4 w-4 text-[#00C896]" />
            <span>My Startups</span>
          </div>
          <div className="font-mono-num mt-2 text-2xl font-extrabold text-[#0F172A]">
            {myStartups.length}{' '}
            <span className="text-xs font-semibold text-[#16A34A]">
              ({approvedStartups.length} approved)
            </span>
          </div>
        </div>

        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="flex items-center gap-2 text-xs font-semibold text-[#64748B]">
            <CheckCircle2 className="h-4 w-4 text-purple-600" />
            <span>Approval Rate</span>
          </div>
          <div className="font-mono-num mt-2 text-2xl font-extrabold text-[#0F172A]">
            {approvalRate}%
          </div>
        </div>
      </div>

      {/* Active Progress + My Startups Activity */}
      <div className="grid gap-5 lg:grid-cols-12">
        <div className="rounded-[20px] border border-white/80 bg-white/85 p-6 shadow-xs backdrop-blur-xl lg:col-span-5">
          <div className="flex items-center justify-between gap-2">
            <span className="text-[11px] font-bold tracking-wider text-[#64748B] uppercase">
              Current Funding Progress
            </span>
            {activeRound && isRoundOpen(activeRound) && (
              <span className="rounded-full bg-[#EFF6FF] px-2.5 py-0.5 text-[10px] font-bold text-[#1D4ED8] uppercase">
                Live Round
              </span>
            )}
          </div>
          {activeRound ? (
            <div className="mt-3">
              <h3 className="text-lg font-extrabold text-[#1A1A1A]">
                {activeRound.startupName}
              </h3>
              <p className="text-xs text-[#64748B]">{activeRound.title}</p>
              <div className="mt-5 flex items-baseline justify-between">
                <span className="font-mono-num text-2xl font-extrabold text-[#1A1A1A]">
                  {formatCurrency(activeRound.raisedAmount)}
                </span>
                <span className="font-mono-num text-xs text-[#64748B]">
                  Target {formatCurrency(activeRound.targetAmount)}
                </span>
              </div>
              <div className="mt-2.5 h-2.5 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                <div
                  className="h-full rounded-full bg-gradient-to-r from-[#3B82F6] to-[#00C896]"
                  style={{ width: `${calculateRoundProgress(activeRound)}%` }}
                />
              </div>
              <div className="mt-3 flex items-center justify-between text-xs text-[#64748B]">
                <span>{activeRound.investorCount} participating investors</span>
                <span>{activeRound.equityOffered ?? '—'}% equity</span>
              </div>
              <div className="mt-5 flex flex-wrap gap-2">
                <button
                  type="button"
                  onClick={() => navigate(`/startups/${activeRound.startupId}`)}
                  className="inline-flex min-h-[38px] flex-1 items-center justify-center gap-1.5 rounded-xl bg-[#1A1A1A] px-3 py-1.5 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                >
                  <Eye className="h-3.5 w-3.5" />
                  View Active Round
                </button>
                {isRoundOpen(activeRound) && (
                  <button
                    type="button"
                    onClick={() =>
                      navigate(`/startups/${activeRound.startupId}?invest=${activeRound.id}`)
                    }
                    className="inline-flex min-h-[38px] items-center justify-center gap-1.5 rounded-xl border border-[#BFDBFE] bg-[#EFF6FF] px-3 py-1.5 text-xs font-semibold text-[#1D4ED8] transition hover:bg-[#DBEAFE]"
                  >
                    Preview Investor View
                  </button>
                )}
                {isRoundOpen(activeRound) &&
                  (confirmCloseRoundId === activeRound.id ? (
                    <div className="flex items-center gap-1.5">
                      <button
                        type="button"
                        onClick={() => {
                          closeFundingRound(activeRound.id);
                          setConfirmCloseRoundId(null);
                          setRoundBanner(`Closed "${activeRound.title}" for ${activeRound.startupName}.`);
                        }}
                        className="min-h-[38px] rounded-xl bg-[#DC2626] px-3 py-1.5 text-xs font-bold text-white"
                      >
                        Confirm Close
                      </button>
                      <button
                        type="button"
                        onClick={() => setConfirmCloseRoundId(null)}
                        className="min-h-[38px] rounded-xl border border-[#E2E8F0] bg-white px-3 py-1.5 text-xs font-semibold text-[#475569]"
                      >
                        Cancel
                      </button>
                    </div>
                  ) : (
                    <button
                      type="button"
                      onClick={() => setConfirmCloseRoundId(activeRound.id)}
                      className="inline-flex min-h-[38px] items-center justify-center gap-1.5 rounded-xl border border-[#EF4444]/30 bg-[#FEF2F2] px-3.5 py-1.5 text-xs font-bold text-[#DC2626] transition hover:bg-[#FEE2E2]"
                    >
                      <StopCircle className="h-3.5 w-3.5" />
                      Close Round
                    </button>
                  ))}
              </div>
            </div>
          ) : (
            <div className="mt-4 space-y-4">
              <p className="text-sm text-[#64748B]">
                Launch a funding round on an approved startup to track real-time investor capital.
              </p>
              {isVerifiedFounder && approvedStartups.length > 0 && (
                <button
                  type="button"
                  onClick={() => openLaunchRoundModal()}
                  className="inline-flex min-h-[42px] items-center gap-1.5 rounded-xl bg-[#1A1A1A] px-4 py-2 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                >
                  <Rocket className="h-4 w-4" />
                  Open Funding Round
                </button>
              )}
            </div>
          )}
        </div>

        <div className="rounded-[20px] border border-white/80 bg-white/85 p-6 shadow-xs backdrop-blur-xl lg:col-span-7">
          <div className="mb-4 flex items-center justify-between">
            <h2 className="text-base font-extrabold text-[#1A1A1A]">Startup Portfolio</h2>
            <button
              type="button"
              onClick={() => navigate('/my-startups')}
              className="text-xs font-bold text-[#3B82F6] hover:underline"
            >
              Manage All →
            </button>
          </div>
          <div className="space-y-3.5">
            {myStartups.map((s) => {
              const sRounds = myRounds.filter((r) => r.startupId === s.id);
              const liveRound = sRounds.find(isRoundOpen) ?? null;
              const isApproved = s.status === 'approved';
              const pct = liveRound ? calculateRoundProgress(liveRound) : 0;

              return (
                <div
                  key={s.id}
                  className="rounded-2xl border border-[#E2E8F0] bg-[#F8FAFC]/85 p-4 transition hover:border-[#CBD5E1] hover:bg-white"
                >
                  <div className="flex flex-wrap items-start justify-between gap-3">
                    <button
                      type="button"
                      onClick={() => navigate(`/startups/${s.id}`)}
                      className="text-left"
                    >
                      <div className="flex flex-wrap items-center gap-2">
                        <span className="text-sm font-bold text-[#1A1A1A] hover:underline">
                          {s.name}
                        </span>
                        <span className="font-mono-num rounded bg-[#E8F0FE] px-1.5 py-0.5 text-[10px] font-bold text-[#1A73E8]">
                          {s.startupNumber}
                        </span>
                      </div>
                      <div className="mt-0.5 text-xs text-[#64748B]">
                        {s.industry} • {s.currentStage} • Target {formatCurrency(s.targetAmount)} •{' '}
                        {s.equityOffered}% equity
                      </div>
                    </button>

                    <div className="flex flex-wrap items-center gap-2">
                      <span
                        className={`rounded-full px-2.5 py-1 text-[11px] font-bold capitalize ${
                          s.status === 'approved'
                            ? 'bg-[#DCFCE7] text-[#15803D]'
                            : s.status === 'rejected'
                              ? 'bg-[#FEF2F2] text-[#DC2626]'
                              : s.status === 'suspended'
                                ? 'bg-[#FEF3C7] text-[#B45309]'
                                : 'bg-[#FFF8E1] text-[#D97706]'
                        }`}
                      >
                        {s.status.replace('_', ' ')}
                      </span>
                      {isApproved && !liveRound && isVerifiedFounder && (
                        <button
                          type="button"
                          onClick={() => openLaunchRoundModal(s.id, true)}
                          className="inline-flex min-h-[36px] items-center gap-1.5 rounded-xl bg-[#1A1A1A] px-3.5 py-1.5 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                        >
                          <Rocket className="h-3.5 w-3.5" />
                          Open Funding Round
                        </button>
                      )}
                      {isApproved && !liveRound && !isVerifiedFounder && (
                        <button
                          type="button"
                          onClick={() => navigate('/profile')}
                          className="inline-flex min-h-[34px] items-center gap-1.5 rounded-xl border border-amber-300 bg-amber-50 px-3 py-1 text-[11px] font-semibold text-amber-800 hover:bg-amber-100"
                        >
                          Verify KYC to Open Round
                        </button>
                      )}
                    </div>
                  </div>

                  {/* Live Round Embedded Card */}
                  {liveRound && (
                    <div className="mt-3.5 rounded-xl border border-[#DBEAFE] bg-white p-3.5">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div className="flex items-center gap-2">
                          <span className="rounded-full bg-[#EFF6FF] px-2 py-0.5 text-[10px] font-bold text-[#1D4ED8] uppercase">
                            Live Round
                          </span>
                          <span className="text-xs font-bold text-[#1A1A1A]">
                            {liveRound.title}
                          </span>
                        </div>
                        <span className="font-mono-num text-xs font-bold text-[#1A1A1A]">
                          {formatCurrency(liveRound.raisedAmount)}{' '}
                          <span className="font-normal text-[#64748B]">
                            / {formatCurrency(liveRound.targetAmount)} ({pct.toFixed(0)}%)
                          </span>
                        </span>
                      </div>

                      <div className="mt-2 h-2 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                        <div
                          className="h-full rounded-full bg-gradient-to-r from-[#3B82F6] to-[#00C896]"
                          style={{ width: `${pct}%` }}
                        />
                      </div>

                      <div className="mt-3 flex flex-wrap items-center justify-between gap-2">
                        <span className="text-[11px] font-medium text-[#64748B]">
                          {liveRound.investorCount} investors •{' '}
                          {liveRound.equityOffered ?? s.equityOffered}% equity
                        </span>
                        <div className="flex flex-wrap items-center gap-2">
                          <button
                            type="button"
                            onClick={() => navigate(`/startups/${s.id}`)}
                            className="inline-flex min-h-[32px] items-center gap-1 rounded-lg bg-[#1A1A1A] px-2.5 py-1 text-[11px] font-semibold text-white hover:bg-[#2E2E2E]"
                          >
                            <Eye className="h-3 w-3" />
                            View Active Round
                          </button>
                          <button
                            type="button"
                            onClick={() => navigate(`/startups/${s.id}?invest=${liveRound.id}`)}
                            className="inline-flex min-h-[32px] items-center gap-1 rounded-lg border border-[#BFDBFE] bg-[#EFF6FF] px-2.5 py-1 text-[11px] font-semibold text-[#1D4ED8] hover:bg-[#DBEAFE]"
                          >
                            Preview Investor View
                          </button>
                          {confirmCloseRoundId === liveRound.id ? (
                            <>
                              <button
                                type="button"
                                onClick={() => {
                                  closeFundingRound(liveRound.id);
                                  setConfirmCloseRoundId(null);
                                  setRoundBanner(`Closed "${liveRound.title}" for ${s.name}.`);
                                }}
                                className="min-h-[32px] rounded-lg bg-[#DC2626] px-2.5 py-1 text-[11px] font-bold text-white"
                              >
                                Confirm
                              </button>
                              <button
                                type="button"
                                onClick={() => setConfirmCloseRoundId(null)}
                                className="min-h-[32px] rounded-lg border border-[#E2E8F0] bg-white px-2 py-1 text-[11px] font-semibold text-[#475569]"
                              >
                                Cancel
                              </button>
                            </>
                          ) : (
                            <button
                              type="button"
                              onClick={() => setConfirmCloseRoundId(liveRound.id)}
                              className="inline-flex min-h-[32px] items-center gap-1 rounded-lg border border-[#EF4444]/30 bg-[#FEF2F2] px-2.5 py-1 text-[11px] font-bold text-[#DC2626] hover:bg-[#FEE2E2]"
                            >
                              <StopCircle className="h-3 w-3" />
                              Close Round
                            </button>
                          )}
                        </div>
                      </div>
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      </div>

      {/* Profit Distribution Panel */}
      <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
        <div className="flex items-center gap-2.5">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#E6FBF5] text-[#00A87E]">
            <Coins className="h-5 w-5" />
          </div>
          <div>
            <h2 className="text-base font-extrabold text-[#0F172A]">
              Profit Vault Distribution
            </h2>
            <p className="text-xs text-[#64748B]">
              Calculate pro-rata investor returns and open payout claims backed by ProfitVault
            </p>
          </div>
        </div>

        {distMessage && (
          <div className="mt-4 rounded-xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
            {distMessage}
          </div>
        )}

        {eligibleDistRounds.length === 0 ? (
          <p className="mt-4 text-xs text-[#64748B]">
            Once a funding round has confirmed investments, you can declare profit distributions
            here.
          </p>
        ) : (
          <form onSubmit={handleDeclareProfit} className="mt-5 grid gap-5 lg:grid-cols-12">
            <div className="space-y-3.5 lg:col-span-5">
              <div>
                <label className="mb-1 block text-xs font-semibold text-[#475569]">
                  Select Funded Round
                </label>
                <select
                  value={activeDistRound?.id ?? ''}
                  onChange={(e) => setSelectedDistRoundId(e.target.value)}
                  className="w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2.5 text-xs font-semibold text-[#0F172A]"
                >
                  {eligibleDistRounds.map((r) => (
                    <option key={r.id} value={r.id}>
                      {r.startupName} — {r.title} ({formatCurrency(r.raisedAmount)})
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold text-[#475569]">
                  Profit Pool Amount (USD)
                </label>
                <input
                  type="number"
                  min={100}
                  step={100}
                  value={profitPoolInput}
                  onChange={(e) => setProfitPoolInput(e.target.value)}
                  className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm font-bold text-[#0F172A]"
                />
              </div>
              <button
                type="submit"
                disabled={!distPreview || distPreview.allocations.length === 0}
                className="w-full rounded-[10px] bg-[#00C896] py-2.5 text-xs font-bold text-white transition hover:bg-[#00A87E] disabled:opacity-50"
              >
                Declare Profit Distribution
              </button>
            </div>

            <div className="rounded-2xl border border-[#E2E8F0] bg-[#F8FAFC] p-4 lg:col-span-7">
              <div className="mb-2.5 text-xs font-bold text-[#0F172A]">
                Pro-Rata Allocation Preview
              </div>
              {distPreview && distPreview.allocations.length > 0 ? (
                <div className="space-y-2">
                  {distPreview.allocations.map((a) => (
                    <div
                      key={a.investmentId}
                      className="flex items-center justify-between rounded-xl bg-white px-3.5 py-2.5 text-xs"
                    >
                      <div>
                        <span className="font-bold text-[#0F172A]">{a.investorName}</span>
                        <span className="ml-2 text-[#64748B]">
                          ({a.ownershipPercent.toFixed(2)}% / {a.ownershipBasisPoints} bps)
                        </span>
                      </div>
                      <span className="font-mono-num font-extrabold text-[#16A34A]">
                        +{formatCurrency(a.profitAmountUsd)}
                      </span>
                    </div>
                  ))}
                </div>
              ) : (
                <p className="text-xs text-[#64748B]">
                  No eligible investments awaiting profit declaration in this round.
                </p>
              )}
            </div>
          </form>
        )}
      </section>

      <LaunchRoundModal
        open={roundModalOpen}
        startups={approvedStartups}
        initialStartupId={roundStartupId}
        lockStartup={roundStartupLocked}
        onClose={() => setRoundModalOpen(false)}
        onSubmit={(input) => {
          const created = createFundingRound(input);
          if (created) {
            setRoundBanner(`Funding round "${created.title}" is now live for ${created.startupName}.`);
          }
        }}
      />
    </div>
  );
};
