import React, { useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import {
  CheckCircle2,
  Clock,
  Receipt,
  TrendingUp,
  Wallet,
  XCircle,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { formatCurrency, formatRelativeTime, isApprovedInvestment } from '../utils/calculators';
import type { InvestmentModel } from '../types/funderaa';
import { TxHashBadge } from '../components/TxHashBadge';

export const MyInvestmentsPage: React.FC = () => {
  const { currentUser, investments, submitProfitClaim } = useApp();
  const [searchParams, setSearchParams] = useSearchParams();
  const paymentRailParam = searchParams.get('payment');
  const paymentStatusParam = searchParams.get('status');
  const trackerParam = searchParams.get('tracker');
  const [claimTarget, setClaimTarget] = useState<InvestmentModel | null>(null);
  const [payoutMethod, setPayoutMethod] = useState('Bank Transfer (IBAN)');
  const [bankName, setBankName] = useState('');
  const [accountTitle, setAccountTitle] = useState(currentUser?.displayName ?? '');
  const [accountNumber, setAccountNumber] = useState('');

  if (!currentUser) return null;

  const myInvestments = investments.filter((i) => i.investorId === currentUser.uid);
  const approved = myInvestments.filter(isApprovedInvestment);

  const totalInvested = approved.reduce((sum, i) => sum + i.amount, 0);
  const totalProfit = approved.reduce((sum, i) => sum + (i.profitAmountUsd ?? 0), 0);
  const distributedCount = approved.filter(
    (i) =>
      i.distributionStatus === 'distributed' ||
      i.distributionStatus === 'released' ||
      i.distributionStatus === 'recorded_on_chain',
  ).length;

  const handleClaimSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!claimTarget || !accountTitle.trim() || !accountNumber.trim()) return;
    submitProfitClaim(claimTarget.id, {
      method: payoutMethod,
      bankName: bankName.trim() || undefined,
      accountTitle: accountTitle.trim(),
      accountNumber: accountNumber.trim(),
    });
    setClaimTarget(null);
    setAccountNumber('');
    setBankName('');
  };

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-extrabold tracking-tight text-[#0F172A]">
          Portfolio &amp; Profit Analytics
        </h1>
        <p className="mt-1 text-sm text-[#64748B]">
          Verified investments, ownership basis points, Sepolia receipts, and profit claims.
        </p>
      </div>

      {paymentRailParam === 'safepay' && paymentStatusParam === 'success' && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
          <div className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4 shrink-0" />
            <span>
              Safepay checkout completed
              {trackerParam ? ` (Tracker: ${trackerParam})` : ''}. Your investment moves into escrow
              once Safepay&apos;s verified webhook confirms settlement.
            </span>
          </div>
          <button
            type="button"
            onClick={() => setSearchParams({})}
            className="text-[11px] underline"
          >
            Dismiss
          </button>
        </div>
      )}

      {paymentRailParam === 'safepay' && paymentStatusParam === 'cancelled' && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-amber-200 bg-amber-50 px-4 py-3 text-xs font-semibold text-amber-800">
          <div className="flex items-center gap-2">
            <XCircle className="h-4 w-4 shrink-0" />
            <span>
              Safepay checkout was cancelled. No funds were captured—you can retry or submit a
              Manual Payment Proof.
            </span>
          </div>
          <button
            type="button"
            onClick={() => setSearchParams({})}
            className="text-[11px] underline"
          >
            Dismiss
          </button>
        </div>
      )}

      {/* Summary Strip */}
      <div className="grid gap-4 sm:grid-cols-3">
        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="flex items-center gap-2 text-xs font-semibold text-[#64748B]">
            <Wallet className="h-4 w-4 text-[#1A73E8]" />
            <span>Total Approved Invested</span>
          </div>
          <div className="font-mono-num mt-2 text-2xl font-extrabold text-[#0F172A]">
            {formatCurrency(totalInvested)}
          </div>
        </div>

        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="flex items-center gap-2 text-xs font-semibold text-[#64748B]">
            <TrendingUp className="h-4 w-4 text-[#00C896]" />
            <span>Declared / Earned Profit</span>
          </div>
          <div className="font-mono-num mt-2 text-2xl font-extrabold text-[#16A34A]">
            {formatCurrency(totalProfit)}
          </div>
        </div>

        <div className="rounded-2xl border border-[#E2E8F0] bg-white p-5">
          <div className="flex items-center gap-2 text-xs font-semibold text-[#64748B]">
            <Receipt className="h-4 w-4 text-purple-600" />
            <span>Verified Payouts On-Chain</span>
          </div>
          <div className="font-mono-num mt-2 text-2xl font-extrabold text-[#0F172A]">
            {distributedCount}
          </div>
        </div>
      </div>

      {/* Investment Activity Cards */}
      <section className="space-y-4">
        <h2 className="text-lg font-extrabold text-[#0F172A]">Investment Activity</h2>
        {myInvestments.length === 0 ? (
          <div className="rounded-2xl border border-[#E2E8F0] bg-white p-8 text-center text-sm text-[#64748B]">
            No investments recorded yet for this account. Explore the Funding Marketplace to invest.
          </div>
        ) : (
          <div className="grid gap-4 md:grid-cols-2">
            {myInvestments.map((inv) => {
              const profitAvailable = inv.distributionStatus === 'profit_available';
              const claimPending = inv.distributionStatus === 'claim_requested';
              const paidOnChain =
                inv.distributionStatus === 'released' ||
                inv.distributionStatus === 'recorded_on_chain';

              return (
                <div
                  key={inv.id}
                  className="flex flex-col justify-between rounded-2xl border border-[#E2E8F0] bg-white p-5 shadow-xs"
                >
                  <div>
                    <div className="flex items-start justify-between gap-3">
                      <div>
                        <h3 className="text-base font-extrabold text-[#0F172A]">
                          {inv.startupName}
                        </h3>
                        <p className="text-xs text-[#64748B]">{inv.roundTitle}</p>
                      </div>
                      <span
                        className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold uppercase ${
                          inv.paymentStatus === 'approved'
                            ? 'bg-[#F0FDF4] text-[#16A34A]'
                            : inv.paymentStatus === 'rejected'
                              ? 'bg-[#FEF2F2] text-[#EF4444]'
                              : 'bg-[#FFF8E1] text-[#D97706]'
                        }`}
                      >
                        {inv.paymentStatus.replace('_', ' ')}
                      </span>
                    </div>

                    <div className="mt-4 grid grid-cols-2 gap-3 rounded-xl bg-[#F8FAFC] p-3.5 text-xs">
                      <div>
                        <div className="text-[#64748B]">Amount Invested</div>
                        <div className="font-mono-num mt-0.5 font-extrabold text-[#0F172A]">
                          {formatCurrency(inv.amount)}
                        </div>
                      </div>
                      <div>
                        <div className="text-[#64748B]">Ownership Stake</div>
                        <div className="font-mono-num mt-0.5 font-extrabold text-[#1A73E8]">
                          {inv.ownershipPercent != null ? `${inv.ownershipPercent}%` : 'Pending'}
                        </div>
                      </div>
                    </div>

                    {inv.paymentStatus === 'approved' && inv.blockchainTxHash && (
                      <div className="mt-3">
                        <TxHashBadge txHash={inv.blockchainTxHash} />
                      </div>
                    )}
                  </div>

                  {/* Profit Distribution Actions */}
                  <div className="mt-4 border-t border-[#E2E8F0] pt-3.5">
                    {profitAvailable && (
                      <div className="flex items-center justify-between gap-3 rounded-xl bg-[#E6FBF5] px-3.5 py-2.5">
                        <div>
                          <div className="text-[11px] font-bold text-[#00A87E] uppercase">
                            Profit Available
                          </div>
                          <div className="font-mono-num text-sm font-extrabold text-[#0F172A]">
                            {formatCurrency(inv.profitAmountUsd ?? 0)}
                          </div>
                        </div>
                        <button
                          type="button"
                          onClick={() => setClaimTarget(inv)}
                          className="rounded-lg bg-[#00C896] px-3 py-1.5 text-xs font-bold text-white hover:bg-[#00A87E]"
                        >
                          Request Withdrawal
                        </button>
                      </div>
                    )}

                    {claimPending && (
                      <div className="space-y-1.5 rounded-xl border border-[#FDE68A] bg-[#FFFBEB] p-3 text-xs">
                        <div className="flex items-center justify-between gap-2">
                          <span className="inline-flex items-center gap-1.5 font-bold text-[#B45309]">
                            <Clock className="h-4 w-4" />
                            Withdrawal Requested ({formatCurrency(inv.profitAmountUsd ?? 0)})
                          </span>
                          <span className="rounded-full bg-[#FEF3C7] px-2 py-0.5 text-[10px] font-bold text-[#B45309]">
                            Awaiting Admin Verification
                          </span>
                        </div>
                        {inv.investorPayoutDetails && (
                          <div className="text-[11px] text-[#78350F]">
                            {inv.investorPayoutDetails.method} •{' '}
                            {inv.investorPayoutDetails.accountTitle} (
                            <span className="font-mono-num">
                              {inv.investorPayoutDetails.accountNumber}
                            </span>
                            )
                          </div>
                        )}
                      </div>
                    )}

                    {paidOnChain && (
                      <div className="space-y-2.5 text-xs">
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div className="flex items-center gap-2">
                            <span className="inline-flex items-center gap-1 rounded-full bg-[#DCFCE7] px-2.5 py-0.5 text-[11px] font-bold text-[#15803D]">
                              <CheckCircle2 className="h-3.5 w-3.5" />
                              Released
                            </span>
                            <span className="font-mono-num font-bold text-[#0F172A]">
                              {formatCurrency(inv.profitAmountUsd ?? 0)}
                            </span>
                          </div>
                          <span className="font-mono-num text-[11px] text-[#64748B]">
                            Ref: {inv.distributionPayoutReference}
                          </span>
                        </div>
                        {inv.distributionTxHash && (
                          <TxHashBadge
                            txHash={inv.distributionTxHash}
                            label="Profit Distribution Trx Hash (Sepolia)"
                          />
                        )}
                      </div>
                    )}

                    {!profitAvailable && !claimPending && !paidOnChain && (
                      <div className="flex flex-wrap items-center justify-between gap-2 text-[11px] text-[#64748B]">
                        <span className="inline-flex items-center gap-1.5">
                          {inv.paymentRail === 'safepay' && (
                            <span className="rounded-full border border-[#DBEAFE] bg-[#EFF6FF] px-2 py-0.5 text-[10px] font-bold text-[#1D4ED8] uppercase">
                              Safepay
                            </span>
                          )}
                          <span className="font-mono-num">
                            {inv.trackerToken ? `Tracker: ${inv.trackerToken}` : `Ref: ${inv.paymentReference}`}
                          </span>
                        </span>
                        <span>{formatRelativeTime(inv.createdAt)}</span>
                      </div>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </section>

      {/* Claim Profit Modal (Frosted Glass Bottom Sheet on Mobile) */}
      {claimTarget && (
        <div className="fixed inset-0 z-50 flex items-end justify-center bg-[#0F172A]/35 p-0 backdrop-blur-sm sm:items-center sm:p-4">
          <form
            onSubmit={handleClaimSubmit}
            className="max-h-[92dvh] w-full max-w-md overflow-y-auto rounded-t-[28px] border border-white/80 bg-white/82 px-5 pt-3 pb-[max(1.5rem,env(safe-area-inset-bottom))] shadow-[0_28px_70px_-18px_rgba(15,23,42,0.22),inset_0_1px_0_rgba(255,255,255,0.95)] backdrop-blur-2xl backdrop-saturate-[1.35] sm:rounded-[28px] sm:p-6"
          >
            <div className="mx-auto mb-3 h-1 w-10 rounded-full bg-black/15 sm:hidden" />
            <h3 className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[20px] font-semibold tracking-[-0.03em] text-[#1A1A1A]">
              Request Profit Withdrawal
            </h3>
            <p className="mt-1 text-xs text-[#525A66]">
              {claimTarget.startupName} — Distributable Share:{' '}
              <strong className="text-[#16A34A]">
                {formatCurrency(claimTarget.profitAmountUsd ?? 0)}
              </strong>
            </p>

            <div className="mt-4 space-y-3.5">
              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-medium text-[#374151]">
                    Payout Method
                  </label>
                  <select
                    value={payoutMethod}
                    onChange={(e) => setPayoutMethod(e.target.value)}
                    className="min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/65 px-3 py-2 text-xs text-[#1A1A1A]"
                  >
                    <option value="Bank Transfer (IBAN)">Bank Transfer (IBAN)</option>
                    <option value="EasyPaisa">EasyPaisa Mobile Account</option>
                    <option value="JazzCash">JazzCash Mobile Account</option>
                    <option value="Sepolia / USDC Wallet">Sepolia / USDC Wallet</option>
                  </select>
                </div>
                <div>
                  <label className="mb-1 block text-xs font-medium text-[#374151]">
                    Bank / Wallet Name
                  </label>
                  <input
                    type="text"
                    value={bankName}
                    onChange={(e) => setBankName(e.target.value)}
                    placeholder="e.g. HBL / Meezan"
                    className="min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/65 px-3 py-2 text-xs text-[#1A1A1A]"
                  />
                </div>
              </div>
              <div>
                <label className="mb-1 block text-xs font-medium text-[#374151]">
                  Account Title
                </label>
                <input
                  type="text"
                  required
                  value={accountTitle}
                  onChange={(e) => setAccountTitle(e.target.value)}
                  className="min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/65 px-3 py-2 text-xs text-[#1A1A1A]"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-medium text-[#374151]">
                  IBAN / Account Number / Wallet Address
                </label>
                <input
                  type="text"
                  required
                  value={accountNumber}
                  onChange={(e) => setAccountNumber(e.target.value)}
                  placeholder="PK36HABB0001234567890123"
                  className="font-mono-num min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/65 px-3 py-2 text-xs text-[#1A1A1A]"
                />
              </div>
            </div>

            <div className="mt-6 flex flex-col-reverse gap-2.5 sm:flex-row sm:justify-end">
              <button
                type="button"
                onClick={() => setClaimTarget(null)}
                className="min-h-[46px] rounded-full border border-black/[0.1] bg-white/65 px-5 py-2.5 text-xs font-semibold text-[#374151]"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="min-h-[46px] rounded-full bg-[#1A1A1A] px-6 py-2.5 text-xs font-semibold text-white shadow-[0_12px_24px_-8px_rgba(0,0,0,0.3)]"
              >
                Request Withdrawal
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};
