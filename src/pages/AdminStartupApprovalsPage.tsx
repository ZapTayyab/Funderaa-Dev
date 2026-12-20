import React, { useEffect, useMemo, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import {
  AlertTriangle,
  ArrowLeft,
  Building2,
  Calendar,
  CheckCircle2,
  ClipboardCheck,
  Coins,
  CreditCard,
  ExternalLink,
  FileCheck2,
  FileText,
  Globe,
  Image as ImageIcon,
  Layers,
  MapPin,
  MessageSquareWarning,
  PauseCircle,
  PlayCircle,
  Scale,
  Search,
  ShieldAlert,
  ShieldCheck,
  TrendingUp,
  UserCheck,
  Users,
  Wallet,
  XCircle,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import type { StartupModel, StartupStatus } from '../types/funderaa';
import {
  calculateRoundProgress,
  formatCurrency,
  isApprovedInvestment,
  isRoundOpen,
} from '../utils/calculators';

type FilterTab = 'all' | 'pending' | 'changes_requested' | 'approved' | 'rejected';

const STATUS_META: Record<
  StartupStatus,
  { label: string; badge: string; dot: string }
> = {
  pending: {
    label: 'Pending Review',
    badge: 'bg-[#FEF3C7] text-[#B45309] border-[#FDE68A]',
    dot: 'bg-[#D97706]',
  },
  changes_requested: {
    label: 'Changes Requested',
    badge: 'bg-[#FFEDD5] text-[#C2410C] border-[#FED7AA]',
    dot: 'bg-[#EA580C]',
  },
  approved: {
    label: 'Approved',
    badge: 'bg-[#DCFCE7] text-[#15803D] border-[#BBF7D0]',
    dot: 'bg-[#16A34A]',
  },
  rejected: {
    label: 'Rejected',
    badge: 'bg-[#FEE2E2] text-[#B91C1C] border-[#FECACA]',
    dot: 'bg-[#DC2626]',
  },
  suspended: {
    label: 'Suspended',
    badge: 'bg-[#F1F5F9] text-[#475569] border-[#CBD5E1]',
    dot: 'bg-[#64748B]',
  },
  archived: {
    label: 'Archived',
    badge: 'bg-[#F1F5F9] text-[#64748B] border-[#E2E8F0]',
    dot: 'bg-[#94A3B8]',
  },
};

function formatDate(iso?: string): string {
  if (!iso) return 'Not provided';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return 'Not provided';
  return d.toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
  });
}

function formatKeyLabel(key: string): string {
  return key.replace(/_/g, ' ').replace(/\band\b/gi, '&');
}

function truncateWallet(address?: string): string {
  if (!address) return 'Not connected';
  if (address.length <= 14) return address;
  return `${address.slice(0, 6)}...${address.slice(-4)}`;
}

function getRiskTone(score: number): { label: string; color: string; bar: string } {
  if (score <= 25) return { label: 'Low Risk', color: 'text-[#15803D]', bar: 'bg-[#16A34A]' };
  if (score <= 55) return { label: 'Moderate', color: 'text-[#B45309]', bar: 'bg-[#D97706]' };
  return { label: 'Elevated', color: 'text-[#B91C1C]', bar: 'bg-[#DC2626]' };
}

function computePhaseCompletion(
  startup: StartupModel,
  hasFounderKyc: boolean,
  hasRounds: boolean,
  hasInvestments: boolean,
) {
  return {
    phase1: hasFounderKyc,
    phase2: Boolean(
      startup.name &&
        startup.description &&
        startup.industry &&
        startup.website &&
        startup.bannerUrl,
    ),
    phase3: Boolean(
      startup.businessRegNumber &&
        startup.countryOfRegistration &&
        startup.yearFounded &&
        startup.businessType &&
        startup.documentsVerified,
    ),
    phase4: Boolean(
      startup.currentStage &&
        startup.targetAmount > 0 &&
        startup.equityOffered > 0 &&
        startup.valuation > 0,
    ),
    phase5: hasRounds || hasInvestments,
    phase6: startup.status === 'approved' || (startup.availableProfitPoolUsd ?? 0) > 0,
  };
}

export const AdminStartupApprovalsPage: React.FC = () => {
  const navigate = useNavigate();
  const [searchParams, setSearchParams] = useSearchParams();
  const {
    currentUser,
    startups,
    users,
    rounds,
    investments,
    moderateStartup,
    reviewUserVerification,
  } = useApp();

  const initialStartupId = searchParams.get('startup');
  const [filterTab, setFilterTab] = useState<FilterTab>(
    initialStartupId ? 'all' : 'pending',
  );
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedId, setSelectedId] = useState<string>(initialStartupId ?? '');
  const [adminNote, setAdminNote] = useState('');
  const [feedback, setFeedback] = useState<{
    type: 'success' | 'warning' | 'error';
    text: string;
  } | null>(null);

  const counts = useMemo(
    () => ({
      all: startups.length,
      pending: startups.filter((s) => s.status === 'pending').length,
      changes_requested: startups.filter((s) => s.status === 'changes_requested').length,
      approved: startups.filter((s) => s.status === 'approved').length,
      rejected: startups.filter((s) => s.status === 'rejected').length,
    }),
    [startups],
  );

  const filteredStartups = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return startups
      .filter((s) => (filterTab === 'all' ? true : s.status === filterTab))
      .filter((s) => {
        if (!q) return true;
        return (
          s.name.toLowerCase().includes(q) ||
          s.startupNumber.toLowerCase().includes(q) ||
          s.founderName.toLowerCase().includes(q) ||
          s.industry.toLowerCase().includes(q)
        );
      })
      .sort((a, b) => {
        const priority: Record<StartupStatus, number> = {
          pending: 0,
          changes_requested: 1,
          suspended: 2,
          approved: 3,
          rejected: 4,
          archived: 5,
        };
        if (priority[a.status] !== priority[b.status]) {
          return priority[a.status] - priority[b.status];
        }
        return new Date(b.updatedAt).getTime() - new Date(a.updatedAt).getTime();
      });
  }, [startups, filterTab, searchQuery]);

  // If deep-linked startup exists, honor it on initial load or param change
  useEffect(() => {
    const paramId = searchParams.get('startup');
    if (paramId && startups.some((s) => s.id === paramId)) {
      setSelectedId(paramId);
      setFilterTab('all');
    }
  }, [searchParams, startups]);

  const activeStartup = useMemo(() => {
    if (selectedId) {
      const exact = filteredStartups.find((s) => s.id === selectedId);
      if (exact) return exact;
      const globalMatch = startups.find((s) => s.id === selectedId);
      if (globalMatch && filterTab === 'all') return globalMatch;
    }
    return filteredStartups[0] ?? null;
  }, [selectedId, filteredStartups, startups, filterTab]);

  const activeStartupId = activeStartup?.id ?? null;
  const activeStartupExistingNote =
    activeStartup?.adminNotes ?? activeStartup?.rejectionReason ?? '';

  // Keep admin note input synced with selected startup's existing note/rejection reason
  useEffect(() => {
    setAdminNote(activeStartupExistingNote);
  }, [activeStartupId, activeStartupExistingNote]);

  // Clear inline feedback only when switching to a different startup
  useEffect(() => {
    setFeedback(null);
  }, [activeStartupId]);

  if (!currentUser || currentUser.role !== 'admin') {
    return (
      <div className="mx-auto max-w-xl rounded-[24px] border border-white/80 bg-white/85 p-8 text-center shadow-xs backdrop-blur-xl">
        <div className="mx-auto flex h-12 w-12 items-center justify-center rounded-2xl bg-[#FEE2E2] text-[#B91C1C]">
          <ShieldAlert className="h-6 w-6" />
        </div>
        <h1 className="mt-4 text-lg font-extrabold text-[#1A1A1A]">Admin Access Required</h1>
        <p className="mt-1.5 text-sm text-[#64748B]">
          Only platform administrators can review and moderate startup approval requests.
        </p>
        <button
          type="button"
          onClick={() => navigate('/dashboard')}
          className="mt-5 inline-flex items-center gap-2 rounded-xl bg-[#1A1A1A] px-4 py-2 text-xs font-bold text-white transition hover:bg-[#334155]"
        >
          <ArrowLeft className="h-3.5 w-3.5" />
          Return to Dashboard
        </button>
      </div>
    );
  }

  const handleSelectStartup = (id: string) => {
    setSelectedId(id);
    setSearchParams({ startup: id }, { replace: true });
  };

  const handleModeration = (status: StartupStatus) => {
    if (!activeStartup) return;
    const trimmed = adminNote.trim();
    if ((status === 'rejected' || status === 'changes_requested') && !trimmed) {
      setFeedback({
        type: 'error',
        text: `Please enter a brief note or reason before marking "${activeStartup.name}" as ${STATUS_META[status].label.toLowerCase()}.`,
      });
      return;
    }

    const fallbackNote =
      status === 'approved'
        ? 'Approved after 6-phase dossier verification.'
        : status === 'suspended'
          ? 'Temporarily suspended by admin.'
          : undefined;

    moderateStartup(activeStartup.id, status, trimmed || fallbackNote);

    const feedbackType =
      status === 'approved' ? 'success' : status === 'rejected' ? 'error' : 'warning';
    setFeedback({
      type: feedbackType,
      text: `${activeStartup.name} updated to ${STATUS_META[status].label}.`,
    });
  };

  const scrollToPhase = (phaseId: string) => {
    const el = document.getElementById(phaseId);
    if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  const founder = activeStartup
    ? users.find((u) => u.uid === activeStartup.founderId) ?? null
    : null;
  const startupRounds = activeStartup
    ? rounds.filter((r) => r.startupId === activeStartup.id)
    : [];
  const startupInvestments = activeStartup
    ? investments.filter((i) => i.startupId === activeStartup.id)
    : [];
  const approvedInvestments = startupInvestments.filter(isApprovedInvestment);
  const underReviewInvestments = startupInvestments.filter(
    (i) => i.paymentStatus === 'under_review',
  );
  const safepayCount = startupInvestments.filter(
    (i) => i.paymentRail === 'safepay' || i.paymentMethod === 'safepay',
  ).length;
  const manualCount = startupInvestments.length - safepayCount;
  const totalClearedCapital = approvedInvestments.reduce((sum, i) => sum + i.amount, 0);
  const totalDistributedUsd = startupRounds.reduce(
    (sum, r) => sum + (r.totalDistributedUsd ?? 0),
    0,
  );
  const totalDistributionsCount = startupRounds.reduce(
    (sum, r) => sum + (r.distributionCount ?? 0),
    0,
  );

  const phaseCompletion = activeStartup
    ? computePhaseCompletion(
        activeStartup,
        Boolean(founder?.isVerified),
        startupRounds.length > 0,
        startupInvestments.length > 0,
      )
    : null;

  const useOfFundsEntries = activeStartup?.useOfFunds
    ? Object.entries(activeStartup.useOfFunds)
    : [];
  const riskTone = getRiskTone(activeStartup?.riskScore ?? 0);

  const filterTabs: { key: FilterTab; label: string; count: number }[] = [
    { key: 'pending', label: 'Pending', count: counts.pending },
    { key: 'changes_requested', label: 'Changes Requested', count: counts.changes_requested },
    { key: 'approved', label: 'Approved', count: counts.approved },
    { key: 'rejected', label: 'Rejected', count: counts.rejected },
    { key: 'all', label: 'All', count: counts.all },
  ];

  const phaseNavItems = [
    { id: 'phase-1', num: '1', label: 'KYC', done: phaseCompletion?.phase1 ?? false },
    { id: 'phase-2', num: '2', label: 'Profile', done: phaseCompletion?.phase2 ?? false },
    { id: 'phase-3', num: '3', label: 'Legal', done: phaseCompletion?.phase3 ?? false },
    { id: 'phase-4', num: '4', label: 'Financials', done: phaseCompletion?.phase4 ?? false },
    { id: 'phase-5', num: '5', label: 'Rounds', done: phaseCompletion?.phase5 ?? false },
    { id: 'phase-6', num: '6', label: 'Profits & Decision', done: phaseCompletion?.phase6 ?? false },
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col justify-between gap-4 lg:flex-row lg:items-end">
        <div>
          <Link
            to="/admin/queue"
            className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#64748B] transition hover:text-[#1A1A1A]"
          >
            <ArrowLeft className="h-3.5 w-3.5" />
            Back to Admin Oversight
          </Link>
          <div className="mt-2 flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-2xl bg-[#1A1A1A] text-white shadow-sm">
              <ClipboardCheck className="h-5 w-5" />
            </div>
            <div>
              <h1 className="text-2xl font-extrabold tracking-tight text-[#1A1A1A]">
                Startup Approval Requests
              </h1>
              <p className="text-sm text-[#64748B]">
                Review full 6-phase founder submissions before approving, requesting changes, or rejecting.
              </p>
            </div>
          </div>
        </div>

        {/* Summary KPI Chips */}
        <div className="flex flex-wrap items-center gap-2.5 text-xs font-bold">
          <span className="inline-flex items-center gap-1.5 rounded-full border border-[#FDE68A] bg-[#FEF3C7] px-3 py-1.5 text-[#B45309]">
            <span className="h-2 w-2 rounded-full bg-[#D97706]" />
            {counts.pending} Pending
          </span>
          <span className="inline-flex items-center gap-1.5 rounded-full border border-[#FED7AA] bg-[#FFEDD5] px-3 py-1.5 text-[#C2410C]">
            <span className="h-2 w-2 rounded-full bg-[#EA580C]" />
            {counts.changes_requested} Needs Changes
          </span>
          <span className="inline-flex items-center gap-1.5 rounded-full border border-[#BBF7D0] bg-[#DCFCE7] px-3 py-1.5 text-[#15803D]">
            <span className="h-2 w-2 rounded-full bg-[#16A34A]" />
            {counts.approved} Approved
          </span>
        </div>
      </div>

      {/* Filter Tabs + Search */}
      <div className="flex flex-col justify-between gap-3 rounded-2xl border border-white/80 bg-white/85 p-3 shadow-xs backdrop-blur-xl md:flex-row md:items-center">
        <div className="flex flex-wrap items-center gap-1.5">
          {filterTabs.map((tab) => {
            const isActive = filterTab === tab.key;
            return (
              <button
                key={tab.key}
                type="button"
                onClick={() => setFilterTab(tab.key)}
                className={`inline-flex items-center gap-1.5 rounded-xl px-3 py-1.5 text-xs font-bold transition ${
                  isActive
                    ? 'bg-[#1A1A1A] text-white shadow-xs'
                    : 'text-[#64748B] hover:bg-[#F1F5F9] hover:text-[#1A1A1A]'
                }`}
              >
                <span>{tab.label}</span>
                <span
                  className={`font-mono-num rounded-full px-1.5 py-0.5 text-[10px] ${
                    isActive ? 'bg-white/20 text-white' : 'bg-[#F1F5F9] text-[#475569]'
                  }`}
                >
                  {tab.count}
                </span>
              </button>
            );
          })}
        </div>

        <div className="relative w-full md:w-72">
          <Search className="pointer-events-none absolute top-1/2 left-3 h-4 w-4 -translate-y-1/2 text-[#94A3B8]" />
          <input
            type="text"
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            placeholder="Search startup, ID, founder..."
            className="w-full rounded-xl border border-[#E2E8F0] bg-[#FAFAFB] py-2 pr-3 pl-9 text-xs text-[#1A1A1A] placeholder:text-[#94A3B8] focus:border-[#3B82F6] focus:bg-white focus:outline-none"
          />
        </div>
      </div>

      {/* Master-Detail Split Panel */}
      <div className="grid gap-5 lg:grid-cols-12">
        {/* Left Queue */}
        <aside className="space-y-3 lg:col-span-4">
          <div className="flex items-center justify-between px-1">
            <span className="text-[11px] font-bold tracking-wider text-[#64748B] uppercase">
              Submissions ({filteredStartups.length})
            </span>
          </div>

          {filteredStartups.length === 0 ? (
            <div className="rounded-[20px] border border-dashed border-[#CBD5E1] bg-white/75 p-8 text-center backdrop-blur-xl">
              <CheckCircle2 className="mx-auto h-8 w-8 text-[#94A3B8]" />
              <p className="mt-2.5 text-sm font-bold text-[#1A1A1A]">No matching requests</p>
              <p className="mt-1 text-xs text-[#64748B]">
                Try switching the status tab or clearing your search query.
              </p>
            </div>
          ) : (
            <div className="space-y-2.5 lg:max-h-[calc(100vh-220px)] lg:overflow-y-auto lg:pr-1">
              {filteredStartups.map((s) => {
                const isSelected = activeStartup?.id === s.id;
                const meta = STATUS_META[s.status];
                const tone = getRiskTone(s.riskScore);
                return (
                  <button
                    key={s.id}
                    type="button"
                    onClick={() => handleSelectStartup(s.id)}
                    className={`group w-full overflow-hidden rounded-[20px] border text-left transition ${
                      isSelected
                        ? 'border-[#1A1A1A] bg-white shadow-[0_12px_28px_-12px_rgba(15,23,42,0.22)] ring-1 ring-[#1A1A1A]/10'
                        : 'border-white/80 bg-white/80 shadow-xs hover:border-[#CBD5E1] hover:bg-white'
                    }`}
                  >
                    <div className="relative h-24 w-full overflow-hidden bg-[#0F172A]">
                      {s.bannerUrl ? (
                        <img
                          src={s.bannerUrl}
                          alt={s.name}
                          className="h-full w-full object-cover transition duration-300 group-hover:scale-105"
                        />
                      ) : (
                        <div className="flex h-full w-full items-center justify-center bg-gradient-to-br from-[#1E293B] to-[#0F172A] text-white/40">
                          <Building2 className="h-7 w-7" />
                        </div>
                      )}
                      <div className="absolute inset-0 bg-gradient-to-t from-black/75 via-black/20 to-transparent" />
                      <div className="absolute inset-x-3 bottom-2.5 flex items-end justify-between gap-2">
                        <span className="font-mono-num rounded-md bg-black/55 px-2 py-0.5 text-[10px] font-bold text-white backdrop-blur-sm">
                          {s.startupNumber}
                        </span>
                        <span
                          className={`inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-[10px] font-bold backdrop-blur-sm ${meta.badge}`}
                        >
                          <span className={`h-1.5 w-1.5 rounded-full ${meta.dot}`} />
                          {meta.label}
                        </span>
                      </div>
                    </div>

                    <div className="p-3.5">
                      <div className="flex items-start justify-between gap-2">
                        <div className="min-w-0">
                          <div className="truncate text-sm font-extrabold text-[#1A1A1A]">
                            {s.name}
                          </div>
                          <div className="mt-0.5 truncate text-[11px] text-[#64748B]">
                            {s.industry} • {s.founderName}
                          </div>
                        </div>
                        <span className={`font-mono-num shrink-0 text-[11px] font-bold ${tone.color}`}>
                          {s.riskScore}/100
                        </span>
                      </div>

                      <div className="mt-3 flex items-center justify-between border-t border-[#F1F5F9] pt-2.5 text-[11px]">
                        <span className="font-mono-num font-bold text-[#1A1A1A]">
                          Target {formatCurrency(s.targetAmount)}
                        </span>
                        <span className="text-[#94A3B8]">{formatDate(s.createdAt)}</span>
                      </div>
                    </div>
                  </button>
                );
              })}
            </div>
          )}
        </aside>

        {/* Right Full 6-Phase Review Dossier */}
        <section className="space-y-5 lg:col-span-8">
          {!activeStartup ? (
            <div className="flex min-h-[420px] flex-col items-center justify-center rounded-[24px] border border-dashed border-[#CBD5E1] bg-white/80 p-10 text-center backdrop-blur-xl">
              <ClipboardCheck className="h-10 w-10 text-[#94A3B8]" />
              <h2 className="mt-3 text-base font-extrabold text-[#1A1A1A]">
                Select a startup request
              </h2>
              <p className="mt-1 max-w-sm text-xs text-[#64748B]">
                Choose any startup from the queue on the left to inspect all 6 phases filled by the founder.
              </p>
            </div>
          ) : (
            <>
              {/* Dossier Hero Card */}
              <div className="overflow-hidden rounded-[24px] border border-white/80 bg-white/90 shadow-xs backdrop-blur-xl">
                <div className="relative aspect-[21/8] min-h-[180px] w-full overflow-hidden bg-[#0F172A]">
                  {activeStartup.bannerUrl ? (
                    <img
                      src={activeStartup.bannerUrl}
                      alt={`${activeStartup.name} banner`}
                      className="h-full w-full object-cover"
                    />
                  ) : (
                    <div className="flex h-full w-full items-center justify-center bg-gradient-to-br from-[#1E293B] via-[#0F172A] to-[#1D4ED8]/40">
                      <ImageIcon className="h-10 w-10 text-white/30" />
                    </div>
                  )}
                  <div className="absolute inset-0 bg-gradient-to-t from-black/85 via-black/35 to-transparent" />

                  <div className="absolute top-4 right-4 flex items-center gap-2">
                    <button
                      type="button"
                      onClick={() => navigate(`/startups/${activeStartup.id}`)}
                      title="Open public startup page"
                      aria-label="Open public startup page"
                      className="inline-flex h-9 w-9 items-center justify-center rounded-full bg-black/45 text-white backdrop-blur-md transition hover:scale-105 hover:bg-black/70"
                    >
                      <ExternalLink className="h-4 w-4" />
                    </button>
                  </div>

                  <div className="absolute inset-x-5 bottom-5 flex flex-col justify-between gap-3 sm:flex-row sm:items-end">
                    <div>
                      <div className="flex flex-wrap items-center gap-2">
                        <span className="font-mono-num rounded-md bg-white/20 px-2 py-0.5 text-[11px] font-bold text-white backdrop-blur-md">
                          {activeStartup.startupNumber}
                        </span>
                        <span
                          className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[11px] font-bold ${STATUS_META[activeStartup.status].badge}`}
                        >
                          <span
                            className={`h-1.5 w-1.5 rounded-full ${STATUS_META[activeStartup.status].dot}`}
                          />
                          {STATUS_META[activeStartup.status].label}
                        </span>
                        <span className="rounded-full bg-white/15 px-2.5 py-0.5 text-[11px] font-semibold text-white backdrop-blur-md">
                          {activeStartup.industry}
                        </span>
                      </div>
                      <h2 className="mt-2 text-2xl font-extrabold tracking-tight text-white">
                        {activeStartup.name}
                      </h2>
                      <p className="mt-0.5 text-xs text-white/80">
                        Submitted by <strong className="text-white">{activeStartup.founderName}</strong> •{' '}
                        {activeStartup.location} • Updated {formatDate(activeStartup.updatedAt)}
                      </p>
                    </div>

                    <div className="text-left sm:text-right">
                      <div className="text-[10px] font-bold tracking-wider text-white/70 uppercase">
                        Target Raise
                      </div>
                      <div className="font-mono-num text-xl font-extrabold text-white">
                        {formatCurrency(activeStartup.targetAmount)}
                      </div>
                    </div>
                  </div>
                </div>

                {/* 6-Phase Quick Jump Stepper */}
                <div className="flex flex-wrap items-center gap-2 border-t border-[#E2E8F0]/80 bg-[#FAFAFB] px-5 py-3">
                  {phaseNavItems.map((item) => (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => scrollToPhase(item.id)}
                      className="inline-flex items-center gap-1.5 rounded-full border border-[#E2E8F0] bg-white px-3 py-1 text-[11px] font-bold text-[#334155] transition hover:border-[#1A1A1A] hover:text-[#1A1A1A]"
                    >
                      <span
                        className={`flex h-4 w-4 items-center justify-center rounded-full text-[9px] font-extrabold ${
                          item.done
                            ? 'bg-[#DCFCE7] text-[#15803D]'
                            : 'bg-[#F1F5F9] text-[#64748B]'
                        }`}
                      >
                        {item.done ? '✓' : item.num}
                      </span>
                      <span>
                        Phase {item.num}: {item.label}
                      </span>
                    </button>
                  ))}
                </div>
              </div>

              {/* Phase 1: Founder & KYC Verification */}
              <div
                id="phase-1"
                className="scroll-mt-24 rounded-[22px] border border-white/80 bg-white/90 p-5 shadow-xs backdrop-blur-xl"
              >
                <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#E2E8F0]/80 pb-3.5">
                  <div className="flex items-center gap-2.5">
                    <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#EFF6FF] text-[#2563EB]">
                      <UserCheck className="h-4 w-4" />
                    </span>
                    <div>
                      <div className="text-[10px] font-bold tracking-wider text-[#2563EB] uppercase">
                        Phase 1
                      </div>
                      <h3 className="text-sm font-extrabold text-[#1A1A1A]">
                        Founder &amp; KYC Verification
                      </h3>
                    </div>
                  </div>
                  <div className="flex items-center gap-2">
                    <span
                      className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-[11px] font-bold capitalize ${
                        founder?.verificationStatus === 'verified'
                          ? 'bg-[#DCFCE7] text-[#15803D]'
                          : founder?.verificationStatus === 'pending'
                            ? 'bg-[#FEF3C7] text-[#B45309]'
                            : founder?.verificationStatus === 'rejected'
                              ? 'bg-[#FEE2E2] text-[#B91C1C]'
                              : 'bg-[#F1F5F9] text-[#64748B]'
                      }`}
                    >
                      {founder?.verificationStatus ?? 'Not Linked'}
                    </span>

                    {founder && founder.verificationStatus === 'pending' && (
                      <div className="inline-flex items-center gap-1.5">
                        <button
                          type="button"
                          onClick={() => {
                            reviewUserVerification(founder.uid, true);
                            setFeedback({
                              type: 'success',
                              text: `Founder KYC verified for ${founder.displayName}.`,
                            });
                          }}
                          title="Approve founder KYC"
                          aria-label="Approve founder KYC"
                          className="inline-flex items-center justify-center p-1 text-[#16A34A] transition hover:scale-110 hover:text-[#15803D]"
                        >
                          <CheckCircle2 className="h-4 w-4" />
                        </button>
                        <button
                          type="button"
                          onClick={() => {
                            reviewUserVerification(
                              founder.uid,
                              false,
                              'KYC documents require clearer resubmission',
                            );
                            setFeedback({
                              type: 'warning',
                              text: `Founder KYC rejected for ${founder.displayName}.`,
                            });
                          }}
                          title="Reject founder KYC"
                          aria-label="Reject founder KYC"
                          className="inline-flex items-center justify-center p-1 text-[#DC2626] transition hover:scale-110 hover:text-[#991B1B]"
                        >
                          <XCircle className="h-4 w-4" />
                        </button>
                      </div>
                    )}
                  </div>
                </div>

                <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
                  <InfoTile label="Founder Name" value={founder?.displayName ?? activeStartup.founderName} />
                  <InfoTile label="Email Address" value={founder?.email ?? 'Not linked'} />
                  <InfoTile label="ID Document Type" value={founder?.verificationIdType ?? 'Not submitted'} />
                  <InfoTile
                    label="KYC Submitted"
                    value={formatDate(founder?.verificationSubmittedAt ?? founder?.createdAt)}
                  />
                  <InfoTile
                    label="Wallet Address"
                    value={truncateWallet(founder?.walletAddress)}
                    title={founder?.walletAddress}
                    mono
                  />
                  <InfoTile
                    label="Verification Attempts"
                    value={founder ? String(founder.verificationAttempts) : '—'}
                    mono
                  />
                </div>

                <div className="mt-4 grid gap-2.5 sm:grid-cols-3">
                  <DocChip label="ID Front" fileName={founder?.verificationIdFrontName} />
                  <DocChip label="ID Back" fileName={founder?.verificationIdBackName} />
                  <DocChip label="Selfie Match" fileName={founder?.verificationSelfieName} />
                </div>
              </div>

              {/* Phase 2: Startup Profile & Media */}
              <div
                id="phase-2"
                className="scroll-mt-24 rounded-[22px] border border-white/80 bg-white/90 p-5 shadow-xs backdrop-blur-xl"
              >
                <div className="flex items-center gap-2.5 border-b border-[#E2E8F0]/80 pb-3.5">
                  <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#F0FDF4] text-[#16A34A]">
                    <Building2 className="h-4 w-4" />
                  </span>
                  <div>
                    <div className="text-[10px] font-bold tracking-wider text-[#16A34A] uppercase">
                      Phase 2
                    </div>
                    <h3 className="text-sm font-extrabold text-[#1A1A1A]">
                      Startup Profile &amp; Media
                    </h3>
                  </div>
                </div>

                <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
                  <InfoTile label="Startup Name" value={activeStartup.name} />
                  <InfoTile label="Registry ID" value={activeStartup.startupNumber} mono />
                  <InfoTile label="Industry" value={activeStartup.industry} />
                  <InfoTile
                    label="Location"
                    value={activeStartup.location}
                    icon={<MapPin className="h-3.5 w-3.5 text-[#64748B]" />}
                  />
                  <InfoTile
                    label="Team Size"
                    value={`${activeStartup.teamSize} members`}
                    icon={<Users className="h-3.5 w-3.5 text-[#64748B]" />}
                  />
                  <div className="rounded-xl border border-[#E2E8F0]/80 bg-[#FAFAFB] px-3.5 py-2.5">
                    <div className="text-[10px] font-bold tracking-wider text-[#64748B] uppercase">
                      Website Link
                    </div>
                    {activeStartup.website ? (
                      <a
                        href={activeStartup.website}
                        target="_blank"
                        rel="noreferrer"
                        className="mt-1 inline-flex max-w-full items-center gap-1.5 text-xs font-bold text-[#2563EB] hover:underline"
                      >
                        <Globe className="h-3.5 w-3.5 shrink-0" />
                        <span className="truncate">{activeStartup.website}</span>
                        <ExternalLink className="h-3 w-3 shrink-0" />
                      </a>
                    ) : (
                      <div className="mt-1 text-xs font-semibold text-[#DC2626]">Missing</div>
                    )}
                  </div>
                </div>

                <div className="mt-4 rounded-xl border border-[#E2E8F0]/80 bg-[#FAFAFB] p-4">
                  <div className="text-[10px] font-bold tracking-wider text-[#64748B] uppercase">
                    Business Description &amp; Pitch
                  </div>
                  <p className="mt-1.5 text-xs leading-relaxed text-[#334155]">
                    {activeStartup.description || 'No description provided.'}
                  </p>
                </div>

                <div className="mt-3 flex flex-wrap items-center justify-between gap-2 text-[11px] text-[#64748B]">
                  <span className="inline-flex items-center gap-1.5">
                    <Calendar className="h-3.5 w-3.5" />
                    Created {formatDate(activeStartup.createdAt)} • Last Updated{' '}
                    {formatDate(activeStartup.updatedAt)}
                  </span>
                  <span
                    className={`inline-flex items-center gap-1 font-bold ${
                      activeStartup.bannerUrl ? 'text-[#15803D]' : 'text-[#DC2626]'
                    }`}
                  >
                    <ImageIcon className="h-3.5 w-3.5" />
                    {activeStartup.bannerUrl ? 'Banner Image Attached' : 'Banner Image Missing'}
                  </span>
                </div>
              </div>

              {/* Phase 3: Legal & Compliance */}
              <div
                id="phase-3"
                className="scroll-mt-24 rounded-[22px] border border-white/80 bg-white/90 p-5 shadow-xs backdrop-blur-xl"
              >
                <div className="flex flex-wrap items-center justify-between gap-3 border-b border-[#E2E8F0]/80 pb-3.5">
                  <div className="flex items-center gap-2.5">
                    <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#F5F3FF] text-[#7C3AED]">
                      <Scale className="h-4 w-4" />
                    </span>
                    <div>
                      <div className="text-[10px] font-bold tracking-wider text-[#7C3AED] uppercase">
                        Phase 3
                      </div>
                      <h3 className="text-sm font-extrabold text-[#1A1A1A]">
                        Legal &amp; Compliance
                      </h3>
                    </div>
                  </div>
                  <span
                    className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                      activeStartup.documentsVerified
                        ? 'bg-[#DCFCE7] text-[#15803D]'
                        : 'bg-[#FEE2E2] text-[#B91C1C]'
                    }`}
                  >
                    <FileCheck2 className="h-3.5 w-3.5" />
                    {activeStartup.documentsVerified ? 'Documents Verified' : 'Pending Verification'}
                  </span>
                </div>

                <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
                  <InfoTile
                    label="Business Reg #"
                    value={activeStartup.businessRegNumber ?? 'Not provided'}
                    mono
                  />
                  <InfoTile
                    label="Registration Country"
                    value={activeStartup.countryOfRegistration ?? 'Not provided'}
                  />
                  <InfoTile
                    label="Year Founded"
                    value={activeStartup.yearFounded ? String(activeStartup.yearFounded) : '—'}
                    mono
                  />
                  <InfoTile
                    label="Entity Type"
                    value={activeStartup.businessType ?? 'Not specified'}
                  />
                </div>

                {/* Risk Score & Flags */}
                <div className="mt-4 grid gap-3 sm:grid-cols-2">
                  <div className="rounded-xl border border-[#E2E8F0]/80 bg-[#FAFAFB] p-4">
                    <div className="flex items-center justify-between text-xs">
                      <span className="font-bold text-[#334155]">Automated Risk Score</span>
                      <span className={`font-mono-num font-extrabold ${riskTone.color}`}>
                        {activeStartup.riskScore}/100 ({riskTone.label})
                      </span>
                    </div>
                    <div className="mt-2 h-2 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                      <div
                        className={`h-full rounded-full transition-all ${riskTone.bar}`}
                        style={{ width: `${Math.min(100, Math.max(0, activeStartup.riskScore))}%` }}
                      />
                    </div>
                  </div>

                  <div className="rounded-xl border border-[#E2E8F0]/80 bg-[#FAFAFB] p-4">
                    <div className="text-xs font-bold text-[#334155]">Risk Flags</div>
                    {activeStartup.riskFlags.length === 0 ? (
                      <div className="mt-1.5 inline-flex items-center gap-1.5 text-xs font-semibold text-[#15803D]">
                        <ShieldCheck className="h-4 w-4" />
                        No compliance or risk flags detected
                      </div>
                    ) : (
                      <div className="mt-2 flex flex-wrap gap-1.5">
                        {activeStartup.riskFlags.map((flag) => (
                          <span
                            key={flag}
                            className="inline-flex items-center gap-1 rounded-full bg-[#FEF3C7] px-2.5 py-0.5 text-[11px] font-bold text-[#B45309]"
                          >
                            <AlertTriangle className="h-3 w-3" />
                            {flag}
                          </span>
                        ))}
                      </div>
                    )}
                  </div>
                </div>
              </div>

              {/* Phase 4: Traction & Financial Terms */}
              <div
                id="phase-4"
                className="scroll-mt-24 rounded-[22px] border border-white/80 bg-white/90 p-5 shadow-xs backdrop-blur-xl"
              >
                <div className="flex items-center gap-2.5 border-b border-[#E2E8F0]/80 pb-3.5">
                  <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#FFF7ED] text-[#EA580C]">
                    <TrendingUp className="h-4 w-4" />
                  </span>
                  <div>
                    <div className="text-[10px] font-bold tracking-wider text-[#EA580C] uppercase">
                      Phase 4
                    </div>
                    <h3 className="text-sm font-extrabold text-[#1A1A1A]">
                      Traction &amp; Financial Terms
                    </h3>
                  </div>
                </div>

                <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
                  <InfoTile label="Current Stage" value={activeStartup.currentStage || 'Not specified'} />
                  <InfoTile label="Monthly Revenue" value={activeStartup.monthlyRevenue ?? 'Pre-revenue'} mono />
                  <InfoTile
                    label="Customer Count"
                    value={
                      typeof activeStartup.customerCount === 'number'
                        ? activeStartup.customerCount.toLocaleString()
                        : '—'
                    }
                    mono
                  />
                  <InfoTile label="Target Raise" value={formatCurrency(activeStartup.targetAmount)} mono />
                  <InfoTile label="Equity Offered" value={`${activeStartup.equityOffered}%`} mono />
                  <InfoTile label="Valuation" value={formatCurrency(activeStartup.valuation)} mono />
                </div>

                <div className="mt-4 rounded-xl border border-[#E2E8F0]/80 bg-[#FAFAFB] p-4">
                  <div className="mb-3 text-xs font-bold text-[#334155]">Use of Funds Allocation</div>
                  {useOfFundsEntries.length === 0 ? (
                    <p className="text-xs text-[#64748B]">No use-of-funds breakdown submitted.</p>
                  ) : (
                    <div className="space-y-2.5">
                      {useOfFundsEntries.map(([bucket, pct]) => (
                        <div key={bucket}>
                          <div className="mb-1 flex items-center justify-between text-xs">
                            <span className="font-semibold text-[#334155]">
                              {formatKeyLabel(bucket)}
                            </span>
                            <span className="font-mono-num font-bold text-[#1A1A1A]">{pct}%</span>
                          </div>
                          <div className="h-2 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                            <div
                              className="h-full rounded-full bg-gradient-to-r from-[#1A1A1A] to-[#3B82F6]"
                              style={{ width: `${Math.min(100, Math.max(0, pct))}%` }}
                            />
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              </div>

              {/* Phase 5: Funding Round & Escrow Readiness */}
              <div
                id="phase-5"
                className="scroll-mt-24 rounded-[22px] border border-white/80 bg-white/90 p-5 shadow-xs backdrop-blur-xl"
              >
                <div className="flex items-center gap-2.5 border-b border-[#E2E8F0]/80 pb-3.5">
                  <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#ECFEFF] text-[#0891B2]">
                    <Layers className="h-4 w-4" />
                  </span>
                  <div>
                    <div className="text-[10px] font-bold tracking-wider text-[#0891B2] uppercase">
                      Phase 5
                    </div>
                    <h3 className="text-sm font-extrabold text-[#1A1A1A]">
                      Funding Rounds &amp; Escrow Readiness
                    </h3>
                  </div>
                </div>

                {/* Escrow Summary Strip */}
                <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
                  <InfoTile label="Cleared Capital" value={formatCurrency(totalClearedCapital)} mono />
                  <InfoTile
                    label="Confirmed Stakes"
                    value={String(approvedInvestments.length)}
                    mono
                  />
                  <InfoTile
                    label="Pending Review"
                    value={String(underReviewInvestments.length)}
                    mono
                  />
                  <InfoTile
                    label="Payment Rails"
                    value={`${safepayCount} Safepay • ${manualCount} Manual`}
                    icon={<CreditCard className="h-3.5 w-3.5 text-[#64748B]" />}
                  />
                </div>

                <div className="mt-4 space-y-2.5">
                  {startupRounds.length === 0 ? (
                    <div className="rounded-xl border border-dashed border-[#CBD5E1] bg-[#FAFAFB] p-4 text-xs text-[#64748B]">
                      No funding rounds launched yet. Once approved, the verified founder can launch a funding round directly from the Founder Dashboard.
                    </div>
                  ) : (
                    startupRounds.map((r) => {
                      const pct = calculateRoundProgress(r);
                      const live = isRoundOpen(r);
                      return (
                        <div
                          key={r.id}
                          className="rounded-xl border border-[#E2E8F0] bg-[#FAFAFB] p-4"
                        >
                          <div className="flex flex-wrap items-center justify-between gap-2">
                            <div>
                              <div className="flex items-center gap-2">
                                <span className="text-xs font-extrabold text-[#1A1A1A]">
                                  {r.title}
                                </span>
                                <span
                                  className={`rounded-full px-2 py-0.5 text-[10px] font-bold capitalize ${
                                    live
                                      ? 'bg-[#DBEAFE] text-[#1D4ED8]'
                                      : r.status === 'funded'
                                        ? 'bg-[#DCFCE7] text-[#15803D]'
                                        : 'bg-[#E2E8F0] text-[#475569]'
                                  }`}
                                >
                                  {live ? 'Live' : r.status}
                                </span>
                              </div>
                              <div className="mt-1 text-[11px] text-[#64748B]">
                                Min Ticket {formatCurrency(r.minInvestment)} • Equity{' '}
                                {r.equityOffered ?? activeStartup.equityOffered}% • Deadline{' '}
                                {formatDate(r.deadline)} • {r.investorCount} investors
                              </div>
                            </div>
                            <div className="font-mono-num text-xs font-extrabold text-[#1A1A1A]">
                              {formatCurrency(r.raisedAmount)}{' '}
                              <span className="font-normal text-[#64748B]">
                                / {formatCurrency(r.targetAmount)} ({pct}%)
                              </span>
                            </div>
                          </div>
                          <div className="mt-2.5 h-2 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                            <div
                              className="h-full rounded-full bg-[#3B82F6]"
                              style={{ width: `${pct}%` }}
                            />
                          </div>
                        </div>
                      );
                    })
                  )}
                </div>
              </div>

              {/* Phase 6: Profit Distribution & Moderation Decision */}
              <div
                id="phase-6"
                className="scroll-mt-24 rounded-[22px] border border-white/80 bg-white/90 p-5 shadow-xs backdrop-blur-xl"
              >
                <div className="flex items-center gap-2.5 border-b border-[#E2E8F0]/80 pb-3.5">
                  <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#ECFDF5] text-[#00A87E]">
                    <Coins className="h-4 w-4" />
                  </span>
                  <div>
                    <div className="text-[10px] font-bold tracking-wider text-[#00A87E] uppercase">
                      Phase 6
                    </div>
                    <h3 className="text-sm font-extrabold text-[#1A1A1A]">
                      Profit Distribution &amp; Admin Decision
                    </h3>
                  </div>
                </div>

                <div className="mt-4 grid gap-3 sm:grid-cols-3">
                  <InfoTile
                    label="Available Profit Pool"
                    value={formatCurrency(activeStartup.availableProfitPoolUsd ?? 0)}
                    mono
                  />
                  <InfoTile
                    label="Total Distributed"
                    value={formatCurrency(totalDistributedUsd)}
                    mono
                  />
                  <InfoTile
                    label="Distributions Completed"
                    value={`${totalDistributionsCount} cycle${totalDistributionsCount === 1 ? '' : 's'}`}
                    icon={<Wallet className="h-3.5 w-3.5 text-[#64748B]" />}
                  />
                </div>

                {(activeStartup.adminNotes || activeStartup.rejectionReason) && (
                  <div className="mt-4 rounded-xl border border-[#E2E8F0] bg-[#FAFAFB] px-4 py-3 text-xs text-[#334155]">
                    <span className="font-bold text-[#1A1A1A]">Previous Review Note: </span>
                    {activeStartup.adminNotes ?? activeStartup.rejectionReason}
                  </div>
                )}

                {/* Moderation Controls */}
                <div className="mt-5 rounded-2xl border border-[#E2E8F0] bg-[#FAFAFB] p-4">
                  <label
                    htmlFor="admin-review-notes"
                    className="mb-1.5 block text-xs font-bold text-[#1A1A1A]"
                  >
                    Admin Moderation Notes / Decision Reason
                  </label>
                  <textarea
                    id="admin-review-notes"
                    rows={3}
                    value={adminNote}
                    onChange={(e) => setAdminNote(e.target.value)}
                    placeholder="Add feedback for the founder (required when requesting changes or rejecting)..."
                    className="w-full resize-none rounded-xl border border-[#E2E8F0] bg-white px-3.5 py-2.5 text-xs text-[#1A1A1A] placeholder:text-[#94A3B8] focus:border-[#3B82F6] focus:outline-none"
                  />

                  {feedback && (
                    <div
                      className={`mt-3 flex items-center gap-2 rounded-xl border px-3 py-2 text-xs font-semibold ${
                        feedback.type === 'success'
                          ? 'border-[#16A34A]/25 bg-[#F0FDF4] text-[#15803D]'
                          : feedback.type === 'error'
                            ? 'border-[#DC2626]/25 bg-[#FEF2F2] text-[#B91C1C]'
                            : 'border-[#D97706]/25 bg-[#FFFBEB] text-[#B45309]'
                      }`}
                    >
                      {feedback.type === 'success' ? (
                        <CheckCircle2 className="h-4 w-4 shrink-0" />
                      ) : feedback.type === 'error' ? (
                        <XCircle className="h-4 w-4 shrink-0" />
                      ) : (
                        <AlertTriangle className="h-4 w-4 shrink-0" />
                      )}
                      <span>{feedback.text}</span>
                    </div>
                  )}

                  {/* Frameless professional icon-only action buttons per Admin UI convention */}
                  <div className="mt-4 flex flex-wrap items-center justify-between gap-3 border-t border-[#E2E8F0]/80 pt-3.5">
                    <span className="text-[11px] font-medium text-[#64748B]">
                      Hover an icon to view decision action
                    </span>
                    <div className="flex items-center gap-5">
                      <button
                        type="button"
                        onClick={() => handleModeration('approved')}
                        title="Approve startup"
                        aria-label="Approve startup"
                        className="inline-flex items-center justify-center p-1 text-[#16A34A] transition hover:scale-110 hover:text-[#15803D]"
                      >
                        <CheckCircle2 className="h-6 w-6" />
                      </button>

                      <button
                        type="button"
                        onClick={() => handleModeration('changes_requested')}
                        title="Request changes from founder"
                        aria-label="Request changes from founder"
                        className="inline-flex items-center justify-center p-1 text-[#EA580C] transition hover:scale-110 hover:text-[#C2410C]"
                      >
                        <MessageSquareWarning className="h-6 w-6" />
                      </button>

                      {activeStartup.status === 'suspended' ? (
                        <button
                          type="button"
                          onClick={() => handleModeration('approved')}
                          title="Reactivate startup"
                          aria-label="Reactivate startup"
                          className="inline-flex items-center justify-center p-1 text-[#0891B2] transition hover:scale-110 hover:text-[#0E7490]"
                        >
                          <PlayCircle className="h-6 w-6" />
                        </button>
                      ) : (
                        <button
                          type="button"
                          onClick={() => handleModeration('suspended')}
                          title="Pause / suspend startup"
                          aria-label="Pause or suspend startup"
                          className="inline-flex items-center justify-center p-1 text-[#D97706] transition hover:scale-110 hover:text-[#B45309]"
                        >
                          <PauseCircle className="h-6 w-6" />
                        </button>
                      )}

                      <button
                        type="button"
                        onClick={() => handleModeration('rejected')}
                        title="Reject startup"
                        aria-label="Reject startup"
                        className="inline-flex items-center justify-center p-1 text-[#DC2626] transition hover:scale-110 hover:text-[#991B1B]"
                      >
                        <XCircle className="h-6 w-6" />
                      </button>
                    </div>
                  </div>
                </div>
              </div>
            </>
          )}
        </section>
      </div>
    </div>
  );
};

const InfoTile: React.FC<{
  label: string;
  value: string;
  mono?: boolean;
  title?: string;
  icon?: React.ReactNode;
}> = ({ label, value, mono, title, icon }) => (
  <div className="rounded-xl border border-[#E2E8F0]/80 bg-[#FAFAFB] px-3.5 py-2.5">
    <div className="text-[10px] font-bold tracking-wider text-[#64748B] uppercase">{label}</div>
    <div
      title={title ?? value}
      className={`mt-1 flex items-center gap-1.5 truncate text-xs font-bold text-[#1A1A1A] ${
        mono ? 'font-mono-num' : ''
      }`}
    >
      {icon}
      <span className="truncate">{value}</span>
    </div>
  </div>
);

const DocChip: React.FC<{ label: string; fileName?: string }> = ({ label, fileName }) => (
  <div
    className={`flex items-center justify-between gap-2 rounded-xl border px-3 py-2 text-xs ${
      fileName
        ? 'border-[#BBF7D0] bg-[#F0FDF4] text-[#15803D]'
        : 'border-[#E2E8F0] bg-[#FAFAFB] text-[#64748B]'
    }`}
  >
    <span className="inline-flex min-w-0 items-center gap-1.5 font-semibold">
      <FileText className="h-3.5 w-3.5 shrink-0" />
      <span className="truncate">{label}</span>
    </span>
    <span className="truncate text-[10px] font-bold">
      {fileName ? fileName : 'On file / Not uploaded'}
    </span>
  </div>
);
