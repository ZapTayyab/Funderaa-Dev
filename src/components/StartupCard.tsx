import React from 'react';
import { ArrowUpRight, Building2, ShieldCheck } from 'lucide-react';
import type { FundingRoundModel, StartupModel } from '../types/funderaa';
import { calculateRoundProgress, formatCurrency } from '../utils/calculators';

interface StartupCardProps {
  startup: StartupModel;
  activeRound?: FundingRoundModel | null;
  showStatus?: boolean;
  action?: React.ReactNode;
  onClick: () => void;
}

export const StartupCard: React.FC<StartupCardProps> = ({
  startup,
  activeRound = null,
  showStatus = false,
  action,
  onClick,
}) => {
  const pct = activeRound ? calculateRoundProgress(activeRound) : 0;

  return (
    <article
      onClick={onClick}
      role="button"
      tabIndex={0}
      onKeyDown={(e) => {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          onClick();
        }
      }}
      className="group flex h-full cursor-pointer flex-col overflow-hidden rounded-[22px] border border-black/[0.06] bg-white shadow-[0_8px_28px_-14px_rgba(15,23,42,0.12)] transition-all duration-300 ease-out hover:-translate-y-1 hover:border-black/[0.11] hover:shadow-[0_24px_48px_-18px_rgba(15,23,42,0.2)] focus:outline-none focus-visible:ring-2 focus-visible:ring-[#3B82F6]/40"
    >
      {/* Banner Image Section */}
      <div className="relative aspect-[16/9] w-full overflow-hidden bg-gradient-to-br from-[#F1F5F9] via-[#E2E8F0] to-[#DBEAFE]">
        {startup.bannerUrl ? (
          <img
            src={startup.bannerUrl}
            alt={`${startup.name} banner`}
            className="h-full w-full object-cover transition-transform duration-500 ease-out group-hover:scale-[1.045]"
            loading="lazy"
          />
        ) : (
          <div className="flex h-full w-full items-center justify-center bg-gradient-to-br from-[#EFF6FF] via-[#F8FAFC] to-[#E2E8F0] text-[#94A3B8]">
            <Building2 className="h-10 w-10 stroke-[1.5]" />
          </div>
        )}

        {/* Soft bottom & top scrims for crisp contrast */}
        <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-black/45 via-black/5 to-black/15" />

        {/* Subtle ID + Status overlay */}
        <div className="absolute inset-x-3.5 top-3.5 flex items-center justify-between gap-2">
          <span className="font-mono-num rounded-md bg-white/88 px-2 py-0.5 text-[10.5px] font-bold tracking-tight text-[#1A1A1A] shadow-xs backdrop-blur-md">
            {startup.startupNumber}
          </span>

          {showStatus ? (
            <span
              className={`rounded-md px-2 py-0.5 text-[10.5px] font-bold capitalize shadow-xs backdrop-blur-md ${
                startup.status === 'approved'
                  ? 'bg-[#DCFCE7]/92 text-[#15803D]'
                  : startup.status === 'rejected'
                    ? 'bg-[#FEE2E2]/92 text-[#B91C1C]'
                    : startup.status === 'suspended'
                      ? 'bg-[#FEF3C7]/92 text-[#B45309]'
                      : 'bg-white/90 text-[#475569]'
              }`}
            >
              {startup.status.replace('_', ' ')}
            </span>
          ) : activeRound ? (
            <span className="inline-flex items-center gap-1 rounded-md bg-[#1A1A1A]/85 px-2 py-0.5 text-[10.5px] font-semibold text-white shadow-xs backdrop-blur-md">
              <span className="h-1.5 w-1.5 rounded-full bg-[#34D399]" />
              Live Round
            </span>
          ) : (
            <span className="inline-flex items-center gap-1 rounded-md bg-white/88 px-2 py-0.5 text-[10.5px] font-semibold text-[#15803D] shadow-xs backdrop-blur-md">
              <ShieldCheck className="h-3 w-3" />
              Vetted
            </span>
          )}
        </div>

        {/* Bottom-left subtle stage label */}
        <div className="absolute right-3.5 bottom-3 left-3.5 flex items-center justify-between gap-2">
          <span className="text-[11px] font-semibold tracking-wide text-white/95 drop-shadow-xs">
            {startup.industry} · {startup.currentStage}
          </span>
          <span className="flex h-7 w-7 items-center justify-center rounded-full bg-white/90 text-[#1A1A1A] opacity-0 shadow-sm transition-all duration-300 group-hover:translate-x-0 group-hover:opacity-100">
            <ArrowUpRight className="h-3.5 w-3.5" />
          </span>
        </div>
      </div>

      {/* Card Body */}
      <div className="flex flex-1 flex-col p-5">
        <h3 className="text-[17px] font-bold tracking-[-0.02em] text-[#1A1A1A] transition-colors duration-200 group-hover:text-[#2563EB]">
          {startup.name}
        </h3>
        <p className="mt-1.5 line-clamp-2 text-[12.5px] leading-relaxed text-[#64748B]">
          {startup.description}
        </p>

        {/* Footer */}
        <div className="mt-auto pt-4">
          <div className="border-t border-black/[0.06] pt-3.5">
            {activeRound ? (
              <div>
                <div className="flex items-baseline justify-between gap-2 text-xs">
                  <span className="font-mono-num font-bold text-[#1A1A1A]">
                    {formatCurrency(activeRound.raisedAmount)}
                    <span className="ml-1 font-normal text-[#64748B]">raised</span>
                  </span>
                  <span className="font-mono-num text-[11px] font-semibold text-[#64748B]">
                    {pct.toFixed(0)}% of {formatCurrency(activeRound.targetAmount)}
                  </span>
                </div>
                <div className="mt-2 h-1.5 w-full overflow-hidden rounded-full bg-[#E2E8F0]/85">
                  <div
                    className="h-full rounded-full bg-gradient-to-r from-[#3B82F6] to-[#00C896] transition-all duration-500"
                    style={{ width: `${pct}%` }}
                  />
                </div>
                <div className="mt-2 flex items-center justify-between text-[11px] text-[#64748B]">
                  <span>{activeRound.investorCount} investors</span>
                  <span className="font-semibold text-[#1A1A1A]">
                    {activeRound.equityOffered ?? startup.equityOffered}% equity
                  </span>
                </div>
              </div>
            ) : (
              <div className="grid grid-cols-2 gap-3 text-xs">
                <div>
                  <div className="text-[10.5px] font-medium tracking-wide text-[#94A3B8] uppercase">
                    {showStatus ? 'Target Raise' : 'Valuation'}
                  </div>
                  <div className="font-mono-num mt-0.5 font-bold text-[#1A1A1A]">
                    {formatCurrency(showStatus ? startup.targetAmount : startup.valuation)}
                  </div>
                </div>
                <div className="text-right">
                  <div className="text-[10.5px] font-medium tracking-wide text-[#94A3B8] uppercase">
                    Equity
                  </div>
                  <div className="font-mono-num mt-0.5 font-bold text-[#1A1A1A]">
                    {startup.equityOffered}%
                  </div>
                </div>
              </div>
            )}
          </div>
          {action && (
            <div
              className="mt-3.5"
              onClick={(e) => e.stopPropagation()}
              onKeyDown={(e) => e.stopPropagation()}
            >
              {action}
            </div>
          )}
        </div>
      </div>
    </article>
  );
};
