import React, { useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import {
  ArrowLeft,
  Building2,
  CheckCircle2,
  ExternalLink,
  Globe,
  MapPin,
  Search,
  ShieldCheck,
  Users,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import {
  calculateOwnershipBasisPoints,
  calculateOwnershipPercent,
  calculateRoundProgress,
  formatCurrency,
  isRoundOpen,
} from '../utils/calculators';
import type { FundingRoundModel } from '../types/funderaa';
import { TxHashBadge } from '../components/TxHashBadge';

export const StartupsPage: React.FC = () => {
  const { startupId } = useParams();
  const navigate = useNavigate();
  const { currentUser, startups, rounds, investments, submitInvestment } = useApp();

  const [query, setQuery] = useState('');
  const [industryFilter, setIndustryFilter] = useState('All');

  // Invest Modal State
  const [selectedRound, setSelectedRound] = useState<FundingRoundModel | null>(null);
  const [amountInput, setAmountInput] = useState('5000');
  const [paymentMethod, setPaymentMethod] = useState<'manual_bank' | 'easypaisa' | 'stripe_card'>(
    'manual_bank',
  );
  const [paymentRef, setPaymentRef] = useState('HBL-TXN-2026-901');
  const [investSuccessMsg, setInvestSuccessMsg] = useState<string | null>(null);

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

    const handleInvestSubmit = (e: React.FormEvent) => {
      e.preventDefault();
      if (!selectedRound || amountNum < selectedRound.minInvestment) return;
      const created = submitInvestment({
        roundId: selectedRound.id,
        amount: amountNum,
        paymentMethod,
        paymentReference: paymentRef.trim() || `REF-${Date.now()}`,
      });
      if (created) {
        setInvestSuccessMsg(
          created.paymentStatus === 'approved'
            ? `Investment confirmed & recorded on Sepolia (${created.blockchainTxHash?.slice(0, 14)}...).`
            : `Escrow submission (${created.paymentReference}) queued for admin verification.`,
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
        <div className="rounded-[20px] border border-[#E2E8F0] bg-white p-6 lg:p-8">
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

            <div className="rounded-2xl border border-[#E2E8F0] bg-[#F8FAFC] px-5 py-4 text-right">
              <div className="text-[11px] font-bold text-[#64748B] uppercase">Valuation</div>
              <div className="font-mono-num mt-0.5 text-2xl font-extrabold text-[#0F172A]">
                {formatCurrency(startup.valuation)}
              </div>
              <div className="mt-1 text-xs font-semibold text-[#1A73E8]">
                {startup.equityOffered}% Equity Offered
              </div>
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

        {/* Funding Rounds for this Startup */}
        <section className="space-y-4">
          <h2 className="text-lg font-extrabold text-[#0F172A]">Funding Rounds</h2>
          {startupRounds.length === 0 ? (
            <div className="rounded-2xl border border-[#E2E8F0] bg-white p-6 text-sm text-[#64748B]">
              No funding rounds launched for this startup yet.
            </div>
          ) : (
            <div className="grid gap-4 md:grid-cols-2">
              {startupRounds.map((round) => {
                const pct = calculateRoundProgress(round);
                const open = isRoundOpen(round);
                return (
                  <div
                    key={round.id}
                    className="rounded-2xl border border-[#E2E8F0] bg-white p-6 shadow-xs"
                  >
                    <div className="flex items-start justify-between gap-2">
                      <div>
                        <span
                          className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold uppercase ${
                            open
                              ? 'bg-[#E6FBF5] text-[#00A87E]'
                              : 'bg-[#F1F5F9] text-[#64748B]'
                          }`}
                        >
                          {round.status}
                        </span>
                        <h3 className="mt-2 text-base font-bold text-[#0F172A]">{round.title}</h3>
                      </div>
                      <div className="text-right text-xs text-[#64748B]">
                        Min: <strong className="text-[#0F172A]">{formatCurrency(round.minInvestment)}</strong>
                      </div>
                    </div>

                    <div className="mt-4">
                      <div className="flex justify-between text-xs font-semibold">
                        <span className="font-mono-num text-[#0F172A]">
                          {formatCurrency(round.raisedAmount)} raised
                        </span>
                        <span className="font-mono-num text-[#64748B]">
                          Goal {formatCurrency(round.targetAmount)} ({pct.toFixed(1)}%)
                        </span>
                      </div>
                      <div className="mt-2 h-2.5 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                        <div
                          className="h-full rounded-full bg-gradient-to-r from-[#1A73E8] to-[#00C896]"
                          style={{ width: `${pct}%` }}
                        />
                      </div>
                    </div>

                    <div className="mt-5 flex items-center justify-between">
                      <span className="text-xs text-[#64748B]">
                        {round.investorCount} investors
                      </span>
                      {open && (
                        <button
                          type="button"
                          onClick={() => {
                            setSelectedRound(round);
                            setAmountInput(String(round.minInvestment * 2));
                          }}
                          className="rounded-[10px] bg-[#1A73E8] px-4 py-2 text-xs font-bold text-white transition hover:bg-[#1557B0]"
                        >
                          Invest in Round
                        </button>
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

        {/* Invest Modal */}
        {selectedRound && (
          <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-xs">
            <form
              onSubmit={handleInvestSubmit}
              className="w-full max-w-lg rounded-2xl bg-white p-6 shadow-2xl"
            >
              <h3 className="text-lg font-extrabold text-[#0F172A]">
                Invest in {selectedRound.startupName}
              </h3>
              <p className="mt-0.5 text-xs text-[#64748B]">{selectedRound.title}</p>

              <div className="mt-5">
                <label className="mb-1.5 block text-xs font-semibold text-[#475569]">
                  Investment Amount (USD) — Min {formatCurrency(selectedRound.minInvestment)}
                </label>
                <input
                  type="number"
                  min={selectedRound.minInvestment}
                  step={100}
                  value={amountInput}
                  onChange={(e) => setAmountInput(e.target.value)}
                  className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-base font-bold text-[#0F172A] focus:border-[#1A73E8] focus:outline-none"
                />
              </div>

              {/* Live Ownership Preview */}
              <div className="mt-4 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-3.5">
                <div className="flex items-center justify-between text-xs">
                  <span className="text-[#64748B]">Estimated Round Stake</span>
                  <span className="font-mono-num font-extrabold text-[#1A73E8]">
                    {estOwnership.toFixed(2)}% ({estBps} bps)
                  </span>
                </div>
              </div>

              <div className="mt-4">
                <label className="mb-1.5 block text-xs font-semibold text-[#475569]">
                  Payment Rail
                </label>
                <div className="grid grid-cols-3 gap-2">
                  {[
                    { id: 'manual_bank', label: 'Bank Escrow' },
                    { id: 'easypaisa', label: 'EasyPaisa' },
                    { id: 'stripe_card', label: 'Instant Card' },
                  ].map((m) => (
                    <button
                      key={m.id}
                      type="button"
                      onClick={() => setPaymentMethod(m.id as typeof paymentMethod)}
                      className={`rounded-xl border px-2.5 py-2 text-xs font-bold transition ${
                        paymentMethod === m.id
                          ? 'border-[#1A73E8] bg-[#E8F0FE] text-[#1A73E8]'
                          : 'border-[#E2E8F0] text-[#475569]'
                      }`}
                    >
                      {m.label}
                    </button>
                  ))}
                </div>
              </div>

              {paymentMethod !== 'stripe_card' && (
                <div className="mt-4">
                  <label className="mb-1.5 block text-xs font-semibold text-[#475569]">
                    Transfer Reference / Receipt ID
                  </label>
                  <input
                    type="text"
                    value={paymentRef}
                    onChange={(e) => setPaymentRef(e.target.value)}
                    className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2 text-xs text-[#0F172A] focus:border-[#1A73E8] focus:outline-none"
                  />
                  <p className="mt-1 text-[11px] text-[#64748B]">
                    Manual escrow transfers are verified by Admin before minting your Sepolia
                    receipt.
                  </p>
                </div>
              )}

              <div className="mt-6 flex justify-end gap-2.5">
                <button
                  type="button"
                  onClick={() => setSelectedRound(null)}
                  className="rounded-[10px] border border-[#E2E8F0] px-4 py-2 text-xs font-semibold text-[#475569]"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={amountNum < selectedRound.minInvestment}
                  className="rounded-[10px] bg-[#1A73E8] px-5 py-2 text-xs font-bold text-white disabled:opacity-50"
                >
                  Confirm Investment
                </button>
              </div>
            </form>
          </div>
        )}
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

      <div className="grid gap-5 md:grid-cols-2 lg:grid-cols-3">
        {filtered.map((startup) => {
          const activeRound = rounds.find((r) => r.startupId === startup.id && isRoundOpen(r));
          return (
            <div
              key={startup.id}
              onClick={() => navigate(`/startups/${startup.id}`)}
              className="flex cursor-pointer flex-col justify-between rounded-[20px] border border-[#E2E8F0] bg-white p-6 shadow-xs transition hover:-translate-y-0.5 hover:border-[#1A73E8]/50 hover:shadow-md"
            >
              <div>
                <div className="flex items-center justify-between gap-2">
                  <span className="rounded-md bg-[#E8F0FE] px-2.5 py-1 text-[11px] font-bold text-[#1A73E8]">
                    {startup.startupNumber}
                  </span>
                  <span className="text-[11px] font-semibold text-[#64748B]">
                    {startup.currentStage}
                  </span>
                </div>
                <h3 className="mt-3 text-lg font-extrabold text-[#0F172A]">{startup.name}</h3>
                <p className="mt-1.5 line-clamp-3 text-xs leading-relaxed text-[#64748B]">
                  {startup.description}
                </p>
              </div>

              <div className="mt-5 border-t border-[#E2E8F0] pt-4">
                {activeRound ? (
                  <div>
                    <div className="flex justify-between text-[11px] font-semibold">
                      <span className="text-[#00A87E]">Live Round</span>
                      <span className="font-mono-num text-[#0F172A]">
                        {formatCurrency(activeRound.raisedAmount)} /{' '}
                        {formatCurrency(activeRound.targetAmount)}
                      </span>
                    </div>
                    <div className="mt-1.5 h-1.5 w-full overflow-hidden rounded-full bg-[#F1F5F9]">
                      <div
                        className="h-full rounded-full bg-[#00C896]"
                        style={{ width: `${calculateRoundProgress(activeRound)}%` }}
                      />
                    </div>
                  </div>
                ) : (
                  <div className="flex items-center justify-between text-xs text-[#64748B]">
                    <span>Valuation</span>
                    <span className="font-mono-num font-bold text-[#0F172A]">
                      {formatCurrency(startup.valuation)}
                    </span>
                  </div>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
};
