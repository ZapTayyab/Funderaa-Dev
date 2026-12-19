import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Briefcase,
  CheckCircle2,
  Coins,
  Plus,
  Rocket,
  TrendingUp,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import {
  calculateProfitDistribution,
  calculateRoundProgress,
  formatCurrency,
  isRoundOpen,
} from '../utils/calculators';

export const FounderDashboard: React.FC = () => {
  const {
    currentUser,
    startups,
    rounds,
    investments,
    createFundingRound,
    initiateProfitDistribution,
  } = useApp();
  const navigate = useNavigate();

  // Launch Round Modal
  const [roundModalOpen, setRoundModalOpen] = useState(false);
  const [roundStartupId, setRoundStartupId] = useState('');
  const [roundTitle, setRoundTitle] = useState('Seed Extension Round');
  const [roundTarget, setRoundTarget] = useState('150000');
  const [roundMin, setRoundMin] = useState('1000');
  const [roundDays, setRoundDays] = useState('45');

  // Profit Distribution state
  const [selectedDistRoundId, setSelectedDistRoundId] = useState('');
  const [profitPoolInput, setProfitPoolInput] = useState('15000');
  const [distMessage, setDistMessage] = useState<string | null>(null);

  if (!currentUser) return null;

  const myStartups = startups.filter((s) => s.founderId === currentUser.uid);
  const approvedStartups = myStartups.filter((s) => s.status === 'approved');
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

  const handleLaunchRound = (e: React.FormEvent) => {
    e.preventDefault();
    const targetId = roundStartupId || approvedStartups[0]?.id;
    if (!targetId) return;
    createFundingRound({
      startupId: targetId,
      title: roundTitle.trim(),
      targetAmount: Number(roundTarget) || 100000,
      minInvestment: Number(roundMin) || 500,
      deadlineDays: Number(roundDays) || 30,
    });
    setRoundModalOpen(false);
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
            disabled={approvedStartups.length === 0}
            onClick={() => {
              setRoundStartupId(approvedStartups[0]?.id ?? '');
              setRoundModalOpen(true);
            }}
            className="inline-flex items-center gap-1.5 rounded-[10px] bg-[#1A73E8] px-4 py-2.5 text-xs font-bold text-white transition hover:bg-[#1557B0] disabled:opacity-50"
          >
            <Rocket className="h-4 w-4" />
            Launch Funding Round
          </button>
        </div>
      </div>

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
        <div className="rounded-[20px] border border-[#E2E8F0] bg-white p-6 lg:col-span-5">
          <span className="text-[11px] font-bold tracking-wider text-[#64748B] uppercase">
            Current Funding Progress
          </span>
          {activeRound ? (
            <div className="mt-3">
              <h3 className="text-lg font-extrabold text-[#0F172A]">
                {activeRound.startupName}
              </h3>
              <p className="text-xs text-[#64748B]">{activeRound.title}</p>
              <div className="mt-5 flex items-baseline justify-between">
                <span className="font-mono-num text-2xl font-extrabold text-[#0F172A]">
                  {formatCurrency(activeRound.raisedAmount)}
                </span>
                <span className="font-mono-num text-xs text-[#64748B]">
                  Target {formatCurrency(activeRound.targetAmount)}
                </span>
              </div>
              <div className="mt-2.5 h-2.5 w-full overflow-hidden rounded-full bg-[#F1F5F9]">
                <div
                  className="h-full rounded-full bg-gradient-to-r from-[#1A73E8] to-[#00C896]"
                  style={{ width: `${calculateRoundProgress(activeRound)}%` }}
                />
              </div>
              <div className="mt-3 text-xs text-[#64748B]">
                {activeRound.investorCount} participating investors
              </div>
            </div>
          ) : (
            <p className="mt-3 text-sm text-[#64748B]">
              Launch a funding round on an approved startup to track real-time investor capital.
            </p>
          )}
        </div>

        <div className="rounded-[20px] border border-[#E2E8F0] bg-white p-6 lg:col-span-7">
          <div className="mb-4 flex items-center justify-between">
            <h2 className="text-base font-extrabold text-[#0F172A]">Startup Portfolio</h2>
            <button
              type="button"
              onClick={() => navigate('/my-startups')}
              className="text-xs font-bold text-[#1A73E8] hover:underline"
            >
              Manage All →
            </button>
          </div>
          <div className="space-y-3">
            {myStartups.map((s) => (
              <div
                key={s.id}
                onClick={() => navigate(`/startups/${s.id}`)}
                className="flex cursor-pointer items-center justify-between rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-3.5 transition hover:border-[#1A73E8] hover:bg-white"
              >
                <div>
                  <div className="flex items-center gap-2">
                    <span className="text-sm font-bold text-[#0F172A]">{s.name}</span>
                    <span className="rounded bg-[#E8F0FE] px-1.5 py-0.5 text-[10px] font-bold text-[#1A73E8]">
                      {s.startupNumber}
                    </span>
                  </div>
                  <div className="mt-0.5 text-xs text-[#64748B]">
                    {s.industry} • {s.currentStage} • Target {formatCurrency(s.targetAmount)}
                  </div>
                </div>
                <span
                  className={`rounded-full px-2.5 py-1 text-[11px] font-bold capitalize ${
                    s.status === 'approved'
                      ? 'bg-[#F0FDF4] text-[#16A34A]'
                      : s.status === 'rejected'
                        ? 'bg-[#FEF2F2] text-[#EF4444]'
                        : 'bg-[#FFF8E1] text-[#D97706]'
                  }`}
                >
                  {s.status.replace('_', ' ')}
                </span>
              </div>
            ))}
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

      {/* Launch Round Modal */}
      {roundModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-xs">
          <form
            onSubmit={handleLaunchRound}
            className="w-full max-w-md rounded-2xl bg-white p-6 shadow-2xl"
          >
            <h3 className="text-lg font-extrabold text-[#0F172A]">Launch Funding Round</h3>
            <p className="mt-1 text-xs text-[#64748B]">
              Create an open round for one of your admin-approved startups.
            </p>
            <div className="mt-4 space-y-3.5">
              <div>
                <label className="mb-1 block text-xs font-semibold text-[#475569]">Startup</label>
                <select
                  value={roundStartupId}
                  onChange={(e) => setRoundStartupId(e.target.value)}
                  className="w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs text-[#0F172A]"
                >
                  {approvedStartups.map((s) => (
                    <option key={s.id} value={s.id}>
                      {s.name} ({s.startupNumber})
                    </option>
                  ))}
                </select>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold text-[#475569]">
                  Round Title
                </label>
                <input
                  type="text"
                  required
                  value={roundTitle}
                  onChange={(e) => setRoundTitle(e.target.value)}
                  className="w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs text-[#0F172A]"
                />
              </div>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#475569]">
                    Target (USD)
                  </label>
                  <input
                    type="number"
                    required
                    min={1000}
                    value={roundTarget}
                    onChange={(e) => setRoundTarget(e.target.value)}
                    className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#475569]">
                    Min Ticket (USD)
                  </label>
                  <input
                    type="number"
                    required
                    min={100}
                    value={roundMin}
                    onChange={(e) => setRoundMin(e.target.value)}
                    className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs"
                  />
                </div>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold text-[#475569]">
                  Duration (Days)
                </label>
                <input
                  type="number"
                  required
                  min={7}
                  max={180}
                  value={roundDays}
                  onChange={(e) => setRoundDays(e.target.value)}
                  className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs"
                />
              </div>
            </div>
            <div className="mt-6 flex justify-end gap-2.5">
              <button
                type="button"
                onClick={() => setRoundModalOpen(false)}
                className="rounded-[10px] border border-[#E2E8F0] px-4 py-2 text-xs font-semibold text-[#475569]"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="rounded-[10px] bg-[#1A73E8] px-4 py-2 text-xs font-bold text-white"
              >
                Publish Round
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};
