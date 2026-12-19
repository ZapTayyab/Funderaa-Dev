import React, { useMemo, useState } from 'react';
import {
  BellRing,
  Building2,
  CheckCircle2,
  Coins,
  CreditCard,
  Mail,
  Megaphone,
  MessageSquare,
  ShieldAlert,
  ShieldCheck,
  UserCheck,
  XCircle,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import {
  calculateProfitDistribution,
  formatCurrency,
  isApprovedInvestment,
} from '../utils/calculators';
import { TxHashBadge } from '../components/TxHashBadge';

export const AdminDashboard: React.FC = () => {
  const {
    startups,
    rounds,
    investments,
    users,
    tickets,
    moderateStartup,
    reviewPaymentSubmission,
    reviewUserVerification,
    releaseStartupProfits,
    completeProfitPayout,
    respondToTicket,
    broadcastNotification,
  } = useApp();

  const [broadcastTitle, setBroadcastTitle] = useState('');
  const [broadcastBody, setBroadcastBody] = useState('');
  const [ticketReplies, setTicketReplies] = useState<Record<string, string>>({});
  const [payoutRefs, setPayoutRefs] = useState<Record<string, string>>({});

  // Profit Distributions Control state
  const approvedStartups = useMemo(
    () => startups.filter((s) => s.status === 'approved'),
    [startups],
  );
  const defaultStartup = useMemo(
    () =>
      approvedStartups.find((s) => (s.availableProfitPoolUsd ?? 0) > 0) ??
      approvedStartups[0] ??
      null,
    [approvedStartups],
  );
  const [selectedProfitStartupId, setSelectedProfitStartupId] = useState<string>(
    defaultStartup?.id ?? '',
  );
  const activeProfitStartup =
    approvedStartups.find((s) => s.id === selectedProfitStartupId) ?? defaultStartup;

  const [profitPoolDrafts, setProfitPoolDrafts] = useState<Record<string, string>>({});
  const [releaseBanner, setReleaseBanner] = useState<string | null>(null);

  const pendingStartups = startups.filter((s) => s.status === 'pending');
  const pendingVerifications = users.filter((u) => u.verificationStatus === 'pending');
  const pendingPayments = investments.filter((i) => i.paymentStatus === 'under_review');
  const pendingClaims = investments.filter((i) => i.distributionStatus === 'claim_requested');
  const releasedPayouts = investments.filter(
    (i) =>
      i.distributionStatus === 'released' || i.distributionStatus === 'recorded_on_chain',
  );
  const openTickets = tickets.filter((t) => t.status === 'open');

  const totalVolume = investments
    .filter((i) => i.paymentStatus === 'approved')
    .reduce((sum, i) => sum + i.amount, 0);

  const activeStartupRounds = activeProfitStartup
    ? rounds.filter((r) => r.startupId === activeProfitStartup.id)
    : [];
  const activeStartupInvs = activeProfitStartup
    ? investments.filter((i) => i.startupId === activeProfitStartup.id)
    : [];
  const activeStartupApprovedInvs = activeStartupInvs.filter(isApprovedInvestment);
  const activeStartupRaised = activeStartupRounds.reduce((sum, r) => sum + r.raisedAmount, 0);

  const currentProfitPoolStr = activeProfitStartup
    ? profitPoolDrafts[activeProfitStartup.id] ??
      String(
        (activeProfitStartup.availableProfitPoolUsd ?? 0) > 0
          ? activeProfitStartup.availableProfitPoolUsd
          : 10000,
      )
    : '0';
  const currentProfitPoolNum = Math.max(0, Number(currentProfitPoolStr) || 0);

  const profitPreview = activeProfitStartup
    ? calculateProfitDistribution(activeStartupInvs, activeStartupRaised, currentProfitPoolNum)
    : null;

  const handleSelectProfitStartup = (startupId: string) => {
    setSelectedProfitStartupId(startupId);
    setReleaseBanner(null);
  };

  const handleReleaseProfits = () => {
    if (!activeProfitStartup || currentProfitPoolNum <= 0) return;
    const res = releaseStartupProfits(activeProfitStartup.id, currentProfitPoolNum);
    if (res.ok) {
      const emailSummary =
        res.emails.length > 0 ? ` (${res.emails.join(', ')})` : '';
      setReleaseBanner(
        `Profits of ${formatCurrency(currentProfitPoolNum)} released for ${activeProfitStartup.name}. System notification, email alert${emailSummary}, and dashboard pop-up sent to ${res.notifiedCount} investor${res.notifiedCount === 1 ? '' : 's'}.`,
      );
    } else {
      setReleaseBanner(
        `No eligible confirmed investors without pending withdrawals in ${activeProfitStartup.name}.`,
      );
    }
  };

  const handleBroadcast = (e: React.FormEvent) => {
    e.preventDefault();
    if (!broadcastTitle.trim() || !broadcastBody.trim()) return;
    broadcastNotification(broadcastTitle.trim(), broadcastBody.trim());
    setBroadcastTitle('');
    setBroadcastBody('');
  };

  return (
    <div className="space-y-7">
      <div>
        <h1 className="text-2xl font-extrabold tracking-tight text-[#0F172A]">
          Admin Oversight &amp; Moderation
        </h1>
        <p className="mt-1 text-sm text-[#64748B]">
          Review pending startups, clear manual escrow payments, approve KYC documents, and
          execute profit payouts.
        </p>
      </div>

      {/* Platform Metrics Grid */}
      <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="text-xs font-semibold text-[#64748B]">Cleared Volume</div>
          <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#0F172A]">
            {formatCurrency(totalVolume)}
          </div>
        </div>
        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="text-xs font-semibold text-[#64748B]">Pending Startups</div>
          <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#D97706]">
            {pendingStartups.length}
          </div>
        </div>
        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="text-xs font-semibold text-[#64748B]">Withdrawal Requests</div>
          <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#00A87E]">
            {pendingClaims.length}
          </div>
        </div>
        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="text-xs font-semibold text-[#64748B]">Payments to Clear</div>
          <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#1A73E8]">
            {pendingPayments.length}
          </div>
        </div>
      </div>

      {/* Profit Distributions Control Center */}
      <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6 shadow-xs">
        <div className="flex flex-col justify-between gap-3 border-b border-[#E2E8F0] pb-4 sm:flex-row sm:items-center">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#E6FBF5] text-[#00A87E]">
              <Coins className="h-5 w-5" />
            </div>
            <div>
              <h2 className="text-base font-extrabold text-[#0F172A]">
                Profit Distributions Control Center
              </h2>
              <p className="text-xs text-[#64748B]">
                Select a startup with available profits and click Release Profits to notify
                investors and open withdrawals.
              </p>
            </div>
          </div>
          <span className="inline-flex items-center gap-1.5 rounded-full bg-[#F0FDF4] px-3 py-1 text-xs font-bold text-[#15803D]">
            <BellRing className="h-3.5 w-3.5" />
            Auto System + Email + Dashboard Pop-up
          </span>
        </div>

        {releaseBanner && (
          <div className="mt-4 flex items-start gap-2.5 rounded-xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
            <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0" />
            <span>{releaseBanner}</span>
          </div>
        )}

        <div className="mt-5 grid gap-5 lg:grid-cols-12">
          {/* Left: Startup Selector */}
          <div className="space-y-2.5 lg:col-span-5">
            <div className="text-xs font-bold tracking-wider text-[#64748B] uppercase">
              1. Click Startup ({approvedStartups.length})
            </div>
            {approvedStartups.map((s) => {
              const sInvs = investments.filter(
                (i) => i.startupId === s.id && isApprovedInvestment(i),
              );
              const isSelected = activeProfitStartup?.id === s.id;
              const hasAvailablePool = (s.availableProfitPoolUsd ?? 0) > 0;
              const activeDistCount = sInvs.filter(
                (i) =>
                  i.distributionStatus === 'profit_available' ||
                  i.distributionStatus === 'claim_requested',
              ).length;

              return (
                <button
                  key={s.id}
                  type="button"
                  onClick={() => handleSelectProfitStartup(s.id)}
                  className={`flex w-full items-center justify-between gap-3 rounded-2xl border p-4 text-left transition ${
                    isSelected
                      ? 'border-[#1A73E8] bg-[#EFF6FF]/60 shadow-xs'
                      : 'border-[#E2E8F0] bg-[#F8FAFC] hover:border-[#94A3B8] hover:bg-white'
                  }`}
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <Building2 className="h-4 w-4 shrink-0 text-[#1A73E8]" />
                      <span className="truncate text-sm font-extrabold text-[#0F172A]">
                        {s.name}
                      </span>
                    </div>
                    <div className="mt-1 text-[11px] text-[#64748B]">
                      {s.startupNumber} • {sInvs.length} confirmed investor
                      {sInvs.length === 1 ? '' : 's'}
                    </div>
                  </div>
                  <div className="shrink-0 text-right">
                    {hasAvailablePool ? (
                      <span className="inline-flex items-center rounded-full bg-[#DCFCE7] px-2.5 py-1 text-[11px] font-bold text-[#15803D]">
                        {formatCurrency(s.availableProfitPoolUsd ?? 0)} Ready
                      </span>
                    ) : activeDistCount > 0 ? (
                      <span className="inline-flex items-center rounded-full bg-[#FFF8E1] px-2.5 py-1 text-[11px] font-bold text-[#B45309]">
                        {activeDistCount} Open Claim{activeDistCount === 1 ? '' : 's'}
                      </span>
                    ) : (
                      <span className="inline-flex items-center rounded-full bg-[#F1F5F9] px-2.5 py-1 text-[11px] font-semibold text-[#64748B]">
                        Custom Pool
                      </span>
                    )}
                  </div>
                </button>
              );
            })}
          </div>

          {/* Right: Release Controls & Investor Share Preview */}
          <div className="rounded-2xl border border-[#E2E8F0] bg-[#F8FAFC] p-5 lg:col-span-7">
            {activeProfitStartup ? (
              <div className="space-y-4">
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div>
                    <div className="text-xs font-bold tracking-wider text-[#1A73E8] uppercase">
                      2. Release Profits for {activeProfitStartup.name}
                    </div>
                    <p className="mt-0.5 text-xs text-[#64748B]">
                      Total confirmed capital:{' '}
                      <strong className="font-mono-num text-[#0F172A]">
                        {formatCurrency(activeStartupRaised)}
                      </strong>{' '}
                      across {activeStartupApprovedInvs.length} investor stake
                      {activeStartupApprovedInvs.length === 1 ? '' : 's'}
                    </p>
                  </div>
                  {(activeProfitStartup.availableProfitPoolUsd ?? 0) > 0 && (
                    <span className="rounded-full bg-[#DCFCE7] px-3 py-1 text-xs font-bold text-[#15803D]">
                      Profits Available:{' '}
                      {formatCurrency(activeProfitStartup.availableProfitPoolUsd ?? 0)}
                    </span>
                  )}
                </div>

                {/* Profit Amount + Quick Presets + Release Button */}
                <div className="rounded-xl border border-[#E2E8F0] bg-white p-4">
                  <div className="flex flex-col gap-3 sm:flex-row sm:items-end">
                    <div className="flex-1">
                      <label className="mb-1 block text-xs font-semibold text-[#475569]">
                        Profit Pool to Release (USD)
                      </label>
                      <input
                        type="number"
                        min={100}
                        step={100}
                        value={currentProfitPoolStr}
                        onChange={(e) =>
                          setProfitPoolDrafts((prev) => ({
                            ...prev,
                            [activeProfitStartup.id]: e.target.value,
                          }))
                        }
                        className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2 text-sm font-bold text-[#0F172A] focus:border-[#1A73E8] focus:outline-none"
                      />
                    </div>
                    <button
                      type="button"
                      disabled={
                        !profitPreview ||
                        profitPreview.allocations.length === 0 ||
                        currentProfitPoolNum <= 0
                      }
                      onClick={handleReleaseProfits}
                      className="inline-flex shrink-0 items-center justify-center gap-2 rounded-[10px] bg-[#00C896] px-5 py-2.5 text-xs font-extrabold text-white shadow-xs transition hover:bg-[#00A87E] disabled:cursor-not-allowed disabled:opacity-50"
                    >
                      <Coins className="h-4 w-4" />
                      Release Profits
                    </button>
                  </div>
                  <div className="mt-2.5 flex flex-wrap gap-1.5">
                    {[5000, 10000, 18500, 25000].map((preset) => (
                      <button
                        key={preset}
                        type="button"
                        onClick={() =>
                          setProfitPoolDrafts((prev) => ({
                            ...prev,
                            [activeProfitStartup.id]: String(preset),
                          }))
                        }
                        className="rounded-md border border-[#E2E8F0] bg-[#F8FAFC] px-2.5 py-1 text-[11px] font-semibold text-[#475569] hover:border-[#1A73E8] hover:text-[#1A73E8]"
                      >
                        {formatCurrency(preset)}
                      </button>
                    ))}
                  </div>
                </div>

                {/* Live Pro-Rata Investor Breakdown */}
                <div>
                  <div className="mb-2 text-xs font-bold text-[#0F172A]">
                    Investor Pro-Rata Breakdown
                  </div>
                  {profitPreview && profitPreview.allocations.length > 0 ? (
                    <div className="space-y-2">
                      {profitPreview.allocations.map((a) => {
                        const invUser = users.find((u) => u.uid === a.investorId);
                        return (
                          <div
                            key={a.investmentId}
                            className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-[#E2E8F0] bg-white px-3.5 py-2.5 text-xs"
                          >
                            <div>
                              <div className="font-bold text-[#0F172A]">{a.investorName}</div>
                              <div className="flex items-center gap-1.5 text-[11px] text-[#64748B]">
                                <Mail className="h-3 w-3 text-[#1A73E8]" />
                                <span>{invUser?.email ?? 'investor@funderaa.com'}</span>
                                <span>•</span>
                                <span>
                                  {a.ownershipPercent.toFixed(2)}% stake (
                                  {formatCurrency(a.investmentAmountUsd)})
                                </span>
                              </div>
                            </div>
                            <span className="font-mono-num rounded-full bg-[#DCFCE7] px-2.5 py-1 font-extrabold text-[#15803D]">
                              +{formatCurrency(a.profitAmountUsd)}
                            </span>
                          </div>
                        );
                      })}
                    </div>
                  ) : (
                    <div className="rounded-xl border border-dashed border-[#CBD5E1] bg-white p-4 text-xs text-[#64748B]">
                      {activeStartupApprovedInvs.length === 0
                        ? 'This startup has no confirmed investments yet.'
                        : 'All confirmed investors in this startup already have an open profit alert or pending withdrawal request below.'}
                    </div>
                  )}
                </div>
              </div>
            ) : (
              <p className="text-xs text-[#64748B]">Select an approved startup to release profits.</p>
            )}
          </div>
        </div>
      </section>

      {/* 1. Startup Moderation Queue */}
      <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
        <div className="mb-4 flex items-center gap-2">
          <ShieldAlert className="h-5 w-5 text-[#D97706]" />
          <h2 className="text-base font-extrabold text-[#0F172A]">
            Pending Startup Moderation ({pendingStartups.length})
          </h2>
        </div>

        {pendingStartups.length === 0 ? (
          <p className="text-xs text-[#64748B]">All startup submissions have been moderated.</p>
        ) : (
          <div className="space-y-3">
            {pendingStartups.map((s) => (
              <div
                key={s.id}
                className="flex flex-col justify-between gap-4 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-4 sm:flex-row sm:items-center"
              >
                <div>
                  <div className="flex items-center gap-2">
                    <span className="font-bold text-[#0F172A]">{s.name}</span>
                    <span className="rounded bg-[#E8F0FE] px-2 py-0.5 text-[10px] font-bold text-[#1A73E8]">
                      {s.startupNumber}
                    </span>
                    <span className="text-xs text-[#64748B]">by {s.founderName}</span>
                  </div>
                  <p className="mt-1 text-xs text-[#475569]">{s.description}</p>
                  <div className="mt-1.5 text-[11px] font-semibold text-[#64748B]">
                    {s.industry} • Target {formatCurrency(s.targetAmount)} • Risk Score:{' '}
                    {s.riskScore}/100
                  </div>
                </div>
                <div className="flex shrink-0 gap-2">
                  <button
                    type="button"
                    onClick={() => moderateStartup(s.id, 'approved')}
                    className="inline-flex items-center gap-1 rounded-lg bg-[#16A34A] px-3 py-1.5 text-xs font-bold text-white"
                  >
                    <CheckCircle2 className="h-3.5 w-3.5" />
                    Approve
                  </button>
                  <button
                    type="button"
                    onClick={() => moderateStartup(s.id, 'rejected', 'Incomplete financials')}
                    className="inline-flex items-center gap-1 rounded-lg border border-[#EF4444]/40 bg-[#FEF2F2] px-3 py-1.5 text-xs font-bold text-[#EF4444]"
                  >
                    <XCircle className="h-3.5 w-3.5" />
                    Reject
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      {/* 2. Manual Payment Escrow Clearing */}
      <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
        <div className="mb-4 flex items-center gap-2">
          <CreditCard className="h-5 w-5 text-[#1A73E8]" />
          <h2 className="text-base font-extrabold text-[#0F172A]">
            Manual Escrow Payment Clearing ({pendingPayments.length})
          </h2>
        </div>

        {pendingPayments.length === 0 ? (
          <p className="text-xs text-[#64748B]">No manual payment submissions awaiting clearing.</p>
        ) : (
          <div className="space-y-3">
            {pendingPayments.map((inv) => (
              <div
                key={inv.id}
                className="flex flex-col justify-between gap-4 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-4 sm:flex-row sm:items-center"
              >
                <div>
                  <div className="text-sm font-bold text-[#0F172A]">
                    {inv.investorName} → {inv.startupName}
                  </div>
                  <div className="mt-0.5 text-xs text-[#64748B]">
                    Amount:{' '}
                    <strong className="font-mono-num text-[#0F172A]">
                      {formatCurrency(inv.amount)}
                    </strong>{' '}
                    • Method: {inv.paymentMethod.replace('_', ' ')} • Ref:{' '}
                    <span className="font-mono-num">{inv.paymentReference}</span>
                  </div>
                </div>
                <div className="flex gap-2">
                  <button
                    type="button"
                    onClick={() => reviewPaymentSubmission(inv.id, true)}
                    className="rounded-lg bg-[#1A73E8] px-3.5 py-1.5 text-xs font-bold text-white"
                  >
                    Confirm &amp; Mint Sepolia Tx
                  </button>
                  <button
                    type="button"
                    onClick={() => reviewPaymentSubmission(inv.id, false)}
                    className="rounded-lg border border-[#E2E8F0] bg-white px-3 py-1.5 text-xs font-bold text-[#EF4444]"
                  >
                    Decline
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>

      {/* 3. Withdrawal Requests Verification & Released Payouts */}
      <div className="grid gap-5 lg:grid-cols-2">
        <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <Coins className="h-5 w-5 text-[#00A87E]" />
              <h2 className="text-base font-extrabold text-[#0F172A]">
                Investor Withdrawal Requests ({pendingClaims.length})
              </h2>
            </div>
            {pendingClaims.length > 0 && (
              <span className="rounded-full bg-[#FFF8E1] px-2.5 py-0.5 text-[11px] font-bold text-[#B45309]">
                Needs Verification
              </span>
            )}
          </div>

          {pendingClaims.length === 0 ? (
            <p className="text-xs text-[#64748B]">
              No investor withdrawal requests awaiting verification.
            </p>
          ) : (
            <div className="space-y-3">
              {pendingClaims.map((inv) => {
                const invUser = users.find((u) => u.uid === inv.investorId);
                return (
                  <div
                    key={inv.id}
                    className="rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-4"
                  >
                    <div className="flex items-start justify-between gap-2 text-xs">
                      <div>
                        <span className="font-bold text-[#0F172A]">
                          {inv.investorName} • {inv.startupName}
                        </span>
                        {invUser?.email && (
                          <div className="text-[11px] text-[#64748B]">{invUser.email}</div>
                        )}
                      </div>
                      <span className="font-mono-num text-sm font-extrabold text-[#16A34A]">
                        {formatCurrency(inv.profitAmountUsd ?? 0)}
                      </span>
                    </div>

                    <div className="mt-2.5 rounded-lg border border-[#E2E8F0] bg-white p-2.5 text-[11px]">
                      <div className="font-bold text-[#475569]">Submitted Account Credentials</div>
                      <div className="mt-1 grid grid-cols-2 gap-x-3 gap-y-1 text-[#0F172A]">
                        <div>
                          <span className="text-[#64748B]">Method: </span>
                          <strong>{inv.investorPayoutDetails?.method}</strong>
                        </div>
                        {inv.investorPayoutDetails?.bankName && (
                          <div>
                            <span className="text-[#64748B]">Bank: </span>
                            <strong>{inv.investorPayoutDetails.bankName}</strong>
                          </div>
                        )}
                        <div>
                          <span className="text-[#64748B]">Title: </span>
                          <strong>{inv.investorPayoutDetails?.accountTitle}</strong>
                        </div>
                        <div className="font-mono-num">
                          <span className="font-sans text-[#64748B]">Account/IBAN: </span>
                          <strong>{inv.investorPayoutDetails?.accountNumber}</strong>
                        </div>
                      </div>
                    </div>

                    <div className="mt-3 flex gap-2">
                      <input
                        type="text"
                        placeholder="Transfer Ref (e.g. REL-2026-88)"
                        value={payoutRefs[inv.id] ?? ''}
                        onChange={(e) =>
                          setPayoutRefs((prev) => ({ ...prev, [inv.id]: e.target.value }))
                        }
                        className="font-mono-num flex-1 rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-xs"
                      />
                      <button
                        type="button"
                        onClick={() =>
                          completeProfitPayout(
                            inv.id,
                            payoutRefs[inv.id]?.trim() || `REL-${Date.now().toString().slice(-6)}`,
                          )
                        }
                        className="inline-flex items-center gap-1.5 rounded-lg bg-[#16A34A] px-3.5 py-1.5 text-xs font-bold text-white transition hover:bg-[#15803D]"
                      >
                        <ShieldCheck className="h-3.5 w-3.5" />
                        Verify &amp; Release Profit
                      </button>
                    </div>
                  </div>
                );
              })}
            </div>
          )}

          {releasedPayouts.length > 0 && (
            <div className="mt-5 border-t border-[#E2E8F0] pt-4">
              <div className="mb-2.5 text-xs font-bold text-[#0F172A]">
                Recently Released Profits ({releasedPayouts.length})
              </div>
              <div className="space-y-2.5">
                {releasedPayouts.map((inv) => (
                  <div
                    key={inv.id}
                    className="space-y-2 rounded-xl border border-[#86EFAC]/60 bg-[#F0FDF4]/60 p-3 text-xs"
                  >
                    <div className="flex items-center justify-between gap-2">
                      <div>
                        <span className="font-bold text-[#0F172A]">
                          {inv.investorName} — {inv.startupName}
                        </span>
                        <div className="text-[11px] text-[#475569]">
                          {inv.distributionPayoutMethod} • Ref: {inv.distributionPayoutReference}
                        </div>
                      </div>
                      <div className="flex items-center gap-2">
                        <span className="font-mono-num font-extrabold text-[#0F172A]">
                          {formatCurrency(inv.profitAmountUsd ?? 0)}
                        </span>
                        <span className="inline-flex items-center gap-1 rounded-full bg-[#DCFCE7] px-2.5 py-0.5 text-[11px] font-bold text-[#15803D]">
                          <CheckCircle2 className="h-3 w-3" />
                          Released
                        </span>
                      </div>
                    </div>
                    {inv.distributionTxHash && (
                      <TxHashBadge txHash={inv.distributionTxHash} compact />
                    )}
                  </div>
                ))}
              </div>
            </div>
          )}
        </section>

        {/* Identity KYC Queue */}
        <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center gap-2">
            <UserCheck className="h-5 w-5 text-purple-600" />
            <h2 className="text-base font-extrabold text-[#0F172A]">
              Identity Verification Queue ({pendingVerifications.length})
            </h2>
          </div>

          {pendingVerifications.length === 0 ? (
            <p className="text-xs text-[#64748B]">No KYC submissions pending review.</p>
          ) : (
            <div className="space-y-3">
              {pendingVerifications.map((u) => (
                <div
                  key={u.uid}
                  className="flex items-center justify-between gap-3 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-4"
                >
                  <div>
                    <div className="text-sm font-bold text-[#0F172A]">{u.displayName}</div>
                    <div className="text-xs text-[#64748B]">
                      {u.email} • {u.verificationIdType || 'ID Card'}
                    </div>
                    <div className="mt-1 text-[11px] text-[#475569]">
                      Docs: {u.verificationIdFrontName || 'front.jpg'},{' '}
                      {u.verificationIdBackName || 'back.jpg'},{' '}
                      {u.verificationSelfieName || 'selfie.jpg'}
                    </div>
                  </div>
                  <div className="flex gap-2">
                    <button
                      type="button"
                      onClick={() => reviewUserVerification(u.uid, true)}
                      className="rounded-lg bg-[#16A34A] px-3 py-1.5 text-xs font-bold text-white"
                    >
                      Verify
                    </button>
                    <button
                      type="button"
                      onClick={() => reviewUserVerification(u.uid, false, 'Blurry ID image')}
                      className="rounded-lg border border-[#E2E8F0] bg-white px-3 py-1.5 text-xs font-bold text-[#EF4444]"
                    >
                      Reject
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>
      </div>

      {/* 4. Support Tickets & Global Broadcast */}
      <div className="grid gap-5 lg:grid-cols-2">
        <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center gap-2">
            <MessageSquare className="h-5 w-5 text-[#1A73E8]" />
            <h2 className="text-base font-extrabold text-[#0F172A]">
              Open Support Tickets ({openTickets.length})
            </h2>
          </div>

          {openTickets.length === 0 ? (
            <p className="text-xs text-[#64748B]">No open support tickets.</p>
          ) : (
            <div className="space-y-3">
              {openTickets.map((t) => (
                <div
                  key={t.id}
                  className="rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-4"
                >
                  <div className="text-xs font-bold text-[#0F172A]">{t.subject}</div>
                  <div className="mt-0.5 text-[11px] text-[#64748B]">
                    From {t.userName} ({t.userEmail})
                  </div>
                  <p className="mt-2 text-xs text-[#334155]">{t.message}</p>
                  <div className="mt-3 flex gap-2">
                    <input
                      type="text"
                      placeholder="Write admin response..."
                      value={ticketReplies[t.id] ?? ''}
                      onChange={(e) =>
                        setTicketReplies((prev) => ({ ...prev, [t.id]: e.target.value }))
                      }
                      className="flex-1 rounded-lg border border-[#E2E8F0] bg-white px-3 py-1.5 text-xs"
                    />
                    <button
                      type="button"
                      onClick={() => {
                        const r = ticketReplies[t.id]?.trim();
                        if (r) respondToTicket(t.id, r);
                      }}
                      className="rounded-lg bg-[#1A73E8] px-3 py-1.5 text-xs font-bold text-white"
                    >
                      Send
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>

        <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center gap-2">
            <Megaphone className="h-5 w-5 text-[#D97706]" />
            <h2 className="text-base font-extrabold text-[#0F172A]">
              Global Platform Broadcast
            </h2>
          </div>
          <form onSubmit={handleBroadcast} className="space-y-3">
            <input
              type="text"
              value={broadcastTitle}
              onChange={(e) => setBroadcastTitle(e.target.value)}
              placeholder="Announcement title..."
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2 text-xs"
            />
            <textarea
              rows={3}
              value={broadcastBody}
              onChange={(e) => setBroadcastBody(e.target.value)}
              placeholder="Message to all investors and founders..."
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2 text-xs"
            />
            <button
              type="submit"
              className="rounded-[10px] bg-[#0B1120] px-4 py-2 text-xs font-bold text-white hover:bg-[#1E293B]"
            >
              Send Global Broadcast
            </button>
          </form>
        </section>
      </div>
    </div>
  );
};
