import React, { useEffect, useState } from 'react';
import { Rocket, X } from 'lucide-react';
import type { StartupModel } from '../types/funderaa';

interface LaunchRoundModalProps {
  open: boolean;
  startups: StartupModel[];
  initialStartupId?: string;
  lockStartup?: boolean;
  onClose: () => void;
  onSubmit: (input: {
    startupId: string;
    title: string;
    targetAmount: number;
    minInvestment: number;
    equityOffered: number;
    deadlineDays: number;
  }) => void;
}

export const LaunchRoundModal: React.FC<LaunchRoundModalProps> = ({
  open,
  startups,
  initialStartupId,
  lockStartup = false,
  onClose,
  onSubmit,
}) => {
  const [startupId, setStartupId] = useState('');
  const [title, setTitle] = useState('Seed Extension Round');
  const [targetAmount, setTargetAmount] = useState('150000');
  const [minInvestment, setMinInvestment] = useState('1000');
  const [equityOffered, setEquityOffered] = useState('10');
  const [deadlineDays, setDeadlineDays] = useState('45');

  useEffect(() => {
    if (!open) return;
    const chosen =
      startups.find((s) => s.id === initialStartupId) ?? startups[0] ?? null;
    if (chosen) {
      setStartupId(chosen.id);
      setTargetAmount(String(chosen.targetAmount > 0 ? chosen.targetAmount : 150000));
      setEquityOffered(String(chosen.equityOffered > 0 ? chosen.equityOffered : 10));
      setMinInvestment('1000');
      setTitle(`${chosen.currentStage || 'Seed'} Round`);
      setDeadlineDays('45');
    }
  }, [open, initialStartupId, startups]);

  if (!open) return null;

  const selectedStartup = startups.find((s) => s.id === startupId) ?? startups[0] ?? null;

  const handleStartupChange = (nextId: string) => {
    setStartupId(nextId);
    const chosen = startups.find((s) => s.id === nextId);
    if (chosen) {
      setTargetAmount(String(chosen.targetAmount > 0 ? chosen.targetAmount : 150000));
      setEquityOffered(String(chosen.equityOffered > 0 ? chosen.equityOffered : 10));
      setTitle(`${chosen.currentStage || 'Seed'} Round`);
    }
  };

  const handleFormSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedStartup) return;
    onSubmit({
      startupId: selectedStartup.id,
      title: title.trim() || 'Seed Round',
      targetAmount: Math.max(1000, Number(targetAmount) || 100000),
      minInvestment: Math.max(100, Number(minInvestment) || 500),
      equityOffered: Math.min(100, Math.max(0.5, Number(equityOffered) || selectedStartup.equityOffered || 10)),
      deadlineDays: Math.min(365, Math.max(7, Number(deadlineDays) || 45)),
    });
    onClose();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-[#0F172A]/35 p-0 backdrop-blur-sm sm:items-center sm:p-4">
      <form
        onSubmit={handleFormSubmit}
        className="max-h-[92dvh] w-full max-w-md overflow-y-auto rounded-t-[28px] border border-white/80 bg-white/88 px-5 pt-3 pb-[max(1.5rem,env(safe-area-inset-bottom))] shadow-[0_28px_70px_-18px_rgba(15,23,42,0.24),inset_0_1px_0_rgba(255,255,255,0.95)] backdrop-blur-2xl backdrop-saturate-[1.35] sm:rounded-[28px] sm:p-7"
      >
        <div className="mx-auto mb-3 h-1 w-10 rounded-full bg-black/15 sm:hidden" />

        <div className="flex items-start justify-between gap-3">
          <div className="flex items-center gap-2.5">
            <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#1A1A1A] text-white">
              <Rocket className="h-4 w-4" />
            </div>
            <div>
              <h3 className="text-[18px] font-bold tracking-[-0.02em] text-[#1A1A1A]">
                Open Funding Round
              </h3>
              <p className="text-xs text-[#64748B]">
                Open an approved startup to investor escrow capital.
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1.5 text-[#64748B] transition hover:bg-black/5 hover:text-[#1A1A1A]"
            aria-label="Close modal"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="mt-5 space-y-3.5">
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#374151]">
              Approved Startup
            </label>
            <select
              value={startupId}
              disabled={lockStartup || startups.length <= 1}
              onChange={(e) => handleStartupChange(e.target.value)}
              className="min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/75 px-3 py-2 text-xs font-semibold text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white focus:outline-none disabled:opacity-75"
            >
              {startups.map((s) => (
                <option key={s.id} value={s.id}>
                  {s.name} ({s.startupNumber})
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="mb-1 block text-xs font-semibold text-[#374151]">
              Round Title
            </label>
            <input
              type="text"
              required
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Seed Extension Round"
              className="min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/75 px-3.5 py-2 text-xs font-medium text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white focus:outline-none"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#374151]">
                Target Amount ($)
              </label>
              <input
                type="number"
                required
                min={1000}
                step={500}
                value={targetAmount}
                onChange={(e) => setTargetAmount(e.target.value)}
                className="font-mono-num min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/75 px-3.5 py-2 text-xs font-bold text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#374151]">
                Equity Offered (%)
              </label>
              <input
                type="number"
                required
                min={0.5}
                max={100}
                step={0.5}
                value={equityOffered}
                onChange={(e) => setEquityOffered(e.target.value)}
                className="font-mono-num min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/75 px-3.5 py-2 text-xs font-bold text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white focus:outline-none"
              />
            </div>
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#374151]">
                Min Ticket ($)
              </label>
              <input
                type="number"
                required
                min={100}
                step={100}
                value={minInvestment}
                onChange={(e) => setMinInvestment(e.target.value)}
                className="font-mono-num min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/75 px-3.5 py-2 text-xs font-bold text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#374151]">
                Deadline (Days)
              </label>
              <input
                type="number"
                required
                min={7}
                max={365}
                value={deadlineDays}
                onChange={(e) => setDeadlineDays(e.target.value)}
                className="font-mono-num min-h-[44px] w-full rounded-xl border border-black/[0.08] bg-white/75 px-3.5 py-2 text-xs font-bold text-[#1A1A1A] backdrop-blur-md transition focus:border-[#1A1A1A] focus:bg-white focus:outline-none"
              />
            </div>
          </div>
        </div>

        <div className="mt-6 flex flex-col-reverse gap-2.5 sm:flex-row sm:justify-end">
          <button
            type="button"
            onClick={onClose}
            className="min-h-[44px] rounded-full border border-black/[0.1] bg-white/70 px-5 py-2 text-xs font-semibold text-[#374151] transition hover:bg-white"
          >
            Cancel
          </button>
          <button
            type="submit"
            disabled={!selectedStartup}
            className="inline-flex min-h-[44px] items-center justify-center gap-1.5 rounded-full bg-[#1A1A1A] px-5 py-2 text-xs font-semibold text-white shadow-[0_12px_24px_-8px_rgba(0,0,0,0.28)] transition hover:bg-[#2E2E2E] disabled:opacity-50"
          >
            <Rocket className="h-3.5 w-3.5" />
            Publish Round
          </button>
        </div>
      </form>
    </div>
  );
};
