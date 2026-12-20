import React, { useEffect, useMemo, useState } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import {
  Archive,
  BellRing,
  Building2,
  Check,
  CheckCircle2,
  ClipboardCheck,
  Coins,
  CreditCard,
  ExternalLink,
  Eye,
  Mail,
  Megaphone,
  MessageSquare,
  PauseCircle,
  PlayCircle,
  Rocket,
  Send,
  ShieldAlert,
  ShieldCheck,
  StopCircle,
  Trash2,
  UserCheck,
  Users,
  X,
  XCircle,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import {
  calculateProfitDistribution,
  calculateRoundProgress,
  formatCurrency,
  isApprovedInvestment,
  isRoundOpen,
} from '../utils/calculators';
import { TxHashBadge } from '../components/TxHashBadge';
import { LaunchRoundModal } from '../components/LaunchRoundModal';

export interface AdminDashboardProps {
  mode?: 'overview' | 'moderation';
}

export const AdminDashboard: React.FC<AdminDashboardProps> = ({ mode = 'overview' }) => {
  const navigate = useNavigate();
  const location = useLocation();
  const isOverview = mode === 'overview';
  const isModeration = mode === 'moderation';
  const {
    startups,
    rounds,
    investments,
    users,
    tickets,
    moderateStartup,
    deleteStartup,
    createFundingRound,
    closeFundingRound,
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

  // Row inline confirmation & status notice
  const [confirmRemoveId, setConfirmRemoveId] = useState<string | null>(null);
  const [manageNotice, setManageNotice] = useState<string | null>(null);

  // Open Funding Round Modal state
  const [roundModalOpen, setRoundModalOpen] = useState(false);
  const [roundStartupId, setRoundStartupId] = useState<string | undefined>(undefined);
  const [roundStartupLocked, setRoundStartupLocked] = useState(false);

  // Profit Distributions Control state
  const approvedStartups = useMemo(
    () => startups.filter((s) => s.status === 'approved'),
    [startups],
  );
  const managedStartups = useMemo(
    () =>
      startups.filter(
        (s) =>
          s.status === 'approved' ||
          s.status === 'suspended' ||
          s.status === 'archived',
      ),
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

  const scrollToSection = (id: string) => {
    const el = document.getElementById(id);
    if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  const openLaunchRoundModal = (startupId?: string, lock = false) => {
    setRoundStartupId(startupId ?? approvedStartups[0]?.id);
    setRoundStartupLocked(lock);
    setRoundModalOpen(true);
  };

  useEffect(() => {
    if (!location.hash) return;
    const id = location.hash.replace('#', '');
    const timer = window.setTimeout(() => {
      const el = document.getElementById(id);
      if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }, 60);
    return () => window.clearTimeout(timer);
  }, [location.hash, mode]);

  return (
    <div className="space-y-7">
      <div className="flex flex-col justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold tracking-tight text-[#1A1A1A]">
            {isOverview ? 'Admin Dashboard' : 'Moderation Queues'}
          </h1>
          <p className="mt-1 text-sm text-[#64748B]">
            {isOverview
              ? 'Govern approved startups, launch funding rounds, distribute profits, and manage platform accounts.'
              : 'Clear pending startups, manual escrow payments, investor withdrawals, KYC checks, and support tickets.'}
          </p>
        </div>

        {/* Clear Top Quick Actions Strip (Overview) */}
        {isOverview ? (
          <div className="flex flex-wrap items-center gap-2.5 rounded-2xl border border-white/80 bg-white/85 p-3 shadow-xs backdrop-blur-xl">
            <span className="px-2 text-[11px] font-bold tracking-wider text-[#64748B] uppercase">
              Quick Actions
            </span>
            <button
              type="button"
              disabled={approvedStartups.length === 0}
              onClick={() => openLaunchRoundModal()}
              className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl bg-[#1A1A1A] px-3.5 py-2 text-xs font-semibold text-white shadow-xs transition hover:bg-[#2E2E2E] disabled:opacity-45"
            >
              <Rocket className="h-3.5 w-3.5" />
              Open Funding Round
            </button>
            <button
              type="button"
              onClick={() => navigate('/admin/approvals')}
              className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl border border-[#FDE68A] bg-[#FFFBEB] px-3.5 py-2 text-xs font-semibold text-[#B45309] transition hover:bg-[#FEF3C7]"
            >
              <ClipboardCheck className="h-3.5 w-3.5" />
              Startup Approvals
              {pendingStartups.length > 0 && (
                <span className="font-mono-num rounded-full bg-[#D97706] px-1.5 py-0.5 text-[10px] font-bold text-white">
                  {pendingStartups.length}
                </span>
              )}
            </button>
            <button
              type="button"
              onClick={() => navigate('/admin/queue#payments-queue')}
              className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl border border-[#BFDBFE] bg-[#EFF6FF] px-3.5 py-2 text-xs font-semibold text-[#1D4ED8] transition hover:bg-[#DBEAFE]"
            >
              <CreditCard className="h-3.5 w-3.5" />
              Review Payments
              {pendingPayments.length > 0 && (
                <span className="font-mono-num rounded-full bg-[#2563EB] px-1.5 py-0.5 text-[10px] font-bold text-white">
                  {pendingPayments.length}
                </span>
              )}
            </button>
            <button
              type="button"
              onClick={() => scrollToSection('users-directory')}
              className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl border border-purple-200 bg-purple-50 px-3.5 py-2 text-xs font-semibold text-purple-700 transition hover:bg-purple-100"
            >
              <Users className="h-3.5 w-3.5" />
              Manage Users
              {pendingVerifications.length > 0 && (
                <span className="font-mono-num rounded-full bg-purple-600 px-1.5 py-0.5 text-[10px] font-bold text-white">
                  {pendingVerifications.length}
                </span>
              )}
            </button>
            <button
              type="button"
              onClick={() => navigate('/blockchain-explorer')}
              className="inline-flex min-h-[38px] items-center gap-1.5 rounded-xl border border-[#E2E8F0] bg-white px-3.5 py-2 text-xs font-semibold text-[#1A1A1A] transition hover:border-[#1A1A1A]/30 hover:bg-[#F8FAFC]"
            >
              <ExternalLink className="h-3.5 w-3.5" />
              View Blockchain Explorer
            </button>
          </div>
        ) : (
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-5">
            <button
              type="button"
              onClick={() => scrollToSection('startup-moderation')}
              className="rounded-2xl border border-white/80 bg-white/85 p-4 text-left shadow-xs backdrop-blur-xl transition hover:border-[#D97706]/40 hover:bg-white"
            >
              <div className="text-[11px] font-semibold text-[#64748B]">Pending Startups</div>
              <div className="font-mono-num mt-1 text-2xl font-extrabold text-[#D97706]">
                {pendingStartups.length}
              </div>
            </button>
            <button
              type="button"
              onClick={() => scrollToSection('payments-queue')}
              className="rounded-2xl border border-white/80 bg-white/85 p-4 text-left shadow-xs backdrop-blur-xl transition hover:border-[#3B82F6]/40 hover:bg-white"
            >
              <div className="text-[11px] font-semibold text-[#64748B]">Escrow Payments</div>
              <div className="font-mono-num mt-1 text-2xl font-extrabold text-[#3B82F6]">
                {pendingPayments.length}
              </div>
            </button>
            <button
              type="button"
              onClick={() => scrollToSection('withdrawals-queue')}
              className="rounded-2xl border border-white/80 bg-white/85 p-4 text-left shadow-xs backdrop-blur-xl transition hover:border-[#00A87E]/40 hover:bg-white"
            >
              <div className="text-[11px] font-semibold text-[#64748B]">Withdrawals</div>
              <div className="font-mono-num mt-1 text-2xl font-extrabold text-[#00A87E]">
                {pendingClaims.length}
              </div>
            </button>
            <button
              type="button"
              onClick={() => scrollToSection('kyc-queue')}
              className="rounded-2xl border border-white/80 bg-white/85 p-4 text-left shadow-xs backdrop-blur-xl transition hover:border-purple-400/40 hover:bg-white"
            >
              <div className="text-[11px] font-semibold text-[#64748B]">Pending KYC</div>
              <div className="font-mono-num mt-1 text-2xl font-extrabold text-purple-600">
                {pendingVerifications.length}
              </div>
            </button>
            <button
              type="button"
              onClick={() => scrollToSection('tickets-queue')}
              className="rounded-2xl border border-white/80 bg-white/85 p-4 text-left shadow-xs backdrop-blur-xl transition hover:border-[#1A73E8]/40 hover:bg-white"
            >
              <div className="text-[11px] font-semibold text-[#64748B]">Open Tickets</div>
              <div className="font-mono-num mt-1 text-2xl font-extrabold text-[#1A1A1A]">
                {openTickets.length}
              </div>
            </button>
          </div>
        )}
      </div>

      {/* Platform Metrics Grid (Overview only) */}
      {isOverview && (
        <div className="grid grid-cols-2 gap-4 lg:grid-cols-4">
          <div className="rounded-2xl border border-white/80 bg-white/85 p-5 shadow-xs backdrop-blur-xl">
            <div className="text-xs font-semibold text-[#64748B]">Cleared Volume</div>
            <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#1A1A1A]">
              {formatCurrency(totalVolume)}
            </div>
          </div>
          <button
            type="button"
            onClick={() => navigate('/admin/approvals')}
            className="rounded-2xl border border-white/80 bg-white/85 p-5 text-left shadow-xs backdrop-blur-xl transition hover:border-[#D97706]/40 hover:bg-white"
          >
            <div className="text-xs font-semibold text-[#64748B]">Pending Startups</div>
            <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#D97706]">
              {pendingStartups.length}
            </div>
          </button>
          <button
            type="button"
            onClick={() => navigate('/admin/queue#withdrawals-queue')}
            className="rounded-2xl border border-white/80 bg-white/85 p-5 text-left shadow-xs backdrop-blur-xl transition hover:border-[#00A87E]/40 hover:bg-white"
          >
            <div className="text-xs font-semibold text-[#64748B]">Withdrawal Requests</div>
            <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#00A87E]">
              {pendingClaims.length}
            </div>
          </button>
          <button
            type="button"
            onClick={() => navigate('/admin/queue#payments-queue')}
            className="rounded-2xl border border-white/80 bg-white/85 p-5 text-left shadow-xs backdrop-blur-xl transition hover:border-[#3B82F6]/40 hover:bg-white"
          >
            <div className="text-xs font-semibold text-[#64748B]">Payments to Clear</div>
            <div className="font-mono-num mt-1.5 text-2xl font-extrabold text-[#3B82F6]">
              {pendingPayments.length}
            </div>
          </button>
        </div>
      )}

      {/* Approved / Active Startups Management Table */}
      {isOverview && (
      <section className="rounded-[20px] border border-white/80 bg-white/85 p-6 shadow-xs backdrop-blur-xl">
        <div className="flex flex-col justify-between gap-2 border-b border-[#E2E8F0]/80 pb-4 sm:flex-row sm:items-center">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#1A1A1A] text-white">
              <Building2 className="h-5 w-5" />
            </div>
            <div>
              <h2 className="text-base font-extrabold text-[#1A1A1A]">
                Approved / Active Startups ({managedStartups.length})
              </h2>
              <p className="text-xs text-[#64748B]">
                Manage live rounds, pause or suspend listings, and archive or remove startups.
              </p>
            </div>
          </div>
          {manageNotice && (
            <div className="flex items-center gap-2 rounded-xl border border-[#16A34A]/25 bg-[#F0FDF4] px-3 py-1.5 text-xs font-semibold text-[#15803D]">
              <CheckCircle2 className="h-3.5 w-3.5 shrink-0" />
              <span>{manageNotice}</span>
            </div>
          )}
        </div>

        {managedStartups.length === 0 ? (
          <p className="mt-4 text-xs text-[#64748B]">
            No approved startups yet. Approve a pending startup below to manage it here.
          </p>
        ) : (
          <div className="mt-4 overflow-x-auto">
            <table className="w-full min-w-[820px] border-collapse text-left text-xs">
              <thead>
                <tr className="border-b border-[#E2E8F0] text-[11px] font-bold tracking-wider text-[#64748B] uppercase">
                  <th className="py-3 pr-4">Startup</th>
                  <th className="py-3 pr-4">ID</th>
                  <th className="py-3 pr-4">Status</th>
                  <th className="py-3 pr-4">Round Status</th>
                  <th className="py-3 pr-4">Raised / Target</th>
                  <th className="py-3 pr-4">Investors</th>
                  <th className="py-3 text-right">Quick Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#E2E8F0]/70">
                {managedStartups.map((s) => {
                  const sRounds = rounds.filter((r) => r.startupId === s.id);
                  const liveRound = sRounds.find(isRoundOpen) ?? null;
                  const latestRound = liveRound ?? sRounds[0] ?? null;
                  const confirmedInvs = investments.filter(
                    (i) => i.startupId === s.id && isApprovedInvestment(i),
                  );
                  const uniqueInvestors = new Set(confirmedInvs.map((i) => i.investorId)).size;
                  const raised = latestRound?.raisedAmount ?? 0;
                  const target = latestRound?.targetAmount ?? s.targetAmount;
                  const pct = latestRound ? calculateRoundProgress(latestRound) : 0;
                  const isConfirmingRemove = confirmRemoveId === s.id;

                  return (
                    <tr key={s.id} className="transition hover:bg-[#F8FAFC]/80">
                      <td className="py-3.5 pr-4">
                        <div className="font-bold text-[#1A1A1A]">{s.name}</div>
                        <div className="mt-0.5 text-[11px] text-[#64748B]">
                          {s.industry} • {s.founderName}
                        </div>
                      </td>
                      <td className="py-3.5 pr-4">
                        <span className="font-mono-num rounded-md bg-[#F1F5F9] px-2 py-0.5 text-[11px] font-bold text-[#334155]">
                          {s.startupNumber}
                        </span>
                      </td>
                      <td className="py-3.5 pr-4">
                        <span
                          className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-bold capitalize ${
                            s.status === 'approved'
                              ? 'bg-[#DCFCE7] text-[#15803D]'
                              : s.status === 'suspended'
                                ? 'bg-[#FEF3C7] text-[#B45309]'
                                : 'bg-[#F1F5F9] text-[#64748B]'
                          }`}
                        >
                          {s.status}
                        </span>
                      </td>
                      <td className="py-3.5 pr-4">
                        {liveRound ? (
                          <span className="inline-flex items-center gap-1 rounded-full bg-[#EFF6FF] px-2.5 py-0.5 text-[11px] font-bold text-[#1D4ED8]">
                            Live
                          </span>
                        ) : latestRound ? (
                          <span className="inline-flex rounded-full bg-[#F1F5F9] px-2.5 py-0.5 text-[11px] font-semibold text-[#475569] capitalize">
                            {latestRound.status}
                          </span>
                        ) : (
                          <span className="text-[11px] text-[#94A3B8]">No Round</span>
                        )}
                      </td>
                      <td className="py-3.5 pr-4">
                        <div className="font-mono-num font-bold text-[#1A1A1A]">
                          {formatCurrency(raised)}{' '}
                          <span className="font-normal text-[#64748B]">
                            / {formatCurrency(target)}
                          </span>
                        </div>
                        {latestRound && (
                          <div className="mt-1 h-1.5 w-28 overflow-hidden rounded-full bg-[#E2E8F0]">
                            <div
                              className="h-full rounded-full bg-[#3B82F6]"
                              style={{ width: `${pct}%` }}
                            />
                          </div>
                        )}
                      </td>
                      <td className="font-mono-num py-3.5 pr-4 font-bold text-[#1A1A1A]">
                        {uniqueInvestors || latestRound?.investorCount || 0}
                      </td>
                      <td className="py-3.5 text-right">
                        {isConfirmingRemove ? (
                          <div className="inline-flex items-center gap-1.5">
                            <button
                              type="button"
                              onClick={() => {
                                deleteStartup(s.id, 'archive');
                                setConfirmRemoveId(null);
                                setManageNotice(`${s.name} archived and open rounds closed.`);
                              }}
                              title="Archive startup"
                              aria-label="Archive startup"
                              className="inline-flex items-center justify-center p-1 text-[#475569] transition hover:scale-110 hover:text-[#1E293B]"
                            >
                              <Archive className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                deleteStartup(s.id, 'delete');
                                setConfirmRemoveId(null);
                                setManageNotice(`${s.name} permanently deleted.`);
                              }}
                              title="Permanently delete startup"
                              aria-label="Permanently delete startup"
                              className="inline-flex items-center justify-center p-1 text-[#DC2626] transition hover:scale-110 hover:text-[#991B1B]"
                            >
                              <Trash2 className="h-4 w-4" />
                            </button>
                            <button
                              type="button"
                              onClick={() => setConfirmRemoveId(null)}
                              title="Cancel"
                              aria-label="Cancel"
                              className="inline-flex items-center justify-center p-1 text-[#64748B] transition hover:scale-110 hover:text-[#1A1A1A]"
                            >
                              <X className="h-4 w-4" />
                            </button>
                          </div>
                        ) : (
                          <div className="inline-flex items-center justify-end gap-1.5">
                            <button
                              type="button"
                              onClick={() => navigate(`/startups/${s.id}`)}
                              title="View startup"
                              aria-label="View startup"
                              className="inline-flex items-center justify-center p-1.5 text-[#334155] transition hover:scale-110 hover:text-[#1A1A1A]"
                            >
                              <Eye className="h-4.5 w-4.5" />
                            </button>

                            {liveRound ? (
                              <button
                                type="button"
                                onClick={() => {
                                  closeFundingRound(liveRound.id);
                                  setManageNotice(`Closed live round "${liveRound.title}" for ${s.name}.`);
                                }}
                                title="Close active funding round"
                                aria-label="Close active funding round"
                                className="inline-flex items-center justify-center p-1.5 text-[#1D4ED8] transition hover:scale-110 hover:text-[#1E40AF]"
                              >
                                <StopCircle className="h-4.5 w-4.5" />
                              </button>
                            ) : s.status === 'approved' ? (
                              <button
                                type="button"
                                onClick={() => openLaunchRoundModal(s.id, true)}
                                title="Open funding round"
                                aria-label="Open funding round"
                                className="inline-flex items-center justify-center p-1.5 text-[#1A1A1A] transition hover:scale-110 hover:text-[#3B82F6]"
                              >
                                <Rocket className="h-4.5 w-4.5" />
                              </button>
                            ) : null}

                            {s.status === 'suspended' ? (
                              <button
                                type="button"
                                onClick={() => {
                                  moderateStartup(s.id, 'approved', 'Reactivated by admin');
                                  setManageNotice(`${s.name} reactivated.`);
                                }}
                                title="Reactivate startup"
                                aria-label="Reactivate startup"
                                className="inline-flex items-center justify-center p-1.5 text-[#16A34A] transition hover:scale-110 hover:text-[#15803D]"
                              >
                                <PlayCircle className="h-4.5 w-4.5" />
                              </button>
                            ) : s.status === 'approved' ? (
                              <button
                                type="button"
                                onClick={() => {
                                  moderateStartup(s.id, 'suspended', 'Paused by admin');
                                  setManageNotice(`${s.name} suspended from marketplace.`);
                                }}
                                title="Pause / suspend startup"
                                aria-label="Pause or suspend startup"
                                className="inline-flex items-center justify-center p-1.5 text-[#D97706] transition hover:scale-110 hover:text-[#B45309]"
                              >
                                <PauseCircle className="h-4.5 w-4.5" />
                              </button>
                            ) : null}

                            <button
                              type="button"
                              onClick={() => setConfirmRemoveId(s.id)}
                              title="Archive or delete startup"
                              aria-label="Archive or delete startup"
                              className="inline-flex items-center justify-center p-1.5 text-[#DC2626] transition hover:scale-110 hover:text-[#991B1B]"
                            >
                              <Trash2 className="h-4.5 w-4.5" />
                            </button>
                          </div>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </section>
      )}

      {/* Profit Distributions Control Center */}
      {isOverview && (
      <section id="profit-distributions" className="rounded-[20px] border border-[#E2E8F0] bg-white p-6 shadow-xs">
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
                      title="Release Profits"
                      aria-label="Release Profits"
                      className="inline-flex shrink-0 items-center justify-center p-2 text-[#00A87E] transition hover:scale-110 hover:text-[#047857] disabled:cursor-not-allowed disabled:opacity-40"
                    >
                      <Coins className="h-5 w-5" />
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
      )}

      {/* 1. Startup Moderation Queue */}
      {isModeration && (
      <section id="startup-moderation" className="scroll-mt-20 rounded-[20px] border border-[#E2E8F0] bg-white p-6">
        <div className="mb-4 flex items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <ShieldAlert className="h-5 w-5 text-[#D97706]" />
            <h2 className="text-base font-extrabold text-[#0F172A]">
              Pending Startup Moderation ({pendingStartups.length})
            </h2>
          </div>
          <button
            type="button"
            onClick={() => navigate('/admin/approvals')}
            title="Open full Startup Approval Requests screen"
            aria-label="Open full Startup Approval Requests screen"
            className="inline-flex items-center justify-center p-1 text-[#1A1A1A] transition hover:scale-110 hover:text-[#2563EB]"
          >
            <ExternalLink className="h-4.5 w-4.5" />
          </button>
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
                    onClick={() => navigate(`/admin/approvals?startup=${s.id}`)}
                    title="Inspect full 6-phase submission"
                    aria-label="Inspect full 6-phase submission"
                    className="inline-flex items-center justify-center p-1 text-[#334155] transition hover:scale-110 hover:text-[#1A1A1A]"
                  >
                    <Eye className="h-5 w-5" />
                  </button>
                  <button
                    type="button"
                    onClick={() => moderateStartup(s.id, 'approved')}
                    title="Approve startup"
                    aria-label="Approve startup"
                    className="inline-flex items-center justify-center p-1 text-[#16A34A] transition hover:scale-110 hover:text-[#15803D]"
                  >
                    <CheckCircle2 className="h-5 w-5" />
                  </button>
                  <button
                    type="button"
                    onClick={() => moderateStartup(s.id, 'rejected', 'Incomplete financials')}
                    title="Reject startup"
                    aria-label="Reject startup"
                    className="inline-flex items-center justify-center p-1 text-[#EF4444] transition hover:scale-110 hover:text-[#B91C1C]"
                  >
                    <XCircle className="h-5 w-5" />
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
      )}

      {/* 2. Manual Payment Escrow Clearing */}
      {isModeration && (
      <section id="payments-queue" className="scroll-mt-20 rounded-[20px] border border-[#E2E8F0] bg-white p-6">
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
                    title="Confirm & mint Sepolia receipt"
                    aria-label="Confirm and mint Sepolia receipt"
                    className="inline-flex items-center justify-center p-1 text-[#1A73E8] transition hover:scale-110 hover:text-[#1D4ED8]"
                  >
                    <Check className="h-5 w-5" />
                  </button>
                  <button
                    type="button"
                    onClick={() => reviewPaymentSubmission(inv.id, false)}
                    title="Decline payment"
                    aria-label="Decline payment"
                    className="inline-flex items-center justify-center p-1 text-[#EF4444] transition hover:scale-110 hover:text-[#B91C1C]"
                  >
                    <X className="h-5 w-5" />
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
      )}

      {/* 3. Withdrawal Requests Verification & Released Payouts */}
      {isModeration && (
      <div className="grid gap-5 lg:grid-cols-2">
        <section id="withdrawals-queue" className="scroll-mt-20 rounded-[20px] border border-[#E2E8F0] bg-white p-6">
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
                        title="Verify & release profit"
                        aria-label="Verify and release profit"
                        className="inline-flex shrink-0 items-center justify-center p-1.5 text-[#16A34A] transition hover:scale-110 hover:text-[#15803D]"
                      >
                        <ShieldCheck className="h-5 w-5" />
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
        <section id="kyc-queue" className="scroll-mt-20 rounded-[20px] border border-[#E2E8F0] bg-white p-6">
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
                  <div className="flex shrink-0 gap-2">
                    <button
                      type="button"
                      onClick={() => reviewUserVerification(u.uid, true)}
                      title="Verify KYC"
                      aria-label="Verify KYC"
                      className="inline-flex items-center justify-center p-1 text-[#16A34A] transition hover:scale-110 hover:text-[#15803D]"
                    >
                      <UserCheck className="h-5 w-5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => reviewUserVerification(u.uid, false, 'Blurry ID image')}
                      title="Reject KYC"
                      aria-label="Reject KYC"
                      className="inline-flex items-center justify-center p-1 text-[#EF4444] transition hover:scale-110 hover:text-[#B91C1C]"
                    >
                      <XCircle className="h-5 w-5" />
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>
      </div>
      )}

      {/* 4. Support Tickets & Global Broadcast */}
      {isModeration && (
      <div className="grid gap-5 lg:grid-cols-2">
        <section id="tickets-queue" className="scroll-mt-20 rounded-[20px] border border-[#E2E8F0] bg-white p-6">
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
                      title="Send response"
                      aria-label="Send response"
                      className="inline-flex shrink-0 items-center justify-center p-1.5 text-[#1A73E8] transition hover:scale-110 hover:text-[#1D4ED8]"
                    >
                      <Send className="h-4.5 w-4.5" />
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
              title="Send global broadcast"
              aria-label="Send global broadcast"
              className="inline-flex items-center justify-center p-1.5 text-[#1A1A1A] transition hover:scale-110 hover:text-[#D97706]"
            >
              <Megaphone className="h-5 w-5" />
            </button>
          </form>
        </section>
      </div>
      )}

      {/* 5. Users & Accounts Directory */}
      {isOverview && (
      <section
        id="users-directory"
        className="scroll-mt-20 rounded-[20px] border border-white/80 bg-white/85 p-6 shadow-xs backdrop-blur-xl"
      >
        <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2.5">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-purple-50 text-purple-600">
              <Users className="h-4.5 w-4.5" />
            </div>
            <div>
              <h2 className="text-base font-extrabold text-[#1A1A1A]">
                Manage Users ({users.length})
              </h2>
              <p className="text-xs text-[#64748B]">
                Directory of registered founders, investors, and administrators with KYC status.
              </p>
            </div>
          </div>
          {pendingVerifications.length > 0 && (
            <button
              type="button"
              onClick={() => navigate('/admin/queue#kyc-queue')}
              className="rounded-full bg-purple-100 px-3 py-1 text-[11px] font-bold text-purple-700 hover:bg-purple-200"
            >
              {pendingVerifications.length} Pending KYC →
            </button>
          )}
        </div>

        <div className="overflow-x-auto">
          <table className="w-full min-w-[640px] border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-[#E2E8F0] text-[11px] font-bold tracking-wider text-[#64748B] uppercase">
                <th className="py-2.5 pr-4">User</th>
                <th className="py-2.5 pr-4">Role</th>
                <th className="py-2.5 pr-4">KYC Status</th>
                <th className="py-2.5 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-[#E2E8F0]/70">
              {users.map((u) => (
                <tr key={u.uid} className="transition hover:bg-[#F8FAFC]/80">
                  <td className="py-3 pr-4">
                    <div className="font-bold text-[#1A1A1A]">{u.displayName}</div>
                    <div className="text-[11px] text-[#64748B]">{u.email}</div>
                  </td>
                  <td className="py-3 pr-4">
                    <span className="rounded-full bg-[#F1F5F9] px-2.5 py-0.5 text-[11px] font-semibold text-[#334155] capitalize">
                      {u.role === 'entrepreneur' ? 'Founder' : u.role}
                    </span>
                  </td>
                  <td className="py-3 pr-4">
                    <span
                      className={`inline-flex rounded-full px-2.5 py-0.5 text-[11px] font-bold capitalize ${
                        u.verificationStatus === 'verified'
                          ? 'bg-[#DCFCE7] text-[#15803D]'
                          : u.verificationStatus === 'pending'
                            ? 'bg-[#FEF3C7] text-[#B45309]'
                            : u.verificationStatus === 'rejected'
                              ? 'bg-[#FEE2E2] text-[#B91C1C]'
                              : 'bg-[#F1F5F9] text-[#64748B]'
                      }`}
                    >
                      {u.verificationStatus}
                    </span>
                  </td>
                  <td className="py-3 text-right">
                    {u.verificationStatus === 'pending' ? (
                      <div className="inline-flex items-center gap-2">
                        <button
                          type="button"
                          onClick={() => reviewUserVerification(u.uid, true)}
                          className="inline-flex items-center gap-1 rounded-lg border border-[#BBF7D0] bg-[#F0FDF4] px-2.5 py-1 text-[11px] font-semibold text-[#15803D] hover:bg-[#DCFCE7]"
                        >
                          <UserCheck className="h-3.5 w-3.5" />
                          Verify
                        </button>
                        <button
                          type="button"
                          onClick={() => reviewUserVerification(u.uid, false, 'Blurry ID image')}
                          className="inline-flex items-center gap-1 rounded-lg border border-[#FECACA] bg-[#FEF2F2] px-2.5 py-1 text-[11px] font-semibold text-[#DC2626] hover:bg-[#FEE2E2]"
                        >
                          <XCircle className="h-3.5 w-3.5" />
                          Reject
                        </button>
                      </div>
                    ) : (
                      <span className="text-[11px] text-[#94A3B8]">—</span>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
      )}

      <LaunchRoundModal
        open={roundModalOpen}
        startups={approvedStartups}
        initialStartupId={roundStartupId}
        lockStartup={roundStartupLocked}
        onClose={() => setRoundModalOpen(false)}
        onSubmit={(input) => {
          const created = createFundingRound(input);
          if (created) {
            setManageNotice(
              `Funding round "${created.title}" is now live for ${created.startupName}.`,
            );
          }
        }}
      />
    </div>
  );
};
