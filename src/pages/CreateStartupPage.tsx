import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, Building2, CheckCircle2 } from 'lucide-react';
import { useApp } from '../context/AppContext';
import { formatCurrency } from '../utils/calculators';

export const CreateStartupPage: React.FC<{ listOnly?: boolean }> = ({ listOnly = false }) => {
  const { currentUser, startups, createStartup } = useApp();
  const navigate = useNavigate();

  const [name, setName] = useState('');
  const [industry, setIndustry] = useState('Data & AI');
  const [location, setLocation] = useState('Lahore, Pakistan');
  const [stage, setStage] = useState('Seed');
  const [teamSize, setTeamSize] = useState('8');
  const [targetAmount, setTargetAmount] = useState('200000');
  const [equityOffered, setEquityOffered] = useState('10');
  const [valuation, setValuation] = useState('2000000');
  const [website, setWebsite] = useState('');
  const [regNumber, setRegNumber] = useState('SECP-0209911');
  const [monthlyRevenue, setMonthlyRevenue] = useState('$12,000 MRR');
  const [description, setDescription] = useState('');
  const [createdId, setCreatedId] = useState<string | null>(null);

  if (!currentUser) return null;

  const myStartups = startups.filter((s) => s.founderId === currentUser.uid);

  if (listOnly) {
    return (
      <div className="space-y-6">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-extrabold text-[#0F172A]">My Startups</h1>
            <p className="mt-1 text-sm text-[#64748B]">
              Track verification status and manage your startup listings
            </p>
          </div>
          <button
            type="button"
            onClick={() => navigate('/startups/create')}
            className="rounded-[10px] bg-[#1A73E8] px-4 py-2.5 text-xs font-bold text-white"
          >
            + Submit Startup
          </button>
        </div>

        <div className="grid gap-4 md:grid-cols-2">
          {myStartups.map((s) => (
            <div
              key={s.id}
              onClick={() => navigate(`/startups/${s.id}`)}
              className="cursor-pointer rounded-2xl border border-[#E2E8F0] bg-white p-5 transition hover:border-[#1A73E8]"
            >
              <div className="flex items-center justify-between">
                <span className="rounded bg-[#E8F0FE] px-2 py-0.5 text-[11px] font-bold text-[#1A73E8]">
                  {s.startupNumber}
                </span>
                <span
                  className={`rounded-full px-2.5 py-0.5 text-[11px] font-bold capitalize ${
                    s.status === 'approved'
                      ? 'bg-[#F0FDF4] text-[#16A34A]'
                      : s.status === 'rejected'
                        ? 'bg-[#FEF2F2] text-[#EF4444]'
                        : 'bg-[#FFF8E1] text-[#D97706]'
                  }`}
                >
                  {s.status.replace('_', ' ')}
                </span>
              </div>
              <h3 className="mt-3 text-lg font-extrabold text-[#0F172A]">{s.name}</h3>
              <p className="mt-1.5 line-clamp-2 text-xs text-[#64748B]">{s.description}</p>
              <div className="mt-4 flex items-center justify-between border-t border-[#E2E8F0] pt-3 text-xs text-[#475569]">
                <span>Target: {formatCurrency(s.targetAmount)}</span>
                <span>Equity: {s.equityOffered}%</span>
              </div>
            </div>
          ))}
        </div>
      </div>
    );
  }

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !description.trim()) return;
    const created = createStartup({
      name: name.trim(),
      industry,
      location: location.trim(),
      currentStage: stage,
      teamSize: Number(teamSize) || 1,
      targetAmount: Number(targetAmount) || 100000,
      equityOffered: Number(equityOffered) || 10,
      valuation: Number(valuation) || 1000000,
      website: website.trim() || undefined,
      businessRegNumber: regNumber.trim() || undefined,
      monthlyRevenue: monthlyRevenue.trim() || undefined,
      description: description.trim(),
    });
    if (created) {
      setCreatedId(created.startupNumber);
      setName('');
      setDescription('');
    }
  };

  return (
    <div className="mx-auto max-w-3xl space-y-6">
      <button
        type="button"
        onClick={() => navigate('/dashboard')}
        className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#475569] hover:text-[#0F172A]"
      >
        <ArrowLeft className="h-4 w-4" />
        Back to Founder Dashboard
      </button>

      <div>
        <h1 className="text-2xl font-extrabold text-[#0F172A]">Submit Startup for Verification</h1>
        <p className="mt-1 text-sm text-[#64748B]">
          New startup submissions enter Admin moderation before launching public funding rounds.
        </p>
      </div>

      {createdId && (
        <div className="flex items-center justify-between rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
          <div className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4" />
            <span>Startup {createdId} submitted! Switch to Admin role to approve it.</span>
          </div>
          <button
            type="button"
            onClick={() => navigate('/my-startups')}
            className="underline"
          >
            View My Startups
          </button>
        </div>
      )}

      <form
        onSubmit={handleSubmit}
        className="space-y-5 rounded-[20px] border border-[#E2E8F0] bg-white p-6 shadow-xs"
      >
        <div className="flex items-center gap-2 text-sm font-bold text-[#0F172A]">
          <Building2 className="h-4 w-4 text-[#1A73E8]" />
          <span>Company &amp; Financial Profile</span>
        </div>

        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">Startup Name</label>
            <input
              type="text"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="e.g. TerraGrid Energy"
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">Industry</label>
            <select
              value={industry}
              onChange={(e) => setIndustry(e.target.value)}
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            >
              <option>Data &amp; AI</option>
              <option>Fintech &amp; Web3</option>
              <option>Automation</option>
              <option>HealthTech</option>
              <option>CleanTech</option>
            </select>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">Location</label>
            <input
              type="text"
              value={location}
              onChange={(e) => setLocation(e.target.value)}
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">Current Stage</label>
            <select
              value={stage}
              onChange={(e) => setStage(e.target.value)}
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            >
              <option>Pre-Seed</option>
              <option>Seed</option>
              <option>Series A</option>
            </select>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">
              Target Raise (USD)
            </label>
            <input
              type="number"
              required
              value={targetAmount}
              onChange={(e) => setTargetAmount(e.target.value)}
              className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">
              Valuation (USD)
            </label>
            <input
              type="number"
              required
              value={valuation}
              onChange={(e) => setValuation(e.target.value)}
              className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">
              Equity Offered (%)
            </label>
            <input
              type="number"
              required
              value={equityOffered}
              onChange={(e) => setEquityOffered(e.target.value)}
              className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">Team Size</label>
            <input
              type="number"
              value={teamSize}
              onChange={(e) => setTeamSize(e.target.value)}
              className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">
              Registration Number
            </label>
            <input
              type="text"
              value={regNumber}
              onChange={(e) => setRegNumber(e.target.value)}
              className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">
              Monthly Revenue
            </label>
            <input
              type="text"
              value={monthlyRevenue}
              onChange={(e) => setMonthlyRevenue(e.target.value)}
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold text-[#475569]">
            Website (optional)
          </label>
          <input
            type="url"
            value={website}
            onChange={(e) => setWebsite(e.target.value)}
            placeholder="https://..."
            className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
          />
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold text-[#475569]">
            Pitch &amp; Business Description
          </label>
          <textarea
            rows={4}
            required
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            placeholder="Describe your product, traction, and use of funds..."
            className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
          />
        </div>

        <button
          type="submit"
          className="w-full rounded-[10px] bg-[#1A73E8] py-3 text-sm font-bold text-white transition hover:bg-[#1557B0]"
        >
          Submit Startup for Review
        </button>
      </form>
    </div>
  );
};
