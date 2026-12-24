import React, { useMemo, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  ArrowLeft,
  Building2,
  CheckCircle2,
  Eye,
  FileCheck2,
  Globe,
  ImagePlus,
  Link2,
  Plus,
  Rocket,
  Scale,
  ShieldAlert,
  Trash2,
  TrendingUp,
  UserCheck,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { StartupCard } from '../components/StartupCard';
import { LaunchRoundModal } from '../components/LaunchRoundModal';
import { isRoundOpen } from '../utils/calculators';

interface AllocationRow {
  id: string;
  label: string;
  percent: string;
}

const DEFAULT_ALLOCATIONS: AllocationRow[] = [
  { id: 'alloc-1', label: 'Engineering', percent: '45' },
  { id: 'alloc-2', label: 'GTM', percent: '35' },
  { id: 'alloc-3', label: 'Operations', percent: '20' },
];

const ENTITY_TYPES = [
  'Private Limited',
  'LLC',
  'C-Corp',
  'Public Limited',
  'Partnership',
  'Sole Proprietorship',
];

const REGISTRATION_COUNTRIES = [
  'Pakistan',
  'United Arab Emirates',
  'United States',
  'United Kingdom',
  'Singapore',
  'Saudi Arabia',
  'Canada',
  'Germany',
  'Other',
];

function compressImageToDataUrl(file: File, maxWidth = 1200, quality = 0.82): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onerror = () => reject(new Error('Could not read the selected image file.'));
    reader.onload = () => {
      const img = new Image();
      img.onerror = () => reject(new Error('Selected file is not a valid image.'));
      img.onload = () => {
        const scale = Math.min(1, maxWidth / img.width);
        const canvas = document.createElement('canvas');
        canvas.width = Math.round(img.width * scale);
        canvas.height = Math.round(img.height * scale);
        const ctx = canvas.getContext('2d');
        if (!ctx) {
          resolve(reader.result as string);
          return;
        }
        ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
        resolve(canvas.toDataURL('image/jpeg', quality));
      };
      img.src = reader.result as string;
    };
    reader.readAsDataURL(file);
  });
}

export const CreateStartupPage: React.FC<{ listOnly?: boolean }> = ({ listOnly = false }) => {
  const { currentUser, startups, rounds, createStartup, createFundingRound } = useApp();
  const navigate = useNavigate();
  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const [launchStartupId, setLaunchStartupId] = useState<string | null>(null);
  const [roundCreatedNotice, setRoundCreatedNotice] = useState<string | null>(null);

  const currentYear = new Date().getFullYear();

  // Phase 2: Startup Profile & Media
  const [name, setName] = useState('');
  const [industry, setIndustry] = useState('Data & AI');
  const [location, setLocation] = useState('Lahore, Pakistan');
  const [teamSize, setTeamSize] = useState('8');
  const [website, setWebsite] = useState('');
  const [bannerUrl, setBannerUrl] = useState('');
  const [bannerFileName, setBannerFileName] = useState<string | null>(null);
  const [bannerMode, setBannerMode] = useState<'upload' | 'url'>('upload');
  const [description, setDescription] = useState('');

  // Phase 3: Legal & Compliance
  const [regNumber, setRegNumber] = useState('SECP-0209911');
  const [countryOfRegistration, setCountryOfRegistration] = useState('Pakistan');
  const [customCountry, setCustomCountry] = useState('');
  const [yearFounded, setYearFounded] = useState(String(currentYear - 1));
  const [businessType, setBusinessType] = useState('Private Limited');
  const [documentsConfirmed, setDocumentsConfirmed] = useState(true);

  // Phase 4: Traction & Financial Terms
  const [stage, setStage] = useState('Seed');
  const [monthlyRevenue, setMonthlyRevenue] = useState('$12,000 MRR');
  const [customerCount, setCustomerCount] = useState('15');
  const [targetAmount, setTargetAmount] = useState('200000');
  const [equityOffered, setEquityOffered] = useState('10');
  const [valuation, setValuation] = useState('2000000');
  const [allocations, setAllocations] = useState<AllocationRow[]>(DEFAULT_ALLOCATIONS);

  const [formError, setFormError] = useState<string | null>(null);
  const [createdId, setCreatedId] = useState<string | null>(null);

  const allocationTotal = useMemo(
    () => allocations.reduce((sum, row) => sum + (Math.max(0, Number(row.percent) || 0)), 0),
    [allocations],
  );

  if (!currentUser) return null;

  const myStartups = startups.filter((s) => s.founderId === currentUser.uid);

  if (listOnly) {
    const canFounderOpenRound =
      currentUser.role === 'entrepreneur' && currentUser.isVerified;
    const targetStartup = launchStartupId
      ? myStartups.filter((s) => s.id === launchStartupId)
      : [];

    return (
      <div className="space-y-6">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h1 className="text-2xl font-extrabold tracking-tight text-[#1A1A1A]">My Startups</h1>
            <p className="mt-1 text-sm text-[#64748B]">
              Track verification status, open funding rounds, and manage your startup listings
            </p>
          </div>
          <button
            type="button"
            onClick={() => navigate('/startups/create')}
            className="rounded-xl bg-[#1A1A1A] px-4 py-2.5 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
          >
            + Submit Startup
          </button>
        </div>

        {roundCreatedNotice && (
          <div className="flex items-center justify-between gap-2 rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
            <div className="flex items-center gap-2">
              <CheckCircle2 className="h-4 w-4 shrink-0" />
              <span>{roundCreatedNotice}</span>
            </div>
            <button
              type="button"
              onClick={() => setRoundCreatedNotice(null)}
              className="text-[11px] font-bold underline"
            >
              Dismiss
            </button>
          </div>
        )}

        {myStartups.length === 0 ? (
          <div className="rounded-2xl border border-[#E2E8F0] bg-white p-8 text-center text-sm text-[#64748B]">
            You haven&apos;t submitted any startups yet. Add your first startup with a banner image
            to get verified.
          </div>
        ) : (
          <div className="grid gap-6 md:grid-cols-2 lg:grid-cols-3">
            {myStartups.map((s) => {
              const activeRound = rounds.find((r) => r.startupId === s.id && isRoundOpen(r)) ?? null;
              const isApproved = s.status === 'approved';
              return (
                <StartupCard
                  key={s.id}
                  startup={s}
                  activeRound={activeRound}
                  showStatus
                  onClick={() => navigate(`/startups/${s.id}`)}
                  action={
                    activeRound ? (
                      <button
                        type="button"
                        onClick={() => navigate(`/startups/${s.id}`)}
                        className="inline-flex min-h-[38px] w-full items-center justify-center gap-1.5 rounded-xl bg-[#EFF6FF] px-3 py-2 text-xs font-semibold text-[#1D4ED8] transition hover:bg-[#DBEAFE]"
                      >
                        <Eye className="h-3.5 w-3.5" />
                        View Active Round
                      </button>
                    ) : isApproved && canFounderOpenRound ? (
                      <button
                        type="button"
                        onClick={() => setLaunchStartupId(s.id)}
                        className="inline-flex min-h-[38px] w-full items-center justify-center gap-1.5 rounded-xl bg-[#1A1A1A] px-3 py-2 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
                      >
                        <Rocket className="h-3.5 w-3.5" />
                        Open Funding Round
                      </button>
                    ) : isApproved ? (
                      <button
                        type="button"
                        onClick={() => navigate('/profile')}
                        className="inline-flex min-h-[36px] w-full items-center justify-center rounded-xl border border-amber-300 bg-amber-50 px-3 py-1.5 text-[11px] font-semibold text-amber-800 hover:bg-amber-100"
                      >
                        Verify KYC to Open Round
                      </button>
                    ) : undefined
                  }
                />
              );
            })}
          </div>
        )}

        <LaunchRoundModal
          open={Boolean(launchStartupId)}
          startups={targetStartup}
          initialStartupId={launchStartupId ?? undefined}
          lockStartup
          onClose={() => setLaunchStartupId(null)}
          onSubmit={(input) => {
            const created = createFundingRound(input);
            if (created) {
              setRoundCreatedNotice(
                `Funding round "${created.title}" is now live for ${created.startupName}.`,
              );
            }
          }}
        />
      </div>
    );
  }

  const handleBannerFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      setFormError('Please select a valid PNG, JPG, or WebP banner image.');
      return;
    }
    try {
      setFormError(null);
      const dataUrl = await compressImageToDataUrl(file);
      setBannerUrl(dataUrl);
      setBannerFileName(file.name);
    } catch (err) {
      setFormError(err instanceof Error ? err.message : 'Could not process banner image.');
    }
  };

  const updateAllocationRow = (id: string, patch: Partial<AllocationRow>) => {
    setAllocations((prev) => prev.map((row) => (row.id === id ? { ...row, ...patch } : row)));
  };

  const addAllocationRow = () => {
    setAllocations((prev) => [
      ...prev,
      { id: `alloc-${Date.now()}`, label: '', percent: '0' },
    ]);
  };

  const removeAllocationRow = (id: string) => {
    setAllocations((prev) => (prev.length > 1 ? prev.filter((row) => row.id !== id) : prev));
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setFormError(null);

    const trimmedWebsite = website.trim();
    const trimmedBanner = bannerUrl.trim();
    const resolvedCountry =
      countryOfRegistration === 'Other' ? customCountry.trim() : countryOfRegistration.trim();
    const parsedYear = Number(yearFounded);
    const parsedTarget = Number(targetAmount);
    const parsedEquity = Number(equityOffered);
    const parsedValuation = Number(valuation);
    const parsedTeamSize = Number(teamSize);
    const parsedCustomers = Math.max(0, Math.floor(Number(customerCount) || 0));

    if (!name.trim() || !description.trim()) {
      setFormError('Please fill in your startup name and business description.');
      return;
    }
    if (!trimmedBanner) {
      setFormError('A startup banner image is required so it can be displayed on your card.');
      return;
    }
    if (!trimmedWebsite || !/^https?:\/\/\S+\.\S+/i.test(trimmedWebsite)) {
      setFormError('Please enter a valid website URL starting with https:// or http://.');
      return;
    }
    if (!regNumber.trim()) {
      setFormError('Please enter your business registration number (e.g. SECP-0209911).');
      return;
    }
    if (!resolvedCountry) {
      setFormError('Please specify the country of registration.');
      return;
    }
    if (!Number.isInteger(parsedYear) || parsedYear < 1990 || parsedYear > currentYear) {
      setFormError(`Please enter a valid year founded between 1990 and ${currentYear}.`);
      return;
    }
    if (!businessType.trim()) {
      setFormError('Please select your legal entity type.');
      return;
    }
    if (!(parsedTarget > 0) || !(parsedValuation > 0) || parsedEquity <= 0 || parsedEquity > 100) {
      setFormError(
        'Please enter positive values for Target Raise and Valuation, and Equity Offered between 1% and 100%.',
      );
      return;
    }

    const useOfFunds: Record<string, number> = {};
    for (const row of allocations) {
      const cleanLabel = row.label.trim();
      const pct = Math.max(0, Number(row.percent) || 0);
      if (cleanLabel && pct > 0) {
        useOfFunds[cleanLabel] = (useOfFunds[cleanLabel] ?? 0) + pct;
      }
    }
    const useOfFundsSum = Object.values(useOfFunds).reduce((sum, v) => sum + v, 0);
    if (Object.keys(useOfFunds).length === 0 || Math.round(useOfFundsSum) !== 100) {
      setFormError(
        `Use of Funds allocations must have labeled categories summing to 100% (currently ${useOfFundsSum}%).`,
      );
      return;
    }

    const created = createStartup({
      name: name.trim(),
      industry,
      location: location.trim(),
      currentStage: stage,
      teamSize: Math.max(1, Math.floor(parsedTeamSize) || 1),
      targetAmount: parsedTarget,
      equityOffered: parsedEquity,
      valuation: parsedValuation,
      website: trimmedWebsite,
      bannerUrl: trimmedBanner,
      businessRegNumber: regNumber.trim(),
      countryOfRegistration: resolvedCountry,
      yearFounded: parsedYear,
      businessType: businessType.trim(),
      monthlyRevenue: monthlyRevenue.trim() || 'Pre-revenue',
      customerCount: parsedCustomers,
      useOfFunds,
      documentsVerified: documentsConfirmed,
      description: description.trim(),
    });
    if (created) {
      setCreatedId(created.startupNumber);
      setName('');
      setWebsite('');
      setBannerUrl('');
      setBannerFileName(null);
      setDescription('');
      setCustomerCount('0');
      setAllocations(DEFAULT_ALLOCATIONS);
      window.scrollTo({ top: 0, behavior: 'smooth' });
    }
  };

  return (
    <div className="mx-auto max-w-3xl space-y-6">
      <button
        type="button"
        onClick={() => navigate('/dashboard')}
        className="inline-flex items-center gap-1.5 text-xs font-semibold text-[#475569] hover:text-[#1A1A1A]"
      >
        <ArrowLeft className="h-4 w-4" />
        Back to Founder Dashboard
      </button>

      <div>
        <h1 className="text-2xl font-extrabold tracking-tight text-[#1A1A1A]">
          Submit Startup for Verification
        </h1>
        <p className="mt-1 text-sm text-[#64748B]">
          Complete all founder dossier sections reviewed by Admin before approval and funding round
          launch.
        </p>
      </div>

      {createdId && (
        <div className="flex items-center justify-between rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
          <div className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4" />
            <span>Startup {createdId} submitted with full dossier for admin review!</span>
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

      {/* Phase 1: Founder & KYC Verification Summary (read-only) */}
      <div
        className={`flex flex-wrap items-center justify-between gap-3 rounded-2xl border px-5 py-4 text-xs ${
          currentUser.isVerified
            ? 'border-[#BBF7D0] bg-[#F0FDF4]'
            : 'border-[#FDE68A] bg-[#FFFBEB]'
        }`}
      >
        <div className="flex items-start gap-3">
          <span
            className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl ${
              currentUser.isVerified
                ? 'bg-[#DCFCE7] text-[#15803D]'
                : 'bg-[#FEF3C7] text-[#B45309]'
            }`}
          >
            {currentUser.isVerified ? (
              <UserCheck className="h-4.5 w-4.5" />
            ) : (
              <ShieldAlert className="h-4.5 w-4.5" />
            )}
          </span>
          <div>
            <div className="text-[10px] font-bold tracking-wider text-[#64748B] uppercase">
              Phase 1 — Founder &amp; KYC Verification
            </div>
            <div className="mt-0.5 text-sm font-bold text-[#1A1A1A]">
              {currentUser.displayName} •{' '}
              <span
                className={
                  currentUser.isVerified ? 'text-[#15803D]' : 'text-[#B45309]'
                }
              >
                {currentUser.isVerified
                  ? 'KYC Verified'
                  : currentUser.verificationStatus === 'pending'
                    ? 'KYC Pending Review'
                    : 'KYC Not Completed'}
              </span>
            </div>
            <p className="mt-0.5 text-[11px] text-[#475569]">
              {currentUser.email}
              {currentUser.verificationIdType ? ` • ${currentUser.verificationIdType}` : ''}
              {currentUser.walletAddress ? ` • Wallet linked` : ' • No wallet linked'}
            </p>
          </div>
        </div>
        {!currentUser.isVerified && (
          <button
            type="button"
            onClick={() => navigate('/profile')}
            className="rounded-xl bg-[#1A1A1A] px-3.5 py-2 text-xs font-semibold text-white transition hover:bg-[#2E2E2E]"
          >
            Complete KYC
          </button>
        )}
      </div>

      <form
        onSubmit={handleSubmit}
        className="space-y-7 rounded-[24px] border border-black/[0.06] bg-white p-6 shadow-[0_8px_30px_-16px_rgba(15,23,42,0.12)] sm:p-7"
      >
        {/* Phase 2: Startup Profile & Media */}
        <div className="space-y-5">
          <div className="flex items-center gap-2.5 border-b border-[#E2E8F0] pb-3">
            <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#F0FDF4] text-[#16A34A]">
              <Building2 className="h-4 w-4" />
            </span>
            <div>
              <div className="text-[10px] font-bold tracking-wider text-[#16A34A] uppercase">
                Phase 2
              </div>
              <h2 className="text-sm font-extrabold text-[#1A1A1A]">
                Startup Profile &amp; Media
              </h2>
            </div>
          </div>

          {/* Startup Banner Upload (Mandatory) */}
          <div className="space-y-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div>
                <label className="flex items-center gap-1.5 text-xs font-bold text-[#1A1A1A]">
                  <ImagePlus className="h-4 w-4 text-[#3B82F6]" />
                  Startup Banner Image <span className="text-[#EF4444]">*</span>
                </label>
                <p className="mt-0.5 text-[11px] text-[#64748B]">
                  Displayed across marketplace, investor cards, and admin approvals (16:9 recommended).
                </p>
              </div>
              <div className="inline-flex gap-1 rounded-lg bg-[#F1F5F9] p-1 text-[11px] font-semibold">
                <button
                  type="button"
                  onClick={() => setBannerMode('upload')}
                  className={`rounded-md px-2.5 py-1 transition ${
                    bannerMode === 'upload'
                      ? 'bg-white text-[#1A1A1A] shadow-xs'
                      : 'text-[#64748B] hover:text-[#1A1A1A]'
                  }`}
                >
                  Upload Image
                </button>
                <button
                  type="button"
                  onClick={() => setBannerMode('url')}
                  className={`rounded-md px-2.5 py-1 transition ${
                    bannerMode === 'url'
                      ? 'bg-white text-[#1A1A1A] shadow-xs'
                      : 'text-[#64748B] hover:text-[#1A1A1A]'
                  }`}
                >
                  Image URL
                </button>
              </div>
            </div>

            {bannerUrl ? (
              <div className="group relative aspect-[16/9] w-full overflow-hidden rounded-2xl border border-black/[0.08] bg-[#F8FAFC]">
                <img
                  src={bannerUrl}
                  alt="Startup banner preview"
                  className="h-full w-full object-cover"
                />
                <div className="pointer-events-none absolute inset-0 bg-gradient-to-t from-black/45 via-transparent to-transparent" />
                <div className="absolute inset-x-3.5 bottom-3 flex items-center justify-between gap-2">
                  <span className="truncate rounded-md bg-black/55 px-2.5 py-1 text-[11px] font-medium text-white backdrop-blur-sm">
                    {bannerFileName || 'External banner preview'}
                  </span>
                  <button
                    type="button"
                    onClick={() => {
                      setBannerUrl('');
                      setBannerFileName(null);
                      if (fileInputRef.current) fileInputRef.current.value = '';
                    }}
                    title="Remove banner"
                    aria-label="Remove banner"
                    className="flex h-8 w-8 items-center justify-center rounded-full bg-white/90 text-[#DC2626] shadow-sm transition hover:bg-white"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                  </button>
                </div>
              </div>
            ) : bannerMode === 'upload' ? (
              <button
                type="button"
                onClick={() => fileInputRef.current?.click()}
                className="flex aspect-[16/7] w-full flex-col items-center justify-center gap-2 rounded-2xl border-2 border-dashed border-[#CBD5E1] bg-[#F8FAFC] px-4 py-6 text-center transition hover:border-[#3B82F6] hover:bg-[#EFF6FF]/40"
              >
                <div className="flex h-11 w-11 items-center justify-center rounded-full bg-white text-[#3B82F6] shadow-xs">
                  <ImagePlus className="h-5 w-5" />
                </div>
                <div className="text-xs font-semibold text-[#1A1A1A]">
                  Click to upload a 16:9 startup banner
                </div>
                <div className="text-[11px] text-[#64748B]">PNG, JPG, or WebP</div>
              </button>
            ) : (
              <div className="relative">
                <Link2 className="absolute top-1/2 left-3.5 h-4 w-4 -translate-y-1/2 text-[#94A3B8]" />
                <input
                  type="url"
                  value={bannerUrl}
                  onChange={(e) => {
                    setBannerUrl(e.target.value);
                    setBannerFileName(null);
                  }}
                  placeholder="https://example.com/startup-banner.jpg"
                  className="w-full rounded-xl border border-[#E2E8F0] py-2.5 pr-3.5 pl-10 text-sm focus:border-[#1A1A1A] focus:outline-none"
                />
              </div>
            )}

            <input
              ref={fileInputRef}
              type="file"
              accept="image/png,image/jpeg,image/webp"
              onChange={handleBannerFileChange}
              className="hidden"
            />
          </div>

          <div className="grid gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Startup Name <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="text"
                required
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="e.g. TerraGrid Energy"
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Industry <span className="text-[#EF4444]">*</span>
              </label>
              <select
                value={industry}
                onChange={(e) => setIndustry(e.target.value)}
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              >
                <option>Data &amp; AI</option>
                <option>Fintech &amp; Web3</option>
                <option>Automation</option>
                <option>HealthTech</option>
                <option>CleanTech</option>
                <option>E-Commerce</option>
                <option>EdTech</option>
                <option>AgriTech</option>
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Location <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="text"
                required
                value={location}
                onChange={(e) => setLocation(e.target.value)}
                placeholder="e.g. Lahore, Pakistan"
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Team Size <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                min={1}
                required
                value={teamSize}
                onChange={(e) => setTeamSize(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
          </div>

          <div>
            <label className="mb-1 flex items-center gap-1.5 text-xs font-semibold text-[#475569]">
              <Globe className="h-3.5 w-3.5 text-[#3B82F6]" />
              Website URL <span className="text-[#EF4444]">*</span>
            </label>
            <input
              type="url"
              required
              value={website}
              onChange={(e) => setWebsite(e.target.value)}
              placeholder="https://yourstartup.com"
              className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">
              Business Description &amp; Pitch <span className="text-[#EF4444]">*</span>
            </label>
            <textarea
              rows={4}
              required
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Describe the problem, product, market traction, and why you are raising..."
              className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
            />
          </div>
        </div>

        {/* Phase 3: Legal & Compliance */}
        <div className="space-y-4 border-t border-[#E2E8F0] pt-6">
          <div className="flex items-center gap-2.5 border-b border-[#E2E8F0] pb-3">
            <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#F5F3FF] text-[#7C3AED]">
              <Scale className="h-4 w-4" />
            </span>
            <div>
              <div className="text-[10px] font-bold tracking-wider text-[#7C3AED] uppercase">
                Phase 3
              </div>
              <h2 className="text-sm font-extrabold text-[#1A1A1A]">
                Legal &amp; Compliance
              </h2>
            </div>
          </div>

          <div className="grid gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Business Registration # <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="text"
                required
                value={regNumber}
                onChange={(e) => setRegNumber(e.target.value)}
                placeholder="e.g. SECP-0209911"
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Country of Registration <span className="text-[#EF4444]">*</span>
              </label>
              <select
                value={countryOfRegistration}
                onChange={(e) => setCountryOfRegistration(e.target.value)}
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              >
                {REGISTRATION_COUNTRIES.map((country) => (
                  <option key={country} value={country}>
                    {country}
                  </option>
                ))}
              </select>
            </div>

            {countryOfRegistration === 'Other' && (
              <div className="sm:col-span-2">
                <label className="mb-1 block text-xs font-semibold text-[#475569]">
                  Specify Country <span className="text-[#EF4444]">*</span>
                </label>
                <input
                  type="text"
                  required
                  value={customCountry}
                  onChange={(e) => setCustomCountry(e.target.value)}
                  placeholder="Enter country of incorporation"
                  className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
                />
              </div>
            )}

            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Year Founded <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                required
                min={1990}
                max={currentYear}
                value={yearFounded}
                onChange={(e) => setYearFounded(e.target.value)}
                placeholder={String(currentYear)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Entity / Business Type <span className="text-[#EF4444]">*</span>
              </label>
              <select
                value={businessType}
                onChange={(e) => setBusinessType(e.target.value)}
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              >
                {ENTITY_TYPES.map((type) => (
                  <option key={type} value={type}>
                    {type}
                  </option>
                ))}
              </select>
            </div>
          </div>

          <label className="flex cursor-pointer items-start gap-3 rounded-xl border border-[#E2E8F0] bg-[#FAFAFB] p-3.5 text-xs text-[#334155]">
            <input
              type="checkbox"
              checked={documentsConfirmed}
              onChange={(e) => setDocumentsConfirmed(e.target.checked)}
              className="mt-0.5 h-4 w-4 rounded border-[#CBD5E1] text-[#1A1A1A] focus:ring-[#3B82F6]"
            />
            <span className="flex-1">
              <span className="flex items-center gap-1.5 font-bold text-[#1A1A1A]">
                <FileCheck2 className="h-3.5 w-3.5 text-[#7C3AED]" />
                Supporting Registration Documents Ready
              </span>
              <span className="mt-0.5 block text-[11px] text-[#64748B]">
                I confirm our incorporation certificate and legal filings match the details above
                for admin verification.
              </span>
            </span>
          </label>
        </div>

        {/* Phase 4: Traction & Financial Terms */}
        <div className="space-y-5 border-t border-[#E2E8F0] pt-6">
          <div className="flex items-center gap-2.5 border-b border-[#E2E8F0] pb-3">
            <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-[#FFF7ED] text-[#EA580C]">
              <TrendingUp className="h-4 w-4" />
            </span>
            <div>
              <div className="text-[10px] font-bold tracking-wider text-[#EA580C] uppercase">
                Phase 4
              </div>
              <h2 className="text-sm font-extrabold text-[#1A1A1A]">
                Traction &amp; Financial Terms
              </h2>
            </div>
          </div>

          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Current Stage <span className="text-[#EF4444]">*</span>
              </label>
              <select
                value={stage}
                onChange={(e) => setStage(e.target.value)}
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              >
                <option>Pre-Seed</option>
                <option>Seed</option>
                <option>Series A</option>
                <option>Series B</option>
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Monthly Revenue
              </label>
              <input
                type="text"
                value={monthlyRevenue}
                onChange={(e) => setMonthlyRevenue(e.target.value)}
                placeholder="e.g. $12,000 MRR or Pre-revenue"
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Customer Count <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                min={0}
                required
                value={customerCount}
                onChange={(e) => setCustomerCount(e.target.value)}
                placeholder="0"
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Target Raise (USD) <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                min={1}
                required
                value={targetAmount}
                onChange={(e) => setTargetAmount(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Equity Offered (%) <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                min={0.1}
                max={100}
                step="0.1"
                required
                value={equityOffered}
                onChange={(e) => setEquityOffered(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Valuation (USD) <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                min={1}
                required
                value={valuation}
                onChange={(e) => setValuation(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
          </div>

          {/* Use of Funds Allocation Builder */}
          <div className="space-y-3 rounded-2xl border border-[#E2E8F0] bg-[#FAFAFB] p-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div>
                <div className="text-xs font-bold text-[#1A1A1A]">
                  Use of Funds Allocation <span className="text-[#EF4444]">*</span>
                </div>
                <p className="text-[11px] text-[#64748B]">
                  Break down how raised capital will be deployed (must total 100%).
                </p>
              </div>
              <span
                className={`font-mono-num rounded-full px-2.5 py-0.5 text-[11px] font-bold ${
                  Math.round(allocationTotal) === 100
                    ? 'bg-[#DCFCE7] text-[#15803D]'
                    : 'bg-[#FEF3C7] text-[#B45309]'
                }`}
              >
                Total: {allocationTotal}%
              </span>
            </div>

            <div className="h-2 w-full overflow-hidden rounded-full bg-[#E2E8F0]">
              <div
                className={`h-full rounded-full transition-all ${
                  Math.round(allocationTotal) === 100
                    ? 'bg-[#16A34A]'
                    : allocationTotal > 100
                      ? 'bg-[#DC2626]'
                      : 'bg-[#3B82F6]'
                }`}
                style={{ width: `${Math.min(100, Math.max(0, allocationTotal))}%` }}
              />
            </div>

            <div className="space-y-2">
              {allocations.map((row) => (
                <div key={row.id} className="flex items-center gap-2">
                  <input
                    type="text"
                    value={row.label}
                    onChange={(e) => updateAllocationRow(row.id, { label: e.target.value })}
                    placeholder="Category (e.g. Engineering)"
                    className="flex-1 rounded-xl border border-[#E2E8F0] bg-white px-3 py-2 text-xs focus:border-[#1A1A1A] focus:outline-none"
                  />
                  <div className="relative w-24 shrink-0">
                    <input
                      type="number"
                      min={0}
                      max={100}
                      value={row.percent}
                      onChange={(e) => updateAllocationRow(row.id, { percent: e.target.value })}
                      className="font-mono-num w-full rounded-xl border border-[#E2E8F0] bg-white py-2 pr-7 pl-3 text-xs font-bold focus:border-[#1A1A1A] focus:outline-none"
                    />
                    <span className="pointer-events-none absolute top-1/2 right-2.5 -translate-y-1/2 text-[11px] font-semibold text-[#64748B]">
                      %
                    </span>
                  </div>
                  <button
                    type="button"
                    disabled={allocations.length <= 1}
                    onClick={() => removeAllocationRow(row.id)}
                    title="Remove allocation"
                    aria-label="Remove allocation"
                    className="inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-lg text-[#94A3B8] transition hover:bg-[#FEE2E2] hover:text-[#DC2626] disabled:opacity-30"
                  >
                    <Trash2 className="h-3.5 w-3.5" />
                  </button>
                </div>
              ))}
            </div>

            <button
              type="button"
              onClick={addAllocationRow}
              className="inline-flex items-center gap-1.5 rounded-lg border border-dashed border-[#CBD5E1] bg-white px-3 py-1.5 text-[11px] font-semibold text-[#334155] transition hover:border-[#1A1A1A] hover:text-[#1A1A1A]"
            >
              <Plus className="h-3.5 w-3.5" />
              Add Category
            </button>
          </div>
        </div>

        {formError && (
          <div className="rounded-xl border border-[#EF4444]/30 bg-[#FEF2F2] px-4 py-3 text-xs font-semibold text-[#DC2626]">
            {formError}
          </div>
        )}

        <button
          type="submit"
          className="w-full rounded-xl bg-[#1A1A1A] py-3 text-sm font-semibold text-white shadow-xs transition hover:bg-[#2E2E2E]"
        >
          Submit Startup for Review
        </button>
      </form>
    </div>
  );
};
