import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  ArrowUpRight,
  CheckCircle2,
  Clock,
  Coins,
  Mail,
  PieChart,
  ReceiptText,
  TrendingUp,
  UserCheck,
  Wallet,
  X,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import {
  calculateRoundProgress,
  formatCurrency,
  formatShortAddress,
  isApprovedInvestment,
  isRoundOpen,
  isValidEthAddress,
} from '../utils/calculators';
import type { InvestmentModel } from '../types/funderaa';
import { TxHashBadge } from '../components/TxHashBadge';
import { StartupCard } from '../components/StartupCard';

export const InvestorDashboard: React.FC = () => {
  const {
    currentUser,
    rounds,
    startups,
    investments,
    updateProfile,
    submitProfitClaim,
    dismissProfitPopup,
  } = useApp();
  const navigate = useNavigate();

  const [walletModalOpen, setWalletModalOpen] = useState(false);
  const [walletInput, setWalletInput] = useState(currentUser?.walletAddress ?? '');
  const [walletError, setWalletError] = useState<string | null>(null);

  // Profit Popup & Withdrawal Request state
  const [manualPopupInvestmentId, setManualPopupInvestmentId] = useState<string | null>(null);
  const [payoutMethod, setPayoutMethod] = useState('Bank Transfer (IBAN)');
  const [bankName, setBankName] = useState('');
  const [accountTitle, setAccountTitle] = useState(currentUser?.displayName ?? '');
  const [accountNumber, setAccountNumber] = useState('');
  const [withdrawalFeedback, setWithdrawalFeedback] = useState<string | null>(null);

  if (!currentUser) return null;

  const approvedStartups = startups.filter((s) => s.status === 'approved');
  const approvedStartupIds = new Set(approvedStartups.map((s) => s.id));
  const openRounds = rounds.filter(
    (r) => isRoundOpen(r) && approvedStartupIds.has(r.startupId),
  );
  const featuredRound =
    openRounds.length > 0
      ? [...openRounds].sort(
          (a, b) => calculateRoundProgress(b) - calculateRoundProgress(a),
        )[0]
      : null;

  const myInvestments = investments.filter((inv) => inv.investorId === currentUser.uid);
  const myApprovedInvestments = myInvestments.filter(isApprovedInvestment);

  const profitAvailableList = myInvestments.filter(
    (inv) => inv.distributionStatus === 'profit_available',
  );
  const profitDistributionItems = myInvestments.filter(
    (inv) =>
      inv.distributionStatus === 'profit_available' ||
      inv.distributionStatus === 'claim_requested' ||
      inv.distributionStatus === 'released' ||
      inv.distributionStatus === 'recorded_on_chain',
  );

  const activePopupInvestment: InvestmentModel | null = manualPopupInvestmentId
    ? profitAvailableList.find((inv) => inv.id === manualPopupInvestmentId) ?? null
    : profitAvailableList.find((inv) => !inv.profitAlertDismissed) ?? null;

  const handleSaveWallet = (e: React.FormEvent) => {
    e.preventDefault();
    if (!isValidEthAddress(walletInput)) {
      setWalletError('Enter a valid 42-character Ethereum address starting with 0x.');
      return;
    }
    updateProfile({ walletAddress: walletInput.trim() });
    setWalletError(null);
    setWalletModalOpen(false);
  };

  const handleRequestWithdrawal = (e: React.FormEvent) => {
    e.preventDefault();
    if (!activePopupInvestment || !accountTitle.trim() || !accountNumber.trim()) return;
    submitProfitClaim(activePopupInvestment.id, {
      method: payoutMethod,
      bankName: bankName.trim() || undefined,
      accountTitle: accountTitle.trim(),
      accountNumber: accountNumber.trim(),
    });
    setWithdrawalFeedback(
      `Withdrawal request of ${formatCurrency(activePopupInvestment.profitAmountUsd ?? 0)} for ${activePopupInvestment.startupName} sent to admin for verification.`,
    );
    setManualPopupInvestmentId(null);
    setAccountNumber('');
    setBankName('');
  };

  const handleDismissPopup = () => {
    if (activePopupInvestment && !activePopupInvestment.profitAlertDismissed) {
      dismissProfitPopup(activePopupInvestment.id);
    }
    setManualPopupInvestmentId(null);
  };

  return (
    <div className="space-y-7">
      {/* Greeting Header */}
      <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
        <div>
          <h1 className="text-2xl font-extrabold tracking-tight text-[#0F172A]">
            Investor Dashboard
          </h1>
          <p className="mt-1 text-sm text-[#64748B]">
            Welcome back, {currentUser.displayName.split(' ')[0]} — discover verified startups and
            track live funding progress.
          </p>
        </div>
        <button
          type="button"
          onClick={() => navigate('/startups')}
          className="inline-flex items-center gap-2 rounded-[10px] bg-[#1A73E8] px-4.5 py-2.5 text-sm font-semibold text-white transition hover:bg-[#1557B0]"
        >
          Browse Marketplace
          <ArrowUpRight className="h-4 w-4" />
        </button>
      </div>

      {withdrawalFeedback && (
        <div className="flex items-center justify-between gap-3 rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
          <div className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4 shrink-0" />
            <span>{withdrawalFeedback}</span>
          </div>
          <button
            type="button"
            onClick={() => setWithdrawalFeedback(null)}
            className="text-[#15803D] hover:opacity-75"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
      )}

      {/* Available Profit Banner if popup was dismissed */}
      {profitAvailableList.length > 0 && (
        <div className="flex flex-col justify-between gap-3 rounded-2xl border border-[#86EFAC] bg-[#F0FDF4] p-4 sm:flex-row sm:items-center">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#00C896] text-white">
              <Coins className="h-5 w-5" />
            </div>
            <div>
              <div className="text-sm font-extrabold text-[#0F172A]">
                You have{' '}
                {formatCurrency(
                  profitAvailableList.reduce((sum, i) => sum + (i.profitAmountUsd ?? 0), 0),
                )}{' '}
                in available profits ready to withdraw
              </div>
              <div className="text-xs text-[#15803D]">
                {profitAvailableList.map((i) => i.startupName).join(', ')} — Add your account
                credentials to request payout.
              </div>
            </div>
          </div>
          <button
            type="button"
            onClick={() => setManualPopupInvestmentId(profitAvailableList[0].id)}
            className="shrink-0 rounded-[10px] bg-[#00C896] px-4 py-2 text-xs font-bold text-white transition hover:bg-[#00A87E]"
          >
            Add Credentials &amp; Withdraw
          </button>
        </div>
      )}

      {/* Top Row: Funding Progress + Wallet Connection */}
      <div className="grid gap-5 lg:grid-cols-12">
        {/* Current Funding Progress Card */}
        <div className="rounded-[20px] border border-[#E2E8F0] bg-white p-6 shadow-xs lg:col-span-7">
          <div className="flex items-start justify-between gap-4">
            <div>
              <span className="text-[11px] font-bold tracking-wider text-[#64748B] uppercase">
                Top Active Round Momentum
              </span>
              <h2 className="mt-1 text-lg font-extrabold text-[#0F172A]">
                {featuredRound ? featuredRound.startupName : 'No Active Rounds'}
              </h2>
              {featuredRound && (
                <p className="text-xs text-[#64748B]">{featuredRound.title}</p>
              )}
            </div>
            {featuredRound && (
              <span className="rounded-full bg-[#E6FBF5] px-3 py-1 text-xs font-bold text-[#00A87E]">
                {calculateRoundProgress(featuredRound).toFixed(0)}% Funded
              </span>
            )}
          </div>

          {featuredRound ? (
            <div className="mt-5">
              <div className="flex items-baseline justify-between text-sm">
                <span className="font-mono-num text-2xl font-extrabold text-[#0F172A]">
                  {formatCurrency(featuredRound.raisedAmount)}
                </span>
                <span className="font-mono-num text-xs font-semibold text-[#64748B]">
                  of {formatCurrency(featuredRound.targetAmount)} goal
                </span>
              </div>
              <div className="mt-3 h-2.5 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                <div
                  className="h-full rounded-full bg-gradient-to-r from-[#1A73E8] to-[#00C896]"
                  style={{ width: `${calculateRoundProgress(featuredRound)}%` }}
                />
              </div>
              <div className="mt-4 flex flex-wrap items-center justify-between gap-3 text-xs text-[#64748B]">
                <span>{featuredRound.investorCount} participating investors</span>
                <div className="flex items-center gap-3">
                  <button
                    type="button"
                    onClick={() => navigate(`/startups/${featuredRound.startupId}`)}
                    className="font-semibold text-[#475569] hover:text-[#1A1A1A] hover:underline"
                  >
                    Details
                  </button>
                  <button
                    type="button"
                    onClick={() =>
                      navigate(`/startups/${featuredRound.startupId}?invest=${featuredRound.id}`)
                    }
                    className="inline-flex min-h-[36px] items-center gap-1 rounded-xl bg-[#1A1A1A] px-3.5 py-1.5 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                  >
                    Invest Now
                    <ArrowUpRight className="h-3.5 w-3.5" />
                  </button>
                </div>
              </div>
            </div>
          ) : (
            <p className="mt-4 text-sm text-[#64748B]">
              Open funding rounds will display progress metrics here.
            </p>
          )}
        </div>

        {/* Dark Wallet Connection Card matching _WalletWebCard */}
        <div className="flex flex-col justify-between rounded-[20px] bg-[#0B1120] p-6 text-white shadow-[0_9px_22px_rgba(7,9,12,0.14)] lg:col-span-5">
          <div className="flex items-start justify-between gap-4">
            <div className="flex items-center gap-3.5">
              <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-[#3B82F6]/15 text-[#60A5FA]">
                <Wallet className="h-6 w-6" />
              </div>
              <div>
                <div className="text-xs font-semibold text-white/70">Wallet connection</div>
                <div className="font-mono-num mt-0.5 text-sm font-bold text-white">
                  {currentUser.walletAddress
                    ? formatShortAddress(currentUser.walletAddress)
                    : 'Connect your Ethereum wallet'}
                </div>
              </div>
            </div>
            <button
              type="button"
              onClick={() => {
                setWalletInput(currentUser.walletAddress ?? '');
                setWalletModalOpen(true);
              }}
              className="rounded-lg px-3 py-1.5 text-xs font-bold text-[#60A5FA] transition hover:bg-white/10"
            >
              {currentUser.walletAddress ? 'Manage' : 'Connect'}
            </button>
          </div>

          <div className="mt-5 flex items-center justify-between border-t border-white/10 pt-4 text-xs text-[#94A3B8]">
            <span>KYC Status:</span>
            <span
              className={`rounded-full px-2.5 py-0.5 font-bold capitalize ${
                currentUser.verificationStatus === 'verified'
                  ? 'bg-[#00C896]/15 text-[#00E5A0]'
                  : currentUser.verificationStatus === 'pending'
                    ? 'bg-[#FFB300]/15 text-[#FFD54F]'
                    : 'bg-white/10 text-white/80'
              }`}
            >
              {currentUser.verificationStatus}
            </span>
          </div>
        </div>
      </div>

      {/* Quick Actions */}
      <div className="grid gap-4 sm:grid-cols-3">
        <button
          type="button"
          onClick={() => navigate('/startups')}
          className="flex items-center gap-3.5 rounded-2xl border border-[#E2E8F0] bg-white p-4 text-left transition hover:border-[#1A73E8]"
        >
          <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-[#E8F0FE] text-[#1A73E8]">
            <TrendingUp className="h-5 w-5" />
          </div>
          <div>
            <div className="text-sm font-bold text-[#0F172A]">Explore Startups</div>
            <div className="text-xs text-[#64748B]">Invest in vetted rounds</div>
          </div>
        </button>

        <button
          type="button"
          onClick={() => navigate('/my-investments')}
          className="flex items-center gap-3.5 rounded-2xl border border-[#E2E8F0] bg-white p-4 text-left transition hover:border-[#00C896]"
        >
          <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-[#E6FBF5] text-[#00A87E]">
            <PieChart className="h-5 w-5" />
          </div>
          <div>
            <div className="text-sm font-bold text-[#0F172A]">Portfolio Analytics</div>
            <div className="text-xs text-[#64748B]">Track ROI &amp; profit payouts</div>
          </div>
        </button>

        <button
          type="button"
          onClick={() => navigate('/profile')}
          className="flex items-center gap-3.5 rounded-2xl border border-[#E2E8F0] bg-white p-4 text-left transition hover:border-[#7B2FBE]"
        >
          <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-purple-50 text-purple-600">
            <UserCheck className="h-5 w-5" />
          </div>
          <div>
            <div className="text-sm font-bold text-[#0F172A]">Identity Verification</div>
            <div className="text-xs text-[#64748B]">Manage KYC &amp; profile</div>
          </div>
        </button>
      </div>

      {/* Open Funding Rounds */}
      <section>
        <div className="mb-4 flex items-center justify-between">
          <div>
            <h2 className="text-lg font-extrabold text-[#1A1A1A]">
              Live Funding Rounds ({openRounds.length})
            </h2>
            <p className="text-xs text-[#64748B]">
              Active rounds accepting Safepay Sandbox and Manual Escrow (Bank / EasyPaisa)
            </p>
          </div>
        </div>
        {openRounds.length === 0 ? (
          <div className="rounded-2xl border border-[#E2E8F0] bg-white p-6 text-xs text-[#64748B]">
            No live funding rounds are open right now. Check back soon as new approved startups
            launch rounds.
          </div>
        ) : (
          <div className="grid gap-4 md:grid-cols-2">
            {openRounds.map((round) => {
              const pct = calculateRoundProgress(round);
              const parentStartup = approvedStartups.find((s) => s.id === round.startupId);
              const equity = round.equityOffered ?? parentStartup?.equityOffered;
              return (
                <div
                  key={round.id}
                  className="rounded-2xl border border-white/80 bg-white/90 p-5 shadow-xs backdrop-blur-xl transition hover:border-[#1A1A1A]/20 hover:shadow-sm"
                >
                  <div className="flex items-start justify-between gap-3">
                    <div>
                      <div className="flex flex-wrap items-center gap-2">
                        <span className="rounded-full bg-[#EFF6FF] px-2 py-0.5 text-[10px] font-bold text-[#1D4ED8] uppercase">
                          Live Round
                        </span>
                        <span className="text-[11px] font-bold text-[#475569] uppercase">
                          {round.startupName}
                        </span>
                      </div>
                      <h3 className="mt-1.5 text-base font-bold text-[#1A1A1A]">{round.title}</h3>
                    </div>
                    <span className="rounded-full bg-[#F1F5F9] px-2.5 py-1 text-[11px] font-bold text-[#1A1A1A]">
                      Min {formatCurrency(round.minInvestment)}
                    </span>
                  </div>

                  <div className="mt-4">
                    <div className="flex justify-between text-xs font-semibold">
                      <span className="font-mono-num text-[#1A1A1A]">
                        {formatCurrency(round.raisedAmount)} raised
                      </span>
                      <span className="font-mono-num text-[#64748B]">
                        {pct.toFixed(1)}% of {formatCurrency(round.targetAmount)}
                      </span>
                    </div>
                    <div className="mt-2 h-2 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
                      <div
                        className="h-full rounded-full bg-gradient-to-r from-[#3B82F6] to-[#00C896]"
                        style={{ width: `${pct}%` }}
                      />
                    </div>
                  </div>

                  <div className="mt-4 flex flex-wrap items-center justify-between gap-2 pt-1">
                    <span className="text-xs text-[#64748B]">
                      {round.investorCount} investors
                      {equity ? ` • ${equity}% equity` : ''} • Val{' '}
                      {formatCurrency(round.valuation)}
                    </span>
                    <button
                      type="button"
                      onClick={() => navigate(`/startups/${round.startupId}?invest=${round.id}`)}
                      className="inline-flex min-h-[38px] items-center gap-1 rounded-xl bg-[#1A1A1A] px-4 py-1.5 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                    >
                      Invest Now
                      <ArrowUpRight className="h-3.5 w-3.5" />
                    </button>
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </section>

      {/* Profit Distributions & Withdrawal Status */}
      {profitDistributionItems.length > 0 && (
        <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <Coins className="h-5 w-5 text-[#00A87E]" />
              <div>
                <h2 className="text-lg font-extrabold text-[#0F172A]">
                  Profit Distributions &amp; Withdrawals
                </h2>
                <p className="text-xs text-[#64748B]">
                  Track available startup profits, pending admin verifications, and released payouts
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => navigate('/my-investments')}
              className="text-xs font-bold text-[#1A73E8] hover:underline"
            >
              Portfolio Analytics →
            </button>
          </div>

          <div className="grid gap-3.5 md:grid-cols-2">
            {profitDistributionItems.map((inv) => {
              const isAvailable = inv.distributionStatus === 'profit_available';
              const isRequested = inv.distributionStatus === 'claim_requested';
              const isReleased =
                inv.distributionStatus === 'released' ||
                inv.distributionStatus === 'recorded_on_chain';

              return (
                <div
                  key={inv.id}
                  className="flex flex-col justify-between gap-3 rounded-2xl border border-[#E2E8F0] bg-[#F8FAFC] p-4"
                >
                  <div className="flex items-start justify-between gap-3">
                    <div>
                      <div className="text-sm font-extrabold text-[#0F172A]">{inv.startupName}</div>
                      <div className="text-xs text-[#64748B]">
                        {inv.roundTitle} • {inv.ownershipPercent ?? 0}% stake
                      </div>
                    </div>
                    <div className="text-right">
                      <div className="font-mono-num text-sm font-extrabold text-[#0F172A]">
                        {formatCurrency(inv.profitAmountUsd ?? 0)}
                      </div>
                      {isReleased && (
                        <span className="mt-1 inline-flex items-center gap-1 rounded-full bg-[#DCFCE7] px-2.5 py-0.5 text-[11px] font-bold text-[#15803D]">
                          <CheckCircle2 className="h-3 w-3" />
                          Released
                        </span>
                      )}
                      {isRequested && (
                        <span className="mt-1 inline-flex items-center gap-1 rounded-full bg-[#FFF8E1] px-2.5 py-0.5 text-[11px] font-bold text-[#B45309]">
                          <Clock className="h-3 w-3" />
                          Pending Verification
                        </span>
                      )}
                      {isAvailable && (
                        <span className="mt-1 inline-flex items-center rounded-full bg-[#E6FBF5] px-2.5 py-0.5 text-[11px] font-bold text-[#00A87E]">
                          Profit Available
                        </span>
                      )}
                    </div>
                  </div>

                  {isAvailable && (
                    <button
                      type="button"
                      onClick={() => setManualPopupInvestmentId(inv.id)}
                      className="w-full rounded-xl bg-[#00C896] py-2 text-xs font-bold text-white transition hover:bg-[#00A87E]"
                    >
                      Add Account Credentials &amp; Request Withdrawal
                    </button>
                  )}

                  {isRequested && inv.investorPayoutDetails && (
                    <div className="rounded-xl border border-[#E2E8F0] bg-white px-3 py-2 text-[11px] text-[#475569]">
                      Sent to admin: <strong>{inv.investorPayoutDetails.method}</strong> —{' '}
                      {inv.investorPayoutDetails.accountTitle} (
                      <span className="font-mono-num">
                        {inv.investorPayoutDetails.accountNumber}
                      </span>
                      )
                    </div>
                  )}

                  {isReleased && (
                    <div className="space-y-2">
                      <div className="flex items-center justify-between text-[11px] text-[#475569]">
                        <span>{inv.distributionPayoutMethod ?? 'Bank Transfer'}</span>
                        <span className="font-mono-num">
                          Ref: {inv.distributionPayoutReference}
                        </span>
                      </div>
                      {inv.distributionTxHash && (
                        <TxHashBadge txHash={inv.distributionTxHash} compact />
                      )}
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </section>
      )}

      {/* Approved Investments & On-Chain Trx Hash Receipts */}
      {myApprovedInvestments.length > 0 && (
        <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <ReceiptText className="h-5 w-5 text-[#1A73E8]" />
              <div>
                <h2 className="text-lg font-extrabold text-[#0F172A]">
                  Verified Investments &amp; On-Chain Trx Hashes
                </h2>
                <p className="text-xs text-[#64748B]">
                  Immutable Ethereum Sepolia receipts for your approved payments
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={() => navigate('/my-investments')}
              className="text-xs font-bold text-[#1A73E8] hover:underline"
            >
              View All →
            </button>
          </div>

          <div className="grid gap-3.5 md:grid-cols-2">
            {myApprovedInvestments.slice(0, 4).map((inv) => (
              <div
                key={inv.id}
                className="flex flex-col justify-between gap-3 rounded-2xl border border-[#E2E8F0] bg-[#F8FAFC] p-4"
              >
                <div className="flex items-start justify-between gap-3">
                  <div>
                    <div className="text-sm font-extrabold text-[#0F172A]">{inv.startupName}</div>
                    <div className="text-xs text-[#64748B]">{inv.roundTitle}</div>
                  </div>
                  <div className="text-right">
                    <div className="font-mono-num text-sm font-extrabold text-[#0F172A]">
                      {formatCurrency(inv.amount)}
                    </div>
                    <div className="text-[11px] font-semibold text-[#16A34A]">
                      Payment Approved
                    </div>
                  </div>
                </div>
                {inv.blockchainTxHash && (
                  <TxHashBadge txHash={inv.blockchainTxHash} compact />
                )}
              </div>
            ))}
          </div>
        </section>
      )}

      {/* Verified Startups */}
      <section className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <h2 className="text-lg font-extrabold text-[#0F172A]">Verified Startups</h2>
            <p className="text-xs text-[#64748B]">
              Discover the founders and companies shaping what comes next.
            </p>
          </div>
          <button
            type="button"
            onClick={() => navigate('/startups')}
            className="text-xs font-bold text-[#1A73E8] hover:underline"
          >
            View All →
          </button>
        </div>

        <div className="grid gap-5 md:grid-cols-3">
          {approvedStartups.map((s) => {
            const activeRound = openRounds.find((r) => r.startupId === s.id) ?? null;
            return (
              <StartupCard
                key={s.id}
                startup={s}
                activeRound={activeRound}
                onClick={() => navigate(`/startups/${s.id}`)}
                action={
                  activeRound ? (
                    <button
                      type="button"
                      onClick={() => navigate(`/startups/${s.id}?invest=${activeRound.id}`)}
                      className="inline-flex min-h-[38px] w-full items-center justify-center gap-1.5 rounded-xl bg-[#1A1A1A] px-4 py-2 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                    >
                      Invest Now
                      <ArrowUpRight className="h-3.5 w-3.5" />
                    </button>
                  ) : undefined
                }
              />
            );
          })}
        </div>
      </section>

      {/* Profit Distribution Available Pop-Up Modal */}
      {activePopupInvestment && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/55 p-4 backdrop-blur-xs">
          <div className="w-full max-w-lg overflow-hidden rounded-2xl bg-white shadow-2xl">
            <div className="flex items-start justify-between gap-3 bg-gradient-to-r from-[#0B1120] to-[#13223D] p-5 text-white">
              <div className="flex items-center gap-3">
                <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-[#00C896]/20 text-[#00E5A0]">
                  <Coins className="h-6 w-6" />
                </div>
                <div>
                  <span className="inline-flex items-center gap-1 rounded-full bg-[#00C896]/20 px-2.5 py-0.5 text-[10px] font-bold text-[#00E5A0] uppercase">
                    Profit Released by Admin
                  </span>
                  <h3 className="mt-1 text-lg font-extrabold">
                    Profit Distribution Available!
                  </h3>
                </div>
              </div>
              <button
                type="button"
                onClick={handleDismissPopup}
                className="rounded-lg p-1 text-white/70 transition hover:bg-white/10 hover:text-white"
                title="Close"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <form onSubmit={handleRequestWithdrawal} className="space-y-4 p-6">
              {profitAvailableList.length > 1 && (
                <div className="flex flex-wrap gap-1.5">
                  {profitAvailableList.map((item) => (
                    <button
                      key={item.id}
                      type="button"
                      onClick={() => setManualPopupInvestmentId(item.id)}
                      className={`rounded-full px-3 py-1 text-[11px] font-bold transition ${
                        item.id === activePopupInvestment.id
                          ? 'bg-[#1A73E8] text-white'
                          : 'bg-[#F1F5F9] text-[#475569] hover:bg-[#E2E8F0]'
                      }`}
                    >
                      {item.startupName} ({formatCurrency(item.profitAmountUsd ?? 0)})
                    </button>
                  ))}
                </div>
              )}

              <div className="rounded-xl border border-[#86EFAC] bg-[#F0FDF4] p-4">
                <div className="flex items-center justify-between gap-2">
                  <div>
                    <div className="text-xs font-bold text-[#15803D]">
                      {activePopupInvestment.startupName}
                    </div>
                    <div className="text-[11px] text-[#475569]">
                      {activePopupInvestment.roundTitle} •{' '}
                      {activePopupInvestment.ownershipPercent ?? 0}% Ownership Stake
                    </div>
                  </div>
                  <div className="text-right">
                    <div className="text-[10px] font-bold text-[#15803D] uppercase">
                      Your Profit Share
                    </div>
                    <div className="font-mono-num text-xl font-extrabold text-[#15803D]">
                      {formatCurrency(activePopupInvestment.profitAmountUsd ?? 0)}
                    </div>
                  </div>
                </div>
                <div className="mt-2.5 flex items-center gap-1.5 border-t border-[#BBF7D0] pt-2 text-[11px] font-medium text-[#15803D]">
                  <Mail className="h-3.5 w-3.5 shrink-0" />
                  <span>
                    System &amp; email notification dispatched to{' '}
                    <strong>{currentUser.email}</strong>
                  </span>
                </div>
              </div>

              <div className="space-y-3">
                <div className="text-xs font-extrabold text-[#0F172A]">
                  Enter Your Account Credentials to Request Withdrawal
                </div>

                <div className="grid gap-3 sm:grid-cols-2">
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-[#475569]">
                      Payout Method
                    </label>
                    <select
                      value={payoutMethod}
                      onChange={(e) => setPayoutMethod(e.target.value)}
                      className="w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs text-[#0F172A]"
                    >
                      <option value="Bank Transfer (IBAN)">Bank Transfer (IBAN)</option>
                      <option value="EasyPaisa">EasyPaisa Mobile Account</option>
                      <option value="JazzCash">JazzCash Mobile Account</option>
                      <option value="Sepolia / USDC Wallet">Sepolia / USDC Wallet</option>
                    </select>
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-semibold text-[#475569]">
                      Bank / Wallet Name
                    </label>
                    <input
                      type="text"
                      value={bankName}
                      onChange={(e) => setBankName(e.target.value)}
                      placeholder="e.g. HBL / Meezan / MetaMask"
                      className="w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs text-[#0F172A]"
                    />
                  </div>
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#475569]">
                    Account Holder Title
                  </label>
                  <input
                    type="text"
                    required
                    value={accountTitle}
                    onChange={(e) => setAccountTitle(e.target.value)}
                    placeholder="Full account holder name"
                    className="w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs text-[#0F172A]"
                  />
                </div>

                <div>
                  <label className="mb-1 block text-xs font-semibold text-[#475569]">
                    IBAN / Account Number / Wallet Address
                  </label>
                  <input
                    type="text"
                    required
                    value={accountNumber}
                    onChange={(e) => setAccountNumber(e.target.value)}
                    placeholder="PK36HABB0001234567890123 or 0300-1234567"
                    className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs text-[#0F172A]"
                  />
                </div>
              </div>

              <div className="flex justify-end gap-2.5 pt-2">
                <button
                  type="button"
                  onClick={handleDismissPopup}
                  className="rounded-[10px] border border-[#E2E8F0] px-4 py-2 text-xs font-semibold text-[#475569] hover:bg-[#F8FAFC]"
                >
                  Remind Me Later
                </button>
                <button
                  type="submit"
                  className="rounded-[10px] bg-[#00C896] px-5 py-2 text-xs font-bold text-white transition hover:bg-[#00A87E]"
                >
                  Request Withdrawal
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Connect Wallet Modal */}
      {walletModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-xs">
          <form
            onSubmit={handleSaveWallet}
            className="w-full max-w-md rounded-2xl bg-white p-6 shadow-2xl"
          >
            <h3 className="text-lg font-extrabold text-[#0F172A]">Connect Ethereum Wallet</h3>
            <p className="mt-1 text-xs text-[#64748B]">
              Link your Sepolia-compatible address for on-chain ownership receipts.
            </p>
            <div className="mt-4">
              <label className="mb-1.5 block text-xs font-semibold text-[#475569]">
                Wallet Address (0x...)
              </label>
              <input
                type="text"
                value={walletInput}
                onChange={(e) => {
                  setWalletInput(e.target.value);
                  setWalletError(null);
                }}
                placeholder="0x71C7656EC7ab88b098defB751B7401B5f6d8976F"
                className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm text-[#0F172A] focus:border-[#1A73E8] focus:outline-none"
              />
              {walletError && <p className="mt-1.5 text-xs text-[#EF4444]">{walletError}</p>}
            </div>
            <div className="mt-5 flex justify-end gap-2.5">
              <button
                type="button"
                onClick={() => setWalletModalOpen(false)}
                className="rounded-[10px] border border-[#E2E8F0] px-4 py-2 text-xs font-semibold text-[#475569]"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="rounded-[10px] bg-[#1A73E8] px-4 py-2 text-xs font-bold text-white"
              >
                Save Wallet
              </button>
            </div>
          </form>
        </div>
      )}
    </div>
  );
};
