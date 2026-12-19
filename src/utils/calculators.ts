import type { FundingRoundModel, InvestmentModel } from '../types/funderaa';

export const SEPOLIA_CONTRACTS = {
  investmentLedger: '0xD7ACd2a9FD159E69Bb102A1ca21C9a3e3A5F771B',
  profitVault: '0xf8e81D47203A594245E36C48e151709F0C19fBe8',
};

export function formatCurrency(amount: number): string {
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency: 'USD',
    maximumFractionDigits: amount >= 1000 ? 0 : 2,
  }).format(amount);
}

export function formatShortAddress(address?: string): string {
  if (!address) return 'Not connected';
  const trimmed = address.trim();
  if (trimmed.length <= 12) return trimmed;
  return `${trimmed.slice(0, 6)}...${trimmed.slice(-4)}`;
}

export function formatRelativeTime(isoDate: string): string {
  const diffMs = Date.now() - new Date(isoDate).getTime();
  const mins = Math.floor(diffMs / 60000);
  if (mins < 1) return 'Just now';
  if (mins < 60) return `${mins}m ago`;
  const hours = Math.floor(mins / 60);
  if (hours < 24) return `${hours}h ago`;
  const days = Math.floor(hours / 24);
  if (days < 30) return `${days}d ago`;
  return new Date(isoDate).toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
  });
}

export function isValidEthAddress(addr: string): boolean {
  return /^0x[a-fA-F0-9]{40}$/.test(addr.trim());
}

export function generateSepoliaTxHash(seed?: string): string {
  const chars = '0123456789abcdef';
  let hash = '0x';
  let acc = 0;
  const input = `${seed ?? ''}${Date.now()}${Math.random()}`;
  for (let i = 0; i < 64; i++) {
    acc = (acc * 31 + input.charCodeAt(i % input.length) + i * 7) % 16;
    hash += chars[Math.abs(acc) % 16];
  }
  return hash;
}

export function calculateRoundProgress(round: FundingRoundModel): number {
  if (round.targetAmount <= 0) return 0;
  return Math.min(100, (round.raisedAmount / round.targetAmount) * 100);
}

export function isRoundOpen(round: FundingRoundModel): boolean {
  return (
    round.status === 'open' &&
    new Date(round.deadline).getTime() > Date.now() &&
    round.raisedAmount < round.targetAmount
  );
}

// Ported directly from OwnershipCalculator in Flutter client
export function calculateOwnershipPercent(investmentAmount: number, raisedAmount: number): number {
  if (investmentAmount <= 0 || raisedAmount <= 0) return 0;
  return Math.min(100, Math.max(0, (investmentAmount / raisedAmount) * 100));
}

export function calculateOwnershipBasisPoints(investmentAmount: number, raisedAmount: number): number {
  if (investmentAmount <= 0 || raisedAmount <= 0) return 0;
  return Math.min(10000, Math.max(0, Math.floor((investmentAmount * 10000) / raisedAmount)));
}

export interface DistributionAllocation {
  investmentId: string;
  investorId: string;
  investorName: string;
  investmentAmountUsd: number;
  ownershipPercent: number;
  ownershipBasisPoints: number;
  profitAmountUsd: number;
}

export interface ProfitDistributionPreview {
  totalRaisedUsd: number;
  totalProfitPoolUsd: number;
  allocations: DistributionAllocation[];
}

export function isApprovedInvestment(inv: InvestmentModel): boolean {
  return (
    inv.paymentStatus === 'approved' &&
    inv.status !== 'failed' &&
    inv.status !== 'refunded'
  );
}

// Ported from ProfitDistributionCalculator in Flutter client
export function calculateProfitDistribution(
  investments: InvestmentModel[],
  totalRaisedUsd: number,
  profitPoolUsd: number,
): ProfitDistributionPreview {
  const approved = investments.filter((inv) => isApprovedInvestment(inv) && inv.amount > 0);
  const eligible = approved.filter((inv) => {
    const ds = inv.distributionStatus;
    return ds !== 'profit_available' && ds !== 'claim_requested';
  });

  const approvedTotal = approved.reduce((sum, inv) => sum + inv.amount, 0);
  const denominator = totalRaisedUsd > 0 ? totalRaisedUsd : approvedTotal;

  if (eligible.length === 0 || denominator <= 0 || profitPoolUsd <= 0) {
    return { totalRaisedUsd: denominator, totalProfitPoolUsd: profitPoolUsd, allocations: [] };
  }

  const cents = eligible.map((inv) =>
    Math.round((inv.amount / denominator) * profitPoolUsd * 100),
  );
  const targetCents = Math.round(profitPoolUsd * 100);
  const diff = targetCents - cents.reduce((s, c) => s + c, 0);

  if (diff !== 0) {
    let largestIdx = 0;
    for (let i = 1; i < eligible.length; i++) {
      if (eligible[i].amount > eligible[largestIdx].amount) largestIdx = i;
    }
    cents[largestIdx] = Math.max(0, cents[largestIdx] + diff);
  }

  const allocations: DistributionAllocation[] = eligible.map((inv, idx) => ({
    investmentId: inv.id,
    investorId: inv.investorId,
    investorName: inv.investorName || 'Investor',
    investmentAmountUsd: inv.amount,
    ownershipPercent: calculateOwnershipPercent(inv.amount, denominator),
    ownershipBasisPoints: calculateOwnershipBasisPoints(inv.amount, denominator),
    profitAmountUsd: cents[idx] / 100,
  }));

  return {
    totalRaisedUsd: denominator,
    totalProfitPoolUsd: profitPoolUsd,
    allocations,
  };
}
