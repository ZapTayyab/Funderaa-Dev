import React, { useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  ArrowLeft,
  Building2,
  CheckCircle2,
  Eye,
  Globe,
  ImagePlus,
  Link2,
  Rocket,
  Trash2,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { StartupCard } from '../components/StartupCard';
import { LaunchRoundModal } from '../components/LaunchRoundModal';
import { isRoundOpen } from '../utils/calculators';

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

  const [name, setName] = useState('');
  const [industry, setIndustry] = useState('Data & AI');
  const [location, setLocation] = useState('Lahore, Pakistan');
  const [stage, setStage] = useState('Seed');
  const [teamSize, setTeamSize] = useState('8');
  const [targetAmount, setTargetAmount] = useState('200000');
  const [equityOffered, setEquityOffered] = useState('10');
  const [valuation, setValuation] = useState('2000000');
  const [website, setWebsite] = useState('');
  const [bannerUrl, setBannerUrl] = useState('');
  const [bannerFileName, setBannerFileName] = useState<string | null>(null);
  const [bannerMode, setBannerMode] = useState<'upload' | 'url'>('upload');
  const [regNumber, setRegNumber] = useState('SECP-0209911');
  const [monthlyRevenue, setMonthlyRevenue] = useState('$12,000 MRR');
  const [description, setDescription] = useState('');
  const [formError, setFormError] = useState<string | null>(null);
  const [createdId, setCreatedId] = useState<string | null>(null);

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

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setFormError(null);

    const trimmedWebsite = website.trim();
    const trimmedBanner = bannerUrl.trim();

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

    const created = createStartup({
      name: name.trim(),
      industry,
      location: location.trim(),
      currentStage: stage,
      teamSize: Number(teamSize) || 1,
      targetAmount: Number(targetAmount) || 100000,
      equityOffered: Number(equityOffered) || 10,
      valuation: Number(valuation) || 1000000,
      website: trimmedWebsite,
      bannerUrl: trimmedBanner,
      businessRegNumber: regNumber.trim() || undefined,
      monthlyRevenue: monthlyRevenue.trim() || undefined,
      description: description.trim(),
    });
    if (created) {
      setCreatedId(created.startupNumber);
      setName('');
      setWebsite('');
      setBannerUrl('');
      setBannerFileName(null);
      setDescription('');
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
          New startup submissions enter Admin moderation before launching public funding rounds.
        </p>
      </div>

      {createdId && (
        <div className="flex items-center justify-between rounded-2xl border border-[#16A34A]/30 bg-[#F0FDF4] px-4 py-3 text-xs font-semibold text-[#15803D]">
          <div className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4" />
            <span>Startup {createdId} submitted for admin review!</span>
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
        className="space-y-6 rounded-[24px] border border-black/[0.06] bg-white p-6 shadow-[0_8px_30px_-16px_rgba(15,23,42,0.12)] sm:p-7"
      >
        {/* Startup Banner Upload (Mandatory) */}
        <div className="space-y-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div>
              <label className="flex items-center gap-1.5 text-sm font-bold text-[#1A1A1A]">
                <ImagePlus className="h-4 w-4 text-[#3B82F6]" />
                Startup Banner Image <span className="text-[#EF4444]">*</span>
              </label>
              <p className="mt-0.5 text-xs text-[#64748B]">
                Displayed across marketplace and investor startup cards (16:9 recommended).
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

        <div className="border-t border-[#E2E8F0] pt-5">
          <div className="mb-4 flex items-center gap-2 text-sm font-bold text-[#1A1A1A]">
            <Building2 className="h-4 w-4 text-[#3B82F6]" />
            <span>Company &amp; Financial Profile</span>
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
              <label className="mb-1 block text-xs font-semibold text-[#475569]">Industry</label>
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
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">Location</label>
              <input
                type="text"
                value={location}
                onChange={(e) => setLocation(e.target.value)}
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Current Stage
              </label>
              <select
                value={stage}
                onChange={(e) => setStage(e.target.value)}
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              >
                <option>Pre-Seed</option>
                <option>Seed</option>
                <option>Series A</option>
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Target Raise (USD) <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                required
                value={targetAmount}
                onChange={(e) => setTargetAmount(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Valuation (USD) <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                required
                value={valuation}
                onChange={(e) => setValuation(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">
                Equity Offered (%) <span className="text-[#EF4444]">*</span>
              </label>
              <input
                type="number"
                required
                value={equityOffered}
                onChange={(e) => setEquityOffered(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-[#475569]">Team Size</label>
              <input
                type="number"
                value={teamSize}
                onChange={(e) => setTeamSize(e.target.value)}
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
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
                className="font-mono-num w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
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
                className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
              />
            </div>
          </div>
        </div>

        {/* Mandatory Website Field */}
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
            Pitch &amp; Business Description <span className="text-[#EF4444]">*</span>
          </label>
          <textarea
            rows={4}
            required
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            placeholder="Describe your product, traction, and use of funds..."
            className="w-full rounded-xl border border-[#E2E8F0] px-3.5 py-2.5 text-sm focus:border-[#1A1A1A] focus:outline-none"
          />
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
