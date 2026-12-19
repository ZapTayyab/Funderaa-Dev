import React from 'react';
import { Banknote, ExternalLink, PieChart, ReceiptText, ShieldCheck } from 'lucide-react';
import { useApp } from '../context/AppContext';
import { formatCurrency, formatRelativeTime, SEPOLIA_CONTRACTS } from '../utils/calculators';

interface ExplorerEvent {
  id: string;
  kind: 'investment' | 'ownership' | 'distribution';
  label: string;
  title: string;
  details: string[];
  txHash?: string;
  timestamp: string;
}

export const BlockchainExplorerPage: React.FC = () => {
  const { investments } = useApp();

  const events: ExplorerEvent[] = [];

  for (const inv of investments) {
    if (inv.blockchainTxHash) {
      events.push({
        id: `${inv.id}-inv`,
        kind: 'investment',
        label: 'Investment Recorded',
        title: `${inv.investorName} • ${inv.startupName}`,
        details: [
          `Amount: ${formatCurrency(inv.amount)}`,
          `Tx Hash: ${inv.blockchainTxHash}`,
        ],
        txHash: inv.blockchainTxHash,
        timestamp: inv.createdAt,
      });
    }

    if (inv.ownershipBasisPoints != null) {
      events.push({
        id: `${inv.id}-own`,
        kind: 'ownership',
        label: 'Ownership Stake Recorded',
        title: inv.roundTitle,
        details: [
          `Round: ${inv.roundId}`,
          `Investor: ${inv.investorName} (${inv.investorId})`,
          `Ownership: ${(inv.ownershipBasisPoints / 100).toFixed(2)}% (${inv.ownershipBasisPoints} bps)`,
        ],
        timestamp: inv.createdAt,
      });
    }

    if (inv.distributionTxHash) {
      events.push({
        id: `${inv.id}-dist`,
        kind: 'distribution',
        label: 'Profit Distribution Verified',
        title: inv.startupName,
        details: [
          `Investor: ${inv.investorName}`,
          `Profit: ${formatCurrency(inv.profitAmountUsd ?? 0)}`,
          `Payout Ref: ${inv.distributionPayoutReference ?? 'N/A'}`,
          `Tx Hash: ${inv.distributionTxHash}`,
        ],
        txHash: inv.distributionTxHash,
        timestamp: inv.distributionRecordedAt ?? inv.createdAt,
      });
    }
  }

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-extrabold tracking-tight text-[#0F172A]">
          Blockchain Explorer (Ethereum Sepolia)
        </h1>
        <p className="mt-1.5 max-w-3xl text-xs leading-relaxed text-[#64748B]">
          Every investment and profit distribution on Funderaa is permanently recorded on the
          Ethereum Sepolia blockchain as a tamper-proof public audit trail. Actual fiat transfers
          are processed via bank transfer and EasyPaisa — the blockchain proves the record is
          authentic and immutable.
        </p>
      </div>

      {/* Deployed Contract Badges */}
      <div className="grid gap-4 sm:grid-cols-2">
        <div className="flex items-center justify-between rounded-2xl border border-[#E2E8F0] bg-[#0B1120] p-4 text-white">
          <div>
            <div className="text-[11px] font-bold text-[#60A5FA] uppercase">
              InvestmentLedger.sol
            </div>
            <div className="font-mono-num mt-1 text-xs text-white/90">
              {SEPOLIA_CONTRACTS.investmentLedger}
            </div>
          </div>
          <a
            href={`https://sepolia.etherscan.io/address/${SEPOLIA_CONTRACTS.investmentLedger}`}
            target="_blank"
            rel="noreferrer"
            className="rounded-lg bg-white/10 p-2 text-[#60A5FA] hover:bg-white/20"
          >
            <ExternalLink className="h-4 w-4" />
          </a>
        </div>

        <div className="flex items-center justify-between rounded-2xl border border-[#E2E8F0] bg-[#0B1120] p-4 text-white">
          <div>
            <div className="text-[11px] font-bold text-[#00E5A0] uppercase">ProfitVault.sol</div>
            <div className="font-mono-num mt-1 text-xs text-white/90">
              {SEPOLIA_CONTRACTS.profitVault}
            </div>
          </div>
          <a
            href={`https://sepolia.etherscan.io/address/${SEPOLIA_CONTRACTS.profitVault}`}
            target="_blank"
            rel="noreferrer"
            className="rounded-lg bg-white/10 p-2 text-[#00E5A0] hover:bg-white/20"
          >
            <ExternalLink className="h-4 w-4" />
          </a>
        </div>
      </div>

      {/* Event Stream */}
      <div className="space-y-3.5">
        {events.map((ev) => {
          const Icon =
            ev.kind === 'investment'
              ? ReceiptText
              : ev.kind === 'ownership'
                ? PieChart
                : Banknote;
          const colorClass =
            ev.kind === 'investment'
              ? 'bg-blue-50 text-[#1A73E8]'
              : ev.kind === 'ownership'
                ? 'bg-purple-50 text-purple-600'
                : 'bg-emerald-50 text-[#16A34A]';

          return (
            <div
              key={ev.id}
              className="flex items-start gap-3.5 rounded-[20px] border border-[#E2E8F0] bg-white p-5 shadow-xs"
            >
              <div
                className={`flex h-11 w-11 shrink-0 items-center justify-center rounded-[14px] ${colorClass}`}
              >
                <Icon className="h-5 w-5" />
              </div>

              <div className="min-w-0 flex-1">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <span
                    className={`text-[11px] font-extrabold uppercase ${
                      ev.kind === 'investment'
                        ? 'text-[#1A73E8]'
                        : ev.kind === 'ownership'
                          ? 'text-purple-600'
                          : 'text-[#16A34A]'
                    }`}
                  >
                    {ev.label}
                  </span>
                  <span className="inline-flex items-center gap-1 text-[11px] font-semibold text-[#64748B]">
                    <ShieldCheck className="h-3.5 w-3.5 text-[#16A34A]" />
                    {formatRelativeTime(ev.timestamp)}
                  </span>
                </div>

                <h3 className="mt-1 text-[15px] font-extrabold text-[#0F172A]">{ev.title}</h3>

                <div className="mt-1.5 space-y-0.5 text-xs text-[#64748B]">
                  {ev.details.map((line, i) => (
                    <div key={i} className="truncate font-mono-num">
                      {line}
                    </div>
                  ))}
                </div>
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
};
