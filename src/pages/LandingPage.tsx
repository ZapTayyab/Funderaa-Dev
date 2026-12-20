import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { motion, MotionConfig } from 'framer-motion';
import {
  ArrowRight,
  CheckCircle2,
  KeyRound,
  Lock,
  ShieldCheck,
} from 'lucide-react';
import {
  CountUpMetric,
  LUXURY_EASE,
  MaskedLine,
  ParallaxPhoto,
  ParallaxStage,
  Reveal,
  TiltCard,
} from '../components/LandingMotion';
import archGlassImg from '../assets/images/scenario_arch_glass_1797598803447.jpg';
import archConcreteImg from '../assets/images/scenario_arch_concrete_1797598803294.jpg';
import archCurvesImg from '../assets/images/scenario_arch_curves_1797598804408.jpg';
import archCopperImg from '../assets/images/scenario_arch_copper_1797600646043.jpg';
import archMonolithImg from '../assets/images/scenario_arch_monolith_1797600645086.jpg';
import splitGlobalImg from '../assets/images/split_global_skyline_1797598803543.jpg';
import splitFoundersImg from '../assets/images/split_founders_studio_1797598805652.jpg';
import splitInvestorImg from '../assets/images/split_investor_terminal_1797598804940.jpg';
import handPhoneLedgerImg from '../assets/images/hand_phone_funderaa_exact_1797601339125.jpg';
import dualPhonesGlobalImg from '../assets/images/dual_phones_global_transfer_1797602805156.jpg';

const SCENARIO_CARDS = [
  {
    audience: 'Traders',
    amount: '8,520.70',
    submetric: '2.35',
    unit: 'ETH',
    caption: 'Trading Account',
    image: archGlassImg,
    tint: 'from-black/60 via-black/10 to-transparent',
  },
  {
    audience: 'Investors',
    amount: '13,330.70',
    submetric: '3.44',
    unit: 'ETH',
    caption: 'Savings Account',
    image: archConcreteImg,
    tint: 'from-black/60 via-black/10 to-transparent',
  },
  {
    audience: 'Family & Friends',
    amount: '4,480.65',
    submetric: '1.18',
    unit: 'ETH',
    caption: 'Family Vault',
    image: archCurvesImg,
    tint: 'from-black/60 via-black/10 to-transparent',
  },
  {
    audience: 'Organizations',
    amount: '36,320.75',
    submetric: '9.64',
    unit: 'ETH',
    caption: 'Company Vault',
    image: archCopperImg,
    tint: 'from-black/60 via-black/10 to-transparent',
  },
  {
    audience: 'Casual',
    amount: '5,630.45',
    submetric: '1.48',
    unit: 'ETH',
    caption: 'Main Account',
    image: archMonolithImg,
    tint: 'from-black/55 via-black/10 to-transparent',
  },
];

export const LandingPage: React.FC = () => {
  const navigate = useNavigate();
  const [emailInput, setEmailInput] = useState('');
  const [emailError, setEmailError] = useState<string | null>(null);
  const [navVisible, setNavVisible] = useState(true);
  const [isScrolledPastTop, setIsScrolledPastTop] = useState(false);

  useEffect(() => {
    let lastScrollY = Math.max(window.scrollY, 0);
    let ticking = false;

    const updateScrollState = () => {
      const currentY = Math.max(window.scrollY, 0);
      if (currentY <= 40) {
        setIsScrolledPastTop(false);
        setNavVisible(true);
        lastScrollY = currentY;
      } else {
        setIsScrolledPastTop(true);
        const delta = currentY - lastScrollY;
        if (Math.abs(delta) >= 8) {
          setNavVisible(delta < 0);
          lastScrollY = currentY;
        }
      }
      ticking = false;
    };

    const handleScroll = () => {
      if (!ticking) {
        ticking = true;
        window.requestAnimationFrame(updateScrollState);
      }
    };

    updateScrollState();
    window.addEventListener('scroll', handleScroll, { passive: true });
    return () => window.removeEventListener('scroll', handleScroll);
  }, []);

  const scrollTo = (id: string) => {
    const el = document.getElementById(id);
    if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  };

  const handleWaitlistStart = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = emailInput.trim();
    if (trimmed && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmed)) {
      setEmailError('Please enter a valid email address.');
      return;
    }
    setEmailError(null);
    navigate('/register');
  };

  return (
    <MotionConfig reducedMotion="user">
    <div className="min-h-screen bg-white text-[#1C1E21]">
      {/* 1a. Top-Anchored Brand Wordmark (scrolls naturally with hero, does not glide on scroll-up) */}
      <div className="pointer-events-none absolute top-0 right-0 left-0 z-40">
        <div className="mx-auto flex max-w-[1440px] items-center justify-between px-[clamp(24px,4.5vw,68px)] pt-6 pb-2">
          <button
            type="button"
            onClick={() => scrollTo('hero')}
            className="pointer-events-auto flex h-[40px] shrink-0 items-center gap-2 text-[19px] font-bold tracking-tight whitespace-nowrap text-[#1A1A1A]"
          >
            <svg width="18" height="18" viewBox="0 0 18 18" fill="none" aria-hidden="true">
              <circle cx="5" cy="5.2" r="2.6" fill="#1A1A1A" />
              <circle cx="12.8" cy="5.2" r="2.6" fill="#1A1A1A" />
              <circle cx="8.9" cy="9" r="2.3" fill="#3B82F6" />
              <circle cx="5" cy="12.8" r="2.6" fill="#1A1A1A" />
            </svg>
            <span>Funderaa</span>
          </button>
        </div>
      </div>

      {/* 1b. Smart-Scroll Fixed Floating Pill Navigation Bar */}
      <header
        className={`pointer-events-none fixed top-0 right-0 left-0 z-50 flex justify-center bg-transparent pt-6 pb-2 transition-transform duration-[280ms] ease-[cubic-bezier(0.22,1,0.36,1)] ${
          navVisible ? 'translate-y-0' : '-translate-y-[120%]'
        }`}
      >
        <nav
          className={`pointer-events-auto hidden items-center gap-7 rounded-full px-[26px] py-[10px] text-[12.5px] font-medium text-[#4B5563] transition-[background-color,border-color,box-shadow,backdrop-filter] duration-200 md:flex ${
            isScrolledPastTop
              ? 'border border-[rgba(0,0,0,0.06)] bg-[rgba(255,255,255,0.85)] shadow-[0_8px_24px_-10px_rgba(0,0,0,0.1)] backdrop-blur-[14px]'
              : 'border border-black/[0.05] bg-[#FAFAFB] shadow-[0_8px_24px_-10px_rgba(0,0,0,0.08)]'
          }`}
        >
            <button
              type="button"
              onClick={() => scrollTo('overview')}
              className="shrink-0 whitespace-nowrap transition-colors hover:text-[#111827]"
            >
              Investors
            </button>
            <button
              type="button"
              onClick={() => scrollTo('scenarios')}
              className="shrink-0 whitespace-nowrap transition-colors hover:text-[#111827]"
            >
              Founders
            </button>
            <button
              type="button"
              onClick={() => scrollTo('capabilities')}
              className="shrink-0 whitespace-nowrap transition-colors hover:text-[#111827]"
            >
              How It Works
            </button>
            <button
              type="button"
              onClick={() => scrollTo('security')}
              className="shrink-0 whitespace-nowrap transition-colors hover:text-[#111827]"
            >
              Verification
            </button>
        </nav>
      </header>

      {/* 2. Exact Kinetic Display Hero fitting cleanly within 100svh */}
      <section
        id="hero"
        className="mx-auto flex min-h-[100svh] max-w-[1440px] flex-col justify-between overflow-x-clip px-[clamp(24px,4.5vw,68px)] pt-20 pb-10"
      >
        <div className="relative my-auto w-full pt-2 sm:pt-4">
          <h1 className="font-['Inter','Plus_Jakarta_Sans',-apple-system,sans-serif] text-[clamp(2.35rem,10.2vw,4.5rem)] leading-[0.92] font-medium tracking-[-0.048em] text-[#1A1A1A] select-none sm:text-[clamp(4.5rem,11.2vw,10.2rem)]">
            {/* Row 1: Make + Top 3D Capsule Slot with logos gliding INTO the black pill */}
            <span className="relative flex items-baseline gap-[clamp(14px,2.2vw,34px)]">
              <span>Make</span>

              <span className="relative inline-flex translate-y-[0.06em] items-center">
                {/* 3D Dark Capsule Back & Interior */}
                <span
                  aria-hidden="true"
                  className="relative z-10 inline-flex h-[clamp(42px,10vw,68px)] w-[clamp(108px,26vw,180px)] rounded-full bg-[radial-gradient(120%_140%_at_50%_18%,#2E2E2E_0%,#141414_48%,#0A0A0A_85%,#222222_100%)] ring-1 ring-inset ring-white/10 shadow-[inset_0_10px_22px_rgba(0,0,0,0.9),0_12px_26px_-8px_rgba(0,0,0,0.18)] sm:h-[clamp(68px,7.2vw,94px)] sm:w-[clamp(180px,20vw,260px)]"
                />

                {/* Tether (USDT) gliding into top capsule */}
                <span
                  aria-hidden="true"
                  style={{ animationDelay: '-0.9s' }}
                  className="animate-hero-pill-enter pointer-events-none absolute top-0 left-0 z-20 flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] items-center justify-center rounded-[12px] bg-white shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px]"
                >
                  <span className="flex h-[62%] w-[62%] items-center justify-center rounded-full bg-[#44A893] text-[clamp(0.75rem,2vw,1.15rem)] font-extrabold tracking-normal text-white">
                    ₮
                  </span>
                </span>

                {/* USDC entering upper edge of top capsule */}
                <span
                  aria-hidden="true"
                  style={{ animationDelay: '-2.7s' }}
                  className="animate-hero-pill-enter pointer-events-none absolute top-0 left-0 z-20 flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] items-center justify-center rounded-[12px] bg-white shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px]"
                >
                  <span className="flex h-[62%] w-[62%] items-center justify-center rounded-full bg-[#2775CA] text-[clamp(0.65rem,1.5vw,0.95rem)] font-extrabold tracking-normal text-white">
                    ($)
                  </span>
                </span>

                {/* ETH descending deep inside top capsule */}
                <span
                  aria-hidden="true"
                  style={{ animationDelay: '-4.5s' }}
                  className="animate-hero-pill-enter pointer-events-none absolute top-0 left-0 z-20 flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] items-center justify-center rounded-[12px] bg-gradient-to-br from-white to-[#E2E8F0] shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px]"
                >
                  <svg viewBox="0 0 24 24" className="h-[54%] w-[54%]" fill="#1E293B">
                    <path d="M12 2L5.5 12.2L12 16L18.5 12.2L12 2ZM12 17.5L5.5 13.7L12 22L18.5 13.7L12 17.5Z" />
                  </svg>
                </span>

                {/* Front lower rim of top black capsule so entering tokens tuck inside */}
                <span
                  aria-hidden="true"
                  className="pointer-events-none absolute inset-0 z-30 rounded-full bg-[linear-gradient(180deg,transparent_0%,transparent_60%,rgba(10,10,10,0.9)_84%,#222222_100%)]"
                />
              </span>
            </span>

            {/* Row 2: [$] your money [€] */}
            <span className="mt-[clamp(6px,0.8vw,14px)] flex items-center justify-center gap-[clamp(10px,2vw,28px)] whitespace-nowrap">
              <span
                aria-hidden="true"
                className="inline-flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] shrink-0 items-center justify-center rounded-[12px] border border-black/[0.04] bg-white text-[clamp(1.15rem,4.2vw,1.6rem)] font-medium tracking-normal text-[#374151] shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px] sm:text-[clamp(1.6rem,2.5vw,2.3rem)]"
              >
                $
              </span>
              <span>your money</span>
              <span
                aria-hidden="true"
                className="inline-flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] shrink-0 items-center justify-center rounded-[12px] border border-black/[0.04] bg-white text-[clamp(1.15rem,4.2vw,1.6rem)] font-medium tracking-normal text-[#374151] shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px] sm:text-[clamp(1.6rem,2.5vw,2.3rem)]"
              >
                €
              </span>
            </span>

            {/* Row 3: Bottom 3D Capsule Slot with logos emerging OUT of the second black pill + move. */}
            <span className="mt-[clamp(6px,0.8vw,14px)] flex items-baseline justify-end gap-[clamp(14px,2vw,28px)]">
              <span className="relative inline-flex translate-y-[0.06em] items-center">
                {/* 3D Dark Capsule Back & Interior */}
                <span
                  aria-hidden="true"
                  className="relative z-10 inline-flex h-[clamp(42px,10vw,68px)] w-[clamp(108px,26vw,180px)] rounded-full bg-[radial-gradient(120%_140%_at_50%_18%,#2E2E2E_0%,#141414_48%,#0A0A0A_85%,#222222_100%)] ring-1 ring-inset ring-white/10 shadow-[inset_0_10px_22px_rgba(0,0,0,0.9),0_12px_26px_-8px_rgba(0,0,0,0.18)] sm:h-[clamp(68px,7.2vw,94px)] sm:w-[clamp(180px,20vw,260px)]"
                />

                {/* OP emerging from upper-left interior of second capsule */}
                <span
                  aria-hidden="true"
                  style={{ animationDelay: '-0.85s' }}
                  className="animate-hero-pill-exit pointer-events-none absolute top-0 left-0 z-20 flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] items-center justify-center rounded-[12px] bg-white shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px]"
                >
                  <span className="flex h-[62%] w-[62%] items-center justify-center rounded-full bg-[#EF4444] text-[clamp(0.55rem,1.2vw,0.85rem)] font-black tracking-tight text-white">
                    OP
                  </span>
                </span>

                {/* Base crossing over bottom rim of second capsule */}
                <span
                  aria-hidden="true"
                  style={{ animationDelay: '-2.65s' }}
                  className="animate-hero-pill-exit pointer-events-none absolute top-0 left-0 z-20 flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] items-center justify-center rounded-[12px] bg-white shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px]"
                >
                  <span className="h-[62%] w-[62%] rounded-full bg-[conic-gradient(from_180deg,#FFFFFF_0deg,#3B82F6_120deg,#1D4ED8_260deg,#93C5FD_360deg)]" />
                </span>

                {/* Arbitrum gliding out below-right */}
                <span
                  aria-hidden="true"
                  style={{ animationDelay: '-4.45s' }}
                  className="animate-hero-pill-exit pointer-events-none absolute top-0 left-0 z-20 flex h-[clamp(36px,9vw,56px)] w-[clamp(36px,9vw,56px)] items-center justify-center rounded-[12px] bg-white shadow-[0_14px_30px_-8px_rgba(0,0,0,0.14),0_2px_8px_rgba(0,0,0,0.04)] sm:h-[clamp(56px,5.8vw,76px)] sm:w-[clamp(56px,5.8vw,76px)] sm:rounded-[18px]"
                >
                  <svg viewBox="0 0 24 24" className="h-[56%] w-[56%]" fill="none">
                    <path d="M12 2L20.5 7V17L12 22L3.5 17V7L12 2Z" fill="#1E293B" />
                    <path d="M11 8L7.5 16H9.8L12.1 10.5L11 8Z" fill="#FFFFFF" />
                    <path d="M13.3 8L11.5 12.4L13.1 16H15.5L13.3 8Z" fill="#38BDF8" />
                  </svg>
                </span>

                {/* Front upper rim of second black capsule so tokens emerge from inside */}
                <span
                  aria-hidden="true"
                  className="pointer-events-none absolute inset-0 z-30 rounded-full bg-[linear-gradient(180deg,#2A2A2A_0%,#0A0A0A_28%,rgba(10,10,10,0.62)_48%,transparent_70%)]"
                />
              </span>

              <span className="relative inline-flex items-baseline">
                <span>move.</span>
                {/* Subtle tilted pointer arrow below period */}
                <svg
                  aria-hidden="true"
                  viewBox="0 0 28 28"
                  className="pointer-events-none -ml-2 translate-y-4 h-7 w-7 drop-shadow-[0_6px_10px_rgba(15,23,42,0.14)] sm:-ml-3 sm:translate-y-6 sm:h-9 sm:w-9"
                  fill="none"
                >
                  <path
                    d="M6 4L22 12.5L14.2 15L11.5 22.8L6 4Z"
                    fill="#FFFFFF"
                    stroke="#E5E7EB"
                    strokeWidth="1.2"
                    strokeLinejoin="round"
                  />
                </svg>
              </span>
            </span>
          </h1>
        </div>

        {/* Bottom-left description & Launch Portal CTA */}
        <div className="mt-8 max-w-[280px] sm:mt-4">
          <p className="text-[14.5px] leading-[1.55] text-[#6B7280]">
            Experience a transparent and efficient way to invest in vetted startups and receive
            on-chain returns worldwide.
          </p>
          <div className="mt-[18px]">
            <button
              type="button"
              onClick={() => navigate('/login')}
              className="inline-flex h-[44px] items-center justify-center rounded-full bg-gradient-to-b from-[#5A5D61] to-[#26282B] px-[24px] text-[14px] font-semibold whitespace-nowrap text-white shadow-[0_10px_24px_rgba(28,30,33,0.18)] transition hover:brightness-110"
            >
              Launch Portal
            </button>
          </div>
        </div>
      </section>

      {/* 3. Editorial Value Statement + Hand-Held Smartphone Showcase */}
      <section
        id="overview"
        className="mx-auto max-w-[1440px] overflow-x-clip px-[clamp(24px,4.5vw,68px)] pt-16 pb-20 lg:pt-24 lg:pb-28"
      >
        <div className="grid items-stretch gap-10 lg:grid-cols-12">
          <div className="flex flex-col justify-between lg:col-span-6">
            <h2 className="max-w-[600px] font-['Inter','Plus_Jakarta_Sans',-apple-system,sans-serif] text-[clamp(2rem,3.6vw,3.15rem)] leading-[1.08] font-medium tracking-[-0.038em] text-[#1A1A1A]">
              <MaskedLine delay={0}>A ledger that can do more.</MaskedLine>
              <MaskedLine delay={0.1}>— Built to be your new and</MaskedLine>
              <MaskedLine delay={0.2}>only startup investing hub.</MaskedLine>
            </h2>

            <Reveal delay={0.22} y={20} className="mt-16 max-w-[310px] lg:mt-0 lg:pb-6">
              <motion.div
                initial={{ scaleX: 0 }}
                whileInView={{ scaleX: 1 }}
                viewport={{ once: true, amount: 'some' }}
                transition={{ duration: 0.7, delay: 0.28, ease: LUXURY_EASE }}
                className="mb-3 h-[2px] w-10 origin-left rounded-full bg-gradient-to-r from-[#1A1A1A] to-[#3B82F6]"
              />
              <h3 className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[15px] font-medium tracking-[-0.015em] text-[#1A1A1A]">
                Introducing Funderaa Ledger
              </h3>
              <p className="mt-1.5 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[14px] leading-[1.48] text-[#9CA3AF]">
                A transparent dual-ledger that gives back your financial control and enables
                verifiable startup investing and instant on-chain profit payouts.
              </p>
            </Reveal>
          </div>

          <div className="relative flex items-end justify-center pt-4 lg:col-span-6 lg:justify-end lg:pt-8">
            <ParallaxStage
              offsetY={[42, -26]}
              scaleRange={[0.95, 1.03]}
              className="relative w-full max-w-[390px] sm:max-w-[440px] lg:translate-x-2"
            >
              {/* Soft ambient halo behind phone */}
              <motion.div
                aria-hidden="true"
                animate={{ scale: [1, 1.07, 1], opacity: [0.32, 0.52, 0.32] }}
                transition={{ duration: 6.5, repeat: Infinity, ease: 'easeInOut' }}
                className="pointer-events-none absolute top-1/2 left-1/2 h-[72%] w-[72%] -translate-x-1/2 -translate-y-1/2 transform-gpu rounded-full bg-radial from-[#3B82F6]/16 via-[#00C896]/10 to-transparent blur-3xl will-change-transform"
              />

              {/* Floating Sepolia Proof Pill */}
              <motion.div
                initial={{ opacity: 0, x: -24, y: 10 }}
                whileInView={{ opacity: 1, x: 0, y: 0 }}
                viewport={{ once: true, amount: 'some' }}
                transition={{ duration: 0.75, delay: 0.32, ease: LUXURY_EASE }}
                className="pointer-events-none absolute top-[18%] -left-4 z-20 hidden sm:block lg:-left-10"
              >
                <motion.div
                  animate={{ y: [0, -7, 0] }}
                  transition={{ duration: 4.8, repeat: Infinity, ease: 'easeInOut' }}
                  className="flex items-center gap-2 rounded-2xl border border-black/[0.06] bg-white/88 px-3.5 py-2 shadow-[0_14px_30px_-10px_rgba(15,23,42,0.16)] backdrop-blur-md"
                >
                  <span className="h-2 w-2 rounded-full bg-[#10B981]" />
                  <span className="text-[11px] font-semibold text-[#1A1A1A]">
                    Sepolia Proof Verified
                  </span>
                </motion.div>
              </motion.div>

              {/* Floating Payout Pill */}
              <motion.div
                initial={{ opacity: 0, x: 24, y: -10 }}
                whileInView={{ opacity: 1, x: 0, y: 0 }}
                viewport={{ once: true, amount: 'some' }}
                transition={{ duration: 0.75, delay: 0.45, ease: LUXURY_EASE }}
                className="pointer-events-none absolute right-2 bottom-[24%] z-20 hidden sm:block lg:-right-6"
              >
                <motion.div
                  animate={{ y: [0, 7, 0] }}
                  transition={{ duration: 5.4, repeat: Infinity, ease: 'easeInOut' }}
                  className="rounded-2xl border border-black/[0.06] bg-[#1A1A1A]/92 px-3.5 py-2 text-white shadow-[0_14px_30px_-10px_rgba(15,23,42,0.28)] backdrop-blur-md"
                >
                  <div className="text-[9.5px] font-medium text-white/65">Profit Released</div>
                  <div className="font-mono-num text-[12px] font-bold text-[#34D399]">+$3,250</div>
                </motion.div>
              </motion.div>

              <div className="relative overflow-hidden">
                <img
                  src={handPhoneLedgerImg}
                  alt="Hand holding titanium smartphone displaying the Funderaa Ledger balance, Sepolia proof notifications, and profit distributions"
                  decoding="async"
                  fetchPriority="high"
                  referrerPolicy="no-referrer"
                  className="block h-auto w-full object-contain"
                />
                {/* Soft bottom edge mist fade to blend seamlessly into pure white */}
                <div
                  aria-hidden="true"
                  className="pointer-events-none absolute inset-x-0 bottom-0 h-16 bg-gradient-to-t from-white via-white/50 to-transparent"
                />
              </div>
            </ParallaxStage>
          </div>
        </div>
      </section>

      {/* 3b. Full Coverage List Strip */}
      <section className="mx-auto max-w-[1440px] px-[clamp(24px,4.5vw,68px)] pt-2 pb-20 lg:pb-28">
        <Reveal y={16}>
          <div className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13.5px] font-medium text-[#1A1A1A]">
            Full coverage list
          </div>
          <div className="mt-0.5 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13px] text-[#9CA3AF]">
            Available on all EVM Chains
          </div>
        </Reveal>

        <motion.div
          initial="hidden"
          whileInView="show"
          viewport={{ once: true, amount: 'some' }}
          variants={{
            hidden: {},
            show: { transition: { staggerChildren: 0.065, delayChildren: 0.1 } },
          }}
          className="mt-7 flex max-w-[1060px] flex-wrap items-center justify-between gap-x-8 gap-y-5 text-[#52525B]"
        >
          {/* Avalanche */}
          <motion.span
            variants={{
              hidden: { opacity: 0, y: 14 },
              show: { opacity: 0.88, y: 0, transition: { duration: 0.55, ease: LUXURY_EASE } },
            }}
            whileHover={{ y: -3, opacity: 1, scale: 1.04 }}
            className="inline-flex cursor-default items-center gap-1.5 transition-colors"
          >
            <svg viewBox="0 0 24 24" className="h-4 w-4 fill-[#9CA3AF]" aria-hidden="true">
              <circle cx="12" cy="12" r="10" fill="#D1D5DB" />
              <path d="M12 6.5L16.8 15.8H13.9L12 12L10.1 15.8H7.2L12 6.5Z" fill="#FFFFFF" />
            </svg>
            <span className="text-[10.5px] font-bold tracking-[0.12em] text-[#6B7280] uppercase">
              Avalanche
            </span>
          </motion.span>

          {/* zkSync */}
          <motion.span
            variants={{
              hidden: { opacity: 0, y: 14 },
              show: { opacity: 1, y: 0, transition: { duration: 0.55, ease: LUXURY_EASE } },
            }}
            whileHover={{ y: -3, scale: 1.04 }}
            className="inline-flex cursor-default items-center gap-1.5"
          >
            <svg viewBox="0 0 24 24" className="h-4 w-5 fill-[#52525B]" aria-hidden="true">
              <path d="M3 12L9 7.5V10.5H15V7.5L21 12L15 16.5V13.5H9V16.5L3 12Z" />
            </svg>
            <span className="text-[12.5px] font-semibold tracking-tight text-[#1F2937]">
              zkSync
            </span>
          </motion.span>

          {/* ethereum */}
          <motion.span
            variants={{
              hidden: { opacity: 0, y: 14 },
              show: { opacity: 1, y: 0, transition: { duration: 0.55, ease: LUXURY_EASE } },
            }}
            whileHover={{ y: -3, scale: 1.04 }}
            className="inline-flex cursor-default items-center gap-1.5"
          >
            <svg viewBox="0 0 24 24" className="h-4 w-4 fill-[#6B7280]" aria-hidden="true">
              <path d="M12 2L6 12.2L12 15.8L18 12.2L12 2ZM12 17.2L6 13.6L12 22L18 13.6L12 17.2Z" />
            </svg>
            <span className="text-[13px] font-normal tracking-tight text-[#9CA3AF]">ethereum</span>
          </motion.span>

          {/* polygon */}
          <motion.span
            variants={{
              hidden: { opacity: 0, y: 14 },
              show: { opacity: 1, y: 0, transition: { duration: 0.55, ease: LUXURY_EASE } },
            }}
            whileHover={{ y: -3, scale: 1.04 }}
            className="inline-flex cursor-default items-center gap-1.5"
          >
            <svg
              viewBox="0 0 24 24"
              className="h-4 w-4 stroke-[#6B7280]"
              fill="none"
              strokeWidth="2"
              aria-hidden="true"
            >
              <path d="M8.5 7.5L13 5L17.5 7.5V12.5L13 15L8.5 12.5V7.5Z" />
              <path d="M6.5 11.5L11 9L15.5 11.5V16.5L11 19L6.5 16.5V11.5Z" />
            </svg>
            <span className="text-[13px] font-semibold tracking-tight text-[#374151]">
              polygon
            </span>
          </motion.span>

          {/* Optimism */}
          <motion.span
            variants={{
              hidden: { opacity: 0, y: 14 },
              show: { opacity: 1, y: 0, transition: { duration: 0.55, ease: LUXURY_EASE } },
            }}
            whileHover={{ y: -3, scale: 1.04 }}
            className="inline-flex cursor-default items-center gap-1.5"
          >
            <span className="flex h-4 w-4 items-center justify-center rounded-full bg-[#6B7280] text-[7.5px] font-black text-white">
              OP
            </span>
            <span className="text-[12.5px] font-semibold tracking-tight text-[#374151]">
              Optimism
            </span>
          </motion.span>

          {/* GNOSIS */}
          <motion.span
            variants={{
              hidden: { opacity: 0, y: 14 },
              show: { opacity: 1, y: 0, transition: { duration: 0.55, ease: LUXURY_EASE } },
            }}
            whileHover={{ y: -3, scale: 1.04 }}
            className="inline-flex cursor-default items-center gap-1.5"
          >
            <svg viewBox="0 0 24 24" className="h-4 w-4 fill-[#374151]" aria-hidden="true">
              <path d="M4 9C7 9 9.5 10.5 12 12C14.5 10.5 17 9 20 9C18 14 15 16.5 12 17C9 16.5 6 14 4 9Z" />
            </svg>
            <span className="text-[10.5px] font-bold tracking-[0.08em] text-[#374151] uppercase">
              Gnosis
            </span>
          </motion.span>

          {/* BNB */}
          <motion.span
            variants={{
              hidden: { opacity: 0, y: 14 },
              show: { opacity: 1, y: 0, transition: { duration: 0.55, ease: LUXURY_EASE } },
            }}
            whileHover={{ y: -3, scale: 1.04 }}
            className="inline-flex cursor-default items-center gap-1.5"
          >
            <svg viewBox="0 0 24 24" className="h-4 w-4 fill-[#1F2937]" aria-hidden="true">
              <path d="M12 4L15.5 7.5L12 11L8.5 7.5L12 4ZM5 11L7.5 13.5L5 16L2.5 13.5L5 11ZM19 11L21.5 13.5L19 16L16.5 13.5L19 11ZM12 13L15.5 16.5L12 20L8.5 16.5L12 13Z" />
            </svg>
            <span className="text-[13px] font-semibold tracking-tight text-[#374151]">BNB</span>
          </motion.span>
        </motion.div>
      </section>

      {/* 4. Dual Tilted iPhones over Giant "GLOBAL TRANSFER" Watermark + 3 Preview Cards */}
      <section
        id="capabilities"
        className="mx-auto max-w-[1440px] overflow-x-clip px-[clamp(24px,4.5vw,68px)] pt-6 pb-16 lg:pb-24"
      >
        <Reveal y={20} className="relative z-30 max-w-[310px]">
          <h3 className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[14.5px] font-medium text-[#1A1A1A]">
            One platform that takes care of it all.
          </h3>
          <p className="mt-1 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13.5px] leading-[1.46] text-[#9CA3AF]">
            Whether you are committing capital to an early seed round or diversifying your
            on-chain portfolio, Funderaa has you covered.
          </p>
        </Reveal>

        {/* Dual Floating Titanium iPhones over "GLOBAL TRANSFER" Studio Render */}
        <div className="relative -mt-2 flex items-center justify-center pt-4 pb-8 sm:-mt-10 sm:pt-6 sm:pb-12">
          <div className="relative w-full max-w-[980px] overflow-hidden">
            <img
              src={dualPhonesGlobalImg}
              alt="Two floating titanium iPhones showing Funderaa global country transfers and multi-chain token portfolio over a subtle Global Transfer backdrop"
              loading="lazy"
              decoding="async"
              referrerPolicy="no-referrer"
              className="block h-auto w-full object-contain"
            />
            {/* Soft edge mist fades to blend seamlessly into pure white */}
            <div
              aria-hidden="true"
              className="pointer-events-none absolute inset-x-0 bottom-0 h-14 bg-gradient-to-t from-white via-white/45 to-transparent"
            />
            <div
              aria-hidden="true"
              className="pointer-events-none absolute inset-y-0 left-0 w-10 bg-gradient-to-r from-white to-transparent"
            />
            <div
              aria-hidden="true"
              className="pointer-events-none absolute inset-y-0 right-0 w-10 bg-gradient-to-l from-white to-transparent"
            />
          </div>
        </div>

        {/* 3 Minimalist Animated Motion-Graphic Feature Cards */}
        <div className="mt-4 grid gap-6 md:grid-cols-3">
          {/* Card 1: Send and Receive Fiat */}
          <Reveal delay={0} y={28} className="group flex flex-col">
            <motion.div
              whileHover={{ y: -5 }}
              transition={{ type: 'spring', stiffness: 260, damping: 22 }}
              className="relative flex h-[236px] items-center justify-center overflow-hidden rounded-[24px] bg-[#F7F8FA] p-6 ring-1 ring-black/[0.03] transition-shadow duration-300 group-hover:shadow-[0_22px_40px_-18px_rgba(15,23,42,0.16)]"
            >
              {/* Soft White Card Backing Sheet */}
              <div className="relative h-[184px] w-[78%] rounded-[20px] bg-white/70 shadow-[0_10px_28px_-12px_rgba(15,23,42,0.06)] [mask-image:linear-gradient(to_bottom,black_68%,transparent_100%)] [-webkit-mask-image:linear-gradient(to_bottom,black_68%,transparent_100%)]" />

              {/* Animated Cycling Fiat Currency Cards */}
              <div className="pointer-events-none absolute inset-x-0 top-[26px] mx-auto h-[180px] w-[74%]">
                {/* CAD - Canadian Dollar */}
                <div className="animate-fiat-cycle absolute inset-x-0 top-0 flex items-center gap-3 rounded-[14px] bg-white px-3.5 py-2.5 shadow-[0_14px_30px_-8px_rgba(15,23,42,0.12)]">
                  <svg viewBox="0 0 24 24" className="h-7 w-7 shrink-0 rounded-full border border-[#E5E7EB]" aria-hidden="true">
                    <clipPath id="card-flag-ca">
                      <circle cx="12" cy="12" r="12" />
                    </clipPath>
                    <g clipPath="url(#card-flag-ca)">
                      <rect width="6" height="24" x="0" fill="#DC2626" />
                      <rect width="12" height="24" x="6" fill="#FFFFFF" />
                      <rect width="6" height="24" x="18" fill="#DC2626" />
                      <path d="M12 7l1 2.2 2.2-.4-.8 2 1.6 1.2-2 .6.4 1.8h-1.8v2h-1.2v-2H9.6l.4-1.8-2-.6 1.6-1.2-.8-2 2.2.4L12 7z" fill="#DC2626" />
                    </g>
                  </svg>
                  <div className="min-w-0">
                    <div className="text-[11.5px] font-semibold tracking-tight text-[#1A1A1A]">CAD</div>
                    <div className="truncate text-[10px] text-[#9CA3AF]">Canadian Dollar</div>
                  </div>
                </div>

                {/* COP - Colombian Peso */}
                <div className="animate-fiat-cycle [animation-delay:-6.2s] absolute inset-x-0 top-0 flex items-center gap-3 rounded-[14px] bg-white px-3.5 py-2.5 shadow-[0_12px_26px_-8px_rgba(15,23,42,0.09)]">
                  <svg viewBox="0 0 24 24" className="h-7 w-7 shrink-0 rounded-full" aria-hidden="true">
                    <clipPath id="card-flag-co">
                      <circle cx="12" cy="12" r="12" />
                    </clipPath>
                    <g clipPath="url(#card-flag-co)">
                      <rect width="24" height="12" y="0" fill="#FACC15" />
                      <rect width="24" height="6" y="12" fill="#1D4ED8" />
                      <rect width="24" height="6" y="18" fill="#DC2626" />
                    </g>
                  </svg>
                  <div className="min-w-0">
                    <div className="text-[11.5px] font-semibold tracking-tight text-[#1A1A1A]">COP</div>
                    <div className="truncate text-[10px] text-[#9CA3AF]">Colombian Peso</div>
                  </div>
                </div>

                {/* NGN - Nigerian Naira */}
                <div className="animate-fiat-cycle [animation-delay:-3.4s] absolute inset-x-0 top-0 flex items-center gap-3 rounded-[14px] bg-white px-3.5 py-2.5 shadow-[0_10px_22px_-8px_rgba(15,23,42,0.08)]">
                  <svg viewBox="0 0 24 24" className="h-7 w-7 shrink-0 rounded-full border border-[#E5E7EB]" aria-hidden="true">
                    <clipPath id="card-flag-ng">
                      <circle cx="12" cy="12" r="12" />
                    </clipPath>
                    <g clipPath="url(#card-flag-ng)">
                      <rect width="8" height="24" x="0" fill="#15803D" />
                      <rect width="8" height="24" x="8" fill="#FFFFFF" />
                      <rect width="8" height="24" x="16" fill="#15803D" />
                    </g>
                  </svg>
                  <div className="min-w-0">
                    <div className="text-[11.5px] font-semibold tracking-tight text-[#1A1A1A]">NGN</div>
                    <div className="truncate text-[10px] text-[#9CA3AF]">Nigerian Naira</div>
                  </div>
                </div>
              </div>
            </motion.div>
            <h3 className="mt-4 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[15px] font-semibold tracking-[-0.015em] text-[#1A1A1A]">
              Send and Receive Fiat
            </h3>
            <p className="mt-1.5 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13.5px] leading-[1.48] text-[#9CA3AF]">
              Make payments to almost anywhere. Enjoy the convenience of bank transfers to more
              than 60 countries.
            </p>
          </Reveal>

          {/* Card 2: Invest and Transfer Crypto */}
          <Reveal delay={0.12} y={28} className="group flex flex-col">
            <motion.div
              whileHover={{ y: -5 }}
              transition={{ type: 'spring', stiffness: 260, damping: 22 }}
              className="flex h-[236px] flex-col items-center justify-center gap-2 overflow-hidden rounded-[24px] bg-[#F7F8FA] px-5 py-6 ring-1 ring-black/[0.03] transition-shadow duration-300 group-hover:shadow-[0_22px_40px_-18px_rgba(15,23,42,0.16)]"
            >
              {/* Top Tier: Polygon (widest) */}
              <div className="animate-crypto-wave flex w-[84%] items-center justify-between rounded-[14px] bg-white px-3.5 py-2.5 shadow-[0_14px_30px_-10px_rgba(15,23,42,0.1)]">
                <div className="flex items-center gap-2.5">
                  <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-[#F3E8FF] text-[#8247E5]">
                    <svg viewBox="0 0 24 24" className="h-3.5 w-3.5 fill-current" aria-hidden="true">
                      <path d="M16.2 9.4c-.4-.2-.9-.2-1.3 0l-2.8 1.6-2 1.2-2.8 1.6c-.4.2-.9.2-1.3 0l-2.2-1.3c-.4-.2-.6-.6-.6-1.1V8.8c0-.5.2-.9.6-1.1l2.2-1.3c.4-.2.9-.2 1.3 0l2.2 1.3c.4.2.6.6.6 1.1v1.4l1.9-1.1V7.7c0-.5-.2-.9-.6-1.1L7.9 4.7c-.4-.2-.9-.2-1.3 0L3.3 6.6c-.4.2-.6.6-.6 1.1v3.8c0 .5.2.9.6 1.1l3.3 1.9c.4.2.9.2 1.3 0l2.8-1.6 2-1.2 2.8-1.6c.4-.2.9-.2 1.3 0l2.2 1.3c.4.2.6.6.6 1.1v2.6c0 .5-.2.9-.6 1.1l-2.2 1.3c-.4.2-.9.2-1.3 0l-2.2-1.3c-.4-.2-.6-.6-.6-1.1v-1.4l-1.9 1.1v1.4c0 .5.2.9.6 1.1l3.3 1.9c.4.2.9.2 1.3 0l3.3-1.9c.4-.2.6-.6.6-1.1v-3.8c0-.5-.2-.9-.6-1.1l-3.3-1.9z" />
                    </svg>
                  </span>
                  <div>
                    <div className="text-[11px] leading-tight font-semibold text-[#1A1A1A]">Polygon</div>
                    <div className="text-[9px] text-[#9CA3AF]">MATIC</div>
                  </div>
                </div>
                <span className="font-mono-num text-[11px] font-semibold text-[#1A1A1A]">
                  $6,282.69
                </span>
              </div>

              {/* Middle Tier: Optimism */}
              <div className="animate-crypto-wave [animation-delay:-4s] flex w-[75%] items-center justify-between rounded-[14px] bg-white/95 px-3.5 py-2 shadow-[0_12px_26px_-10px_rgba(15,23,42,0.09)]">
                <div className="flex items-center gap-2.5">
                  <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-[#FF0420] text-[7.5px] font-black text-white">
                    OP
                  </span>
                  <div>
                    <div className="text-[10.5px] leading-tight font-semibold text-[#1A1A1A]">Optimism</div>
                    <div className="text-[8.5px] text-[#9CA3AF]">OP</div>
                  </div>
                </div>
                <span className="font-mono-num text-[10.5px] font-semibold text-[#1A1A1A]">
                  $9,550.07
                </span>
              </div>

              {/* Bottom Tier: USDC (narrowest) */}
              <div className="animate-crypto-wave [animation-delay:-2s] flex w-[66%] items-center justify-between rounded-[13px] bg-white/90 px-3 py-2 shadow-[0_10px_22px_-10px_rgba(15,23,42,0.08)]">
                <div className="flex items-center gap-2">
                  <span className="flex h-5 w-5 shrink-0 items-center justify-center rounded-full bg-[#2775CA] text-[9px] font-bold text-white">
                    $
                  </span>
                  <div>
                    <div className="text-[10px] leading-tight font-semibold text-[#1A1A1A]">USDC</div>
                    <div className="text-[8px] text-[#9CA3AF]">USDC</div>
                  </div>
                </div>
                <span className="font-mono-num text-[10px] font-semibold text-[#1A1A1A]">
                  $4,008.02
                </span>
              </div>
            </motion.div>
            <h3 className="mt-4 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[15px] font-semibold tracking-[-0.015em] text-[#1A1A1A]">
              Invest and Transfer Crypto
            </h3>
            <p className="mt-1.5 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13.5px] leading-[1.48] text-[#9CA3AF]">
              We support digital cryptocurrency payments and trading on more than 20+ EVM
              blockchains.
            </p>
          </Reveal>

          {/* Card 3: Track Digital Payments */}
          <Reveal delay={0.24} y={28} className="group flex flex-col">
            <motion.div
              whileHover={{ y: -5 }}
              transition={{ type: 'spring', stiffness: 260, damping: 22 }}
              className="relative flex h-[236px] items-center justify-end overflow-hidden rounded-[24px] bg-[#F7F8FA] py-6 pr-3 pl-8 ring-1 ring-black/[0.03] transition-shadow duration-300 group-hover:shadow-[0_22px_40px_-18px_rgba(15,23,42,0.16)]"
            >
              {/* Soft White Card Backing Sheet */}
              <div
                aria-hidden="true"
                className="pointer-events-none absolute inset-y-6 right-2 w-[78%] rounded-[20px] bg-white/75 shadow-[0_10px_26px_-10px_rgba(15,23,42,0.06)] [mask-image:linear-gradient(to_right,black_70%,transparent_100%)] [-webkit-mask-image:linear-gradient(to_right,black_70%,transparent_100%)]"
              />

              {/* Animated Payment Stream Rows */}
              <div className="relative z-10 flex w-[84%] flex-col gap-2.5">
                {/* James Hall */}
                <div className="animate-payment-highlight [animation-delay:-6s] flex items-center justify-between rounded-[14px] bg-white px-3.5 py-2.5 shadow-[0_12px_26px_-8px_rgba(15,23,42,0.1)]">
                  <div className="flex items-center gap-2.5">
                    <svg viewBox="0 0 28 28" className="h-7 w-7 shrink-0 rounded-full bg-[#E5E7EB]" aria-hidden="true">
                      <circle cx="14" cy="14" r="14" fill="#D1D5DB" />
                      <circle cx="14" cy="11" r="4.5" fill="#374151" />
                      <path d="M6.5 24c1.5-4.2 4.3-6 7.5-6s6 1.8 7.5 6" fill="#1F2937" />
                    </svg>
                    <div>
                      <div className="text-[11px] leading-tight font-semibold text-[#1A1A1A]">James Hall</div>
                      <div className="text-[9px] text-[#9CA3AF]">Received, May 13:05 PM</div>
                    </div>
                  </div>
                  <div className="text-right">
                    <div className="font-mono-num text-[11px] font-semibold text-[#10B981]">+$35.00</div>
                    <div className="text-[8.5px] font-medium text-[#9CA3AF]">USDC</div>
                  </div>
                </div>

                {/* Iva Ryan (Starts Popped Left on Frame 1) */}
                <div className="animate-payment-highlight flex items-center justify-between rounded-[14px] bg-white px-3.5 py-2.5 shadow-[0_16px_34px_-8px_rgba(15,23,42,0.14)]">
                  <div className="flex items-center gap-2.5">
                    <svg viewBox="0 0 28 28" className="h-7 w-7 shrink-0 rounded-full bg-[#F3F4F6]" aria-hidden="true">
                      <circle cx="14" cy="14" r="14" fill="#E5E7EB" />
                      <path d="M9 12c0-3.2 2.2-5.5 5-5.5s5 2.3 5 5.5v3.5H9V12z" fill="#4B5563" />
                      <circle cx="14" cy="11.5" r="3.8" fill="#FDE68A" />
                      <path d="M7.5 24c1.4-3.8 4-5.4 6.5-5.4s5.1 1.6 6.5 5.4" fill="#334155" />
                    </svg>
                    <div>
                      <div className="text-[11px] leading-tight font-semibold text-[#1A1A1A]">Iva Ryan</div>
                      <div className="text-[9px] text-[#9CA3AF]">Received, May 18:10 PM</div>
                    </div>
                  </div>
                  <div className="text-right">
                    <div className="font-mono-num text-[11px] font-semibold text-[#10B981]">+$45.00</div>
                    <div className="text-[8.5px] font-medium text-[#9CA3AF]">USDC</div>
                  </div>
                </div>

                {/* Paula Mora */}
                <div className="animate-payment-highlight [animation-delay:-3s] flex items-center justify-between rounded-[14px] bg-white px-3.5 py-2.5 shadow-[0_12px_26px_-8px_rgba(15,23,42,0.1)]">
                  <div className="flex items-center gap-2.5">
                    <svg viewBox="0 0 28 28" className="h-7 w-7 shrink-0 rounded-full bg-[#FED7AA]" aria-hidden="true">
                      <circle cx="14" cy="14" r="14" fill="#FB923C" />
                      <circle cx="14" cy="11" r="4.2" fill="#451A03" />
                      <path d="M7 24c1.5-4 4.2-5.6 7-5.6s5.5 1.6 7 5.6" fill="#0F172A" />
                    </svg>
                    <div>
                      <div className="text-[11px] leading-tight font-semibold text-[#1A1A1A]">Paula Mora</div>
                      <div className="text-[9px] text-[#9CA3AF]">Pending Request</div>
                    </div>
                  </div>
                  <div className="text-right">
                    <div className="font-mono-num text-[11px] font-semibold text-[#3B82F6]">$25.00</div>
                    <div className="text-[8.5px] font-medium text-[#9CA3AF]">EURC</div>
                  </div>
                </div>
              </div>
            </motion.div>
            <h3 className="mt-4 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[15px] font-semibold tracking-[-0.015em] text-[#1A1A1A]">
              Track Digital Payments
            </h3>
            <p className="mt-1.5 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13.5px] leading-[1.48] text-[#9CA3AF]">
              Easily track and manage all your transactions from multiple blockchain networks
              within the mobile app.
            </p>
          </Reveal>
        </div>
      </section>

      {/* 5. "Suited for every scenario." Edge-to-Edge Horizontal Marquee Architectural Strip */}
      <section id="scenarios" className="py-16 lg:py-24">
        <div className="mx-auto max-w-[1440px] px-[clamp(24px,4.5vw,68px)]">
          <Reveal y={14} className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[13.5px] font-medium text-[#9CA3AF]">
            Flexible to each different individual needs and occasions
          </Reveal>
          <h2 className="mt-1.5 font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[clamp(2.4rem,5.2vw,4.3rem)] leading-[1.04] font-semibold tracking-[-0.042em] text-[#1A1A1A]">
            <MaskedLine delay={0.08}>Suited for every scenario.</MaskedLine>
          </h2>
        </div>

        {/* Full-Bleed Dwell-and-Glide Horizontal Scrolling Track */}
        <Reveal delay={0.14} y={24} scale={0.985} className="mt-9 w-full overflow-hidden py-2">
          <div className="pl-[clamp(24px,4.5vw,68px)]">
            <div className="animate-scenario-marquee flex w-max hover:[animation-play-state:paused]">
            {[0, 1].map((dupIdx) => (
              <div
                key={dupIdx}
                aria-hidden={dupIdx === 1}
                className="flex shrink-0 gap-4 pr-4 sm:gap-5 sm:pr-5"
              >
                {SCENARIO_CARDS.map((card) => (
                  <button
                    key={`${dupIdx}-${card.audience}`}
                    type="button"
                    tabIndex={dupIdx === 1 ? -1 : 0}
                    onClick={() => navigate('/login')}
                    className="group relative aspect-[3/4.05] w-[250px] shrink-0 overflow-hidden rounded-[22px] bg-[#16181D] text-left transition-transform duration-300 hover:-translate-y-1 sm:w-[285px] lg:w-[306px]"
                  >
                    <img
                      src={card.image}
                      alt={`${card.audience} — ${card.caption}`}
                      loading="lazy"
                      decoding="async"
                      referrerPolicy="no-referrer"
                      className="h-full w-full object-cover transition-transform duration-500 group-hover:scale-105"
                    />
                    <div className={`absolute inset-0 bg-gradient-to-t ${card.tint}`} />
                    <div className="absolute inset-0 flex flex-col justify-between p-4 text-white sm:p-5">
                      <span className="inline-flex w-fit items-center rounded-full bg-black/28 px-3.5 py-1.5 text-[11px] font-medium text-white/95 backdrop-blur-md">
                        {card.audience}
                      </span>

                      <div className="mt-auto">
                        <div className="font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[10.5px] font-medium text-white/75">
                          Wallet Balance
                        </div>
                        <div className="mt-1 flex items-start gap-1">
                          <span className="font-['Inter','Plus_Jakarta_Sans',sans-serif] tabular-nums text-[28px] leading-none font-normal tracking-[-0.03em] text-white/95 sm:text-[31px]">
                            $ {card.amount}
                          </span>
                          <span className="mt-0.5 text-[9.5px] font-medium text-white/75">USD</span>
                        </div>
                        <div className="mt-1 flex items-start gap-1 font-['Inter','Plus_Jakarta_Sans',sans-serif] tabular-nums text-[12.5px] font-medium text-white/85">
                          <span>{card.submetric}</span>
                          <span className="mt-0.5 text-[8px] text-white/65">{card.unit}</span>
                        </div>

                        <div className="relative mt-3.5 flex items-center justify-center rounded-full border border-white/10 bg-black/28 px-3 py-2.5 backdrop-blur-md">
                          <span
                            aria-hidden="true"
                            className="absolute left-2 h-6 w-6 rounded-full border border-white/15 bg-white/10"
                          />
                          <span className="truncate font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[12.5px] font-medium tracking-[-0.01em] text-white/90">
                            {card.caption}
                          </span>
                        </div>
                      </div>
                    </div>
                  </button>
                ))}
              </div>
            ))}
            </div>
          </div>
        </Reveal>

        <Reveal delay={0.1} y={18} className="mx-auto mt-10 max-w-[1440px] px-[clamp(24px,4.5vw,68px)]">
          <div className="max-w-[300px]">
            <div className="text-[13.5px] font-semibold text-[#1A1A1A]">
              Organize your funds across rounds
            </div>
            <p className="mt-1.5 text-[12.5px] leading-[1.52] text-[#9CA3AF]">
              Add multiple startup allocations to clearly oversee your ownership stakes and profit
              releases from one unified ledger.
            </p>
          </div>
        </Reveal>
      </section>

      {/* 6. Three Alternating Soft-Gray Rounded Split Feature Cards */}
      <section className="mx-auto max-w-[1200px] space-y-6 overflow-x-clip px-6 py-12 lg:px-10">
        {/* Card 1 */}
        <Reveal x={-24} y={18} className="group">
          <div className="grid items-stretch overflow-hidden rounded-[28px] bg-[#F4F5F7] transition-shadow duration-300 group-hover:shadow-[0_24px_48px_-22px_rgba(15,23,42,0.16)] md:grid-cols-12">
            <div className="flex flex-col justify-between p-8 md:col-span-5 lg:p-11">
              <h3 className="text-[26px] leading-[1.12] font-semibold tracking-[-0.03em] text-[#1C1E21] lg:text-[32px]">
                Your capital just got global.
              </h3>
              <div className="mt-10">
                <div className="text-xs font-bold text-[#1C1E21]">Enter dual-ledger investing</div>
                <p className="mt-1.5 text-xs leading-relaxed text-[#6B7280]">
                  Fund verified startups seamlessly with local bank transfers or EasyPaisa mirrored
                  onto Ethereum Sepolia.
                </p>
              </div>
            </div>
            <div className="relative min-h-[260px] overflow-hidden md:col-span-7 md:min-h-[340px]">
              <ParallaxPhoto
                src={splitGlobalImg}
                alt="Global financial skyline and suspension bridge"
              />
              <div className="absolute inset-0 bg-gradient-to-t from-black/75 via-black/20 to-transparent" />
              <div className="absolute right-6 bottom-6 text-right text-white">
                <div className="font-mono-num text-4xl font-bold tracking-tight lg:text-5xl">
                  <CountUpMetric to={100} suffix="%" duration={1.5} />
                </div>
                <div className="mt-1 text-xs font-medium text-white/85">
                  On-Chain Audit Receipts
                </div>
              </div>
            </div>
          </div>
        </Reveal>

        {/* Card 2 */}
        <Reveal x={24} y={18} delay={0.08} className="group">
          <div className="grid items-stretch overflow-hidden rounded-[28px] bg-[#F4F5F7] transition-shadow duration-300 group-hover:shadow-[0_24px_48px_-22px_rgba(15,23,42,0.16)] md:grid-cols-12">
            <div className="flex flex-col justify-between p-8 md:col-span-5 lg:p-11">
              <h3 className="text-[26px] leading-[1.12] font-semibold tracking-[-0.03em] text-[#1C1E21] lg:text-[32px]">
                Release profits to investors in an instant
              </h3>
              <div className="mt-10">
                <div className="text-xs font-bold text-[#1C1E21]">No waiting days, just clicks</div>
                <p className="mt-1.5 text-xs leading-relaxed text-[#6B7280]">
                  Admins select any startup with available profits and notify every investor via
                  system alert, email, and dashboard pop-up.
                </p>
              </div>
            </div>
            <div className="relative min-h-[260px] overflow-hidden md:col-span-7 md:min-h-[340px]">
              <ParallaxPhoto
                src={splitFoundersImg}
                alt="Founders reviewing growth metrics in a sunlit studio"
              />
              <div className="absolute inset-0 bg-gradient-to-t from-black/75 via-black/20 to-transparent" />
              <div className="absolute right-6 bottom-6 text-right text-white">
                <motion.div
                  initial={{ opacity: 0, scale: 0.88 }}
                  whileInView={{ opacity: 1, scale: 1 }}
                  viewport={{ once: true, amount: 'some' }}
                  transition={{ duration: 0.65, delay: 0.2, ease: LUXURY_EASE }}
                  className="font-mono-num text-4xl font-bold tracking-tight lg:text-5xl"
                >
                  1-Click
                </motion.div>
                <div className="mt-1 text-xs font-medium text-white/85">
                  Profit Release &amp; Investor Alerts
                </div>
              </div>
            </div>
          </div>
        </Reveal>

        {/* Card 3 */}
        <Reveal x={-24} y={18} delay={0.14} className="group">
          <div className="grid items-stretch overflow-hidden rounded-[28px] bg-[#F4F5F7] transition-shadow duration-300 group-hover:shadow-[0_24px_48px_-22px_rgba(15,23,42,0.16)] md:grid-cols-12">
            <div className="flex flex-col justify-between p-8 md:col-span-5 lg:p-11">
              <h3 className="text-[26px] leading-[1.12] font-semibold tracking-[-0.03em] text-[#1C1E21] lg:text-[32px]">
                Verify credentials and release payouts
              </h3>
              <div className="mt-10">
                <div className="text-xs font-bold text-[#1C1E21]">Transparent payout workflow</div>
                <p className="mt-1.5 text-xs leading-relaxed text-[#6B7280]">
                  Investors enter bank or mobile wallet details right from their dashboard and
                  receive a green Released confirmation once cleared.
                </p>
              </div>
            </div>
            <div className="relative min-h-[260px] overflow-hidden md:col-span-7 md:min-h-[340px]">
              <ParallaxPhoto
                src={splitInvestorImg}
                alt="Entrepreneur verifying digital payment on mobile"
              />
              <div className="absolute inset-0 bg-gradient-to-t from-black/75 via-black/20 to-transparent" />
              <div className="absolute right-6 bottom-6 text-right text-white">
                <motion.div
                  initial={{ opacity: 0, scale: 0.88 }}
                  whileInView={{ opacity: 1, scale: 1 }}
                  viewport={{ once: true, amount: 'some' }}
                  transition={{ duration: 0.65, delay: 0.25, ease: LUXURY_EASE }}
                  className="font-mono-num text-4xl font-bold tracking-tight lg:text-5xl"
                >
                  0%
                </motion.div>
                <div className="mt-1 text-xs font-medium text-white/85">
                  Unverified Off-Ledger Claims
                </div>
              </div>
            </div>
          </div>
        </Reveal>
      </section>

      {/* 7. Dark Section Inversion ("And that is not all." + "Your capital means your proof.") */}
      <section
        id="security"
        className="relative mt-12 overflow-hidden rounded-[36px] bg-[#161719] py-20 text-white lg:py-28"
      >
        {/* Subtle ambient drifting studio glow */}
        <motion.div
          aria-hidden="true"
          animate={{ x: [0, 48, 0], y: [0, -24, 0], opacity: [0.18, 0.28, 0.18] }}
          transition={{ duration: 12, repeat: Infinity, ease: 'easeInOut' }}
          className="pointer-events-none absolute -top-32 left-1/4 h-[420px] w-[420px] transform-gpu rounded-full bg-[#3B82F6]/25 blur-[80px] will-change-transform"
        />
        <motion.div
          aria-hidden="true"
          animate={{ x: [0, -36, 0], y: [0, 30, 0], opacity: [0.12, 0.22, 0.12] }}
          transition={{ duration: 14, repeat: Infinity, ease: 'easeInOut' }}
          className="pointer-events-none absolute right-1/4 -bottom-32 h-[380px] w-[380px] transform-gpu rounded-full bg-[#00C896]/20 blur-[80px] will-change-transform"
        />

        <div className="relative z-10 mx-auto max-w-[1120px] px-6 lg:px-10">
          <div className="text-center">
            <h2 className="text-[36px] font-semibold tracking-[-0.035em] text-white lg:text-[52px]">
              <MaskedLine>And that is not all.</MaskedLine>
            </h2>
            <Reveal delay={0.14} y={16}>
              <p className="mx-auto mt-3 max-w-[440px] text-xs leading-relaxed text-[#9CA3AF]">
                Funderaa is built with end-to-end controls for investors, founders, and platform
                administrators.
              </p>
            </Reveal>
          </div>

          {/* Dark Bento Grid */}
          <div className="mt-12 grid gap-4 md:grid-cols-2">
            {/* Wide Top Bento Card */}
            <Reveal y={26} className="md:col-span-2">
              <div className="grid items-center gap-6 rounded-[24px] border border-white/10 bg-[#202226] p-7 md:grid-cols-12 lg:p-10">
                <div className="md:col-span-6">
                  <h3 className="text-xl leading-snug font-semibold tracking-tight text-white lg:text-2xl">
                    Managing startup capital should not be hard — Funderaa makes it simple to invest,
                    verify, and release returns.
                  </h3>
                  <motion.button
                    type="button"
                    whileHover="hover"
                    onClick={() => navigate('/blockchain-explorer')}
                    className="mt-6 inline-flex items-center gap-2 text-xs font-semibold text-[#60A5FA] hover:underline"
                  >
                    <span>Inspect live Sepolia audit stream</span>
                    <motion.span
                      variants={{ hover: { x: 5 } }}
                      transition={{ type: 'spring', stiffness: 320, damping: 20 }}
                    >
                      <ArrowRight className="h-3.5 w-3.5" />
                    </motion.span>
                  </motion.button>
                </div>
                <div className="flex justify-center md:col-span-6 md:justify-end">
                  <TiltCard maxTilt={5} className="w-full max-w-[290px]">
                    <div className="w-full rounded-[26px] border border-white/10 bg-white p-5 text-[#1C1E21] shadow-2xl">
                      <div className="flex items-center justify-between text-[11px] font-semibold text-[#6B7280]">
                        <span>Profit Distribution</span>
                        <span className="inline-flex items-center gap-1.5 font-semibold text-[#15803D]">
                          <motion.span
                            animate={{ opacity: [1, 0.35, 1], scale: [1, 1.25, 1] }}
                            transition={{ duration: 2.2, repeat: Infinity, ease: 'easeInOut' }}
                            className="h-1.5 w-1.5 rounded-full bg-[#16A34A]"
                          />
                          Released
                        </span>
                      </div>
                      <div className="font-mono-num mt-4 text-center text-3xl font-bold tracking-tight">
                        <CountUpMetric to={3250} prefix="+$" duration={1.5} />
                      </div>
                      <div className="mt-1 text-center text-[11px] text-[#6B7280]">
                        Gridline Automation · 10.0% Stake
                      </div>
                      <div className="mt-4 rounded-xl bg-[#F4F5F7] px-3 py-2 text-[11px] text-[#374151]">
                        <div className="flex justify-between">
                          <span>Payout Ref</span>
                          <span className="font-mono-num font-semibold">PAYOUT-GRD-041</span>
                        </div>
                        <div className="mt-1 flex justify-between">
                          <span>Sepolia Proof</span>
                          <span className="font-mono-num font-semibold text-[#1A73E8]">0x7e8d...4567</span>
                        </div>
                      </div>
                    </div>
                  </TiltCard>
                </div>
              </div>
            </Reveal>

            {/* Bottom-Left Bento Card */}
            <Reveal delay={0.1} y={24}>
              <div className="flex h-full flex-col justify-between rounded-[24px] border border-white/10 bg-[#202226] p-7">
                <div>
                  <h3 className="text-sm font-bold text-white">Verified Startup Due Diligence</h3>
                  <p className="mt-1.5 text-xs leading-relaxed text-[#9CA3AF]">
                    Every startup undergoes SECP registration screening, risk scoring, and dual-sided
                    founder KYC before opening a funding round.
                  </p>
                </div>
                <motion.div
                  initial="hidden"
                  whileInView="show"
                  viewport={{ once: true, amount: 'some' }}
                  variants={{
                    hidden: {},
                    show: { transition: { staggerChildren: 0.1, delayChildren: 0.18 } },
                  }}
                  className="mt-6 grid grid-cols-3 gap-2.5"
                >
                  {[
                    { name: 'Lumen Labs', code: 'FDR-104201' },
                    { name: 'PayRail Mesh', code: 'FDR-104209' },
                    { name: 'Gridline IoT', code: 'FDR-104218' },
                  ].map((s) => (
                    <motion.div
                      key={s.code}
                      variants={{
                        hidden: { opacity: 0, y: 16, scale: 0.94 },
                        show: {
                          opacity: 1,
                          y: 0,
                          scale: 1,
                          transition: { duration: 0.55, ease: LUXURY_EASE },
                        },
                      }}
                      whileHover={{ y: -4, borderColor: 'rgba(0, 200, 150, 0.45)' }}
                      className="rounded-xl border border-white/10 bg-[#17181C] p-3 text-center transition-colors"
                    >
                      <CheckCircle2 className="mx-auto h-5 w-5 text-[#00C896]" />
                      <div className="mt-2 truncate text-[11px] font-semibold text-white">
                        {s.name}
                      </div>
                      <div className="font-mono-num mt-0.5 text-[10px] text-[#9CA3AF]">{s.code}</div>
                    </motion.div>
                  ))}
                </motion.div>
              </div>
            </Reveal>

            {/* Bottom-Right Bento Card */}
            <div className="flex h-full flex-col justify-between rounded-[24px] border border-white/10 bg-[#202226] p-7">
              <div>
                <h3 className="text-sm font-bold text-white">Pro-Rata Profit Cycles</h3>
                <p className="mt-1.5 text-xs leading-relaxed text-[#9CA3AF]">
                  Basis-point stakes compute exact investor dividends automatically whenever an
                  admin releases startup profits.
                </p>
              </div>
              <div className="mt-6 rounded-xl border border-white/10 bg-[#17181C] p-4">
                <div className="grid grid-cols-7 gap-2 text-center font-mono-num text-[11px] text-[#9CA3AF]">
                  {['M', 'T', 'W', 'T', 'F', 'S', 'S'].map((d, i) => (
                    <span key={i} className="text-[10px] font-bold text-[#6B7280]">
                      {d}
                    </span>
                  ))}
                  {Array.from({ length: 14 }, (_, idx) => {
                    const day = idx + 1;
                    const highlight = day === 3 || day === 10 || day === 14;
                    return (
                      <span
                        key={day}
                        className={`flex h-7 items-center justify-center rounded-lg ${
                          highlight
                            ? 'bg-[#00C896]/20 font-bold text-[#00E5A0]'
                            : 'text-[#D1D5DB]'
                        }`}
                      >
                        {day}
                      </span>
                    );
                  })}
                </div>
              </div>
            </div>
          </div>

          {/* Lower Dark Security Split ("Your capital means your proof.") */}
          <div className="mt-24 grid items-center gap-12 lg:grid-cols-12">
            <div className="lg:col-span-6">
              <h2
                className="max-w-[380px] text-[34px] leading-[1.08] font-semibold tracking-[-0.035em] text-white lg:text-[46px]"
                style={{ textWrap: 'balance' }}
              >
                <MaskedLine>Your capital means your proof.</MaskedLine>
              </h2>
              <Reveal delay={0.14} y={16}>
                <p className="mt-4 max-w-[360px] text-xs leading-relaxed text-[#9CA3AF]">
                  Funderaa pairs controlled escrow verification with immutable Ethereum Sepolia
                  smart-contract records so nothing happens off the books.
                </p>
              </Reveal>

              <motion.div
                initial="hidden"
                whileInView="show"
                viewport={{ once: true, amount: 'some' }}
                variants={{
                  hidden: {},
                  show: { transition: { staggerChildren: 0.12, delayChildren: 0.18 } },
                }}
                className="mt-10 space-y-6"
              >
                {[
                  {
                    icon: Lock,
                    title: 'Dual-Ledger Smart Contracts',
                    desc: 'InvestmentLedger and ProfitVault log every cleared stake and distribution proof permanently on Sepolia.',
                  },
                  {
                    icon: KeyRound,
                    title: 'Dual-Sided KYC & Escrow Review',
                    desc: 'Identity documents and manual bank or EasyPaisa references are audited before minting ownership.',
                  },
                  {
                    icon: ShieldCheck,
                    title: 'Verified Withdrawal Releases',
                    desc: 'Investors supply verified payout credentials and receive a green Released status once cleared.',
                  },
                ].map((item) => {
                  const Icon = item.icon;
                  return (
                    <motion.div
                      key={item.title}
                      variants={{
                        hidden: { opacity: 0, x: -20 },
                        show: {
                          opacity: 1,
                          x: 0,
                          transition: { duration: 0.62, ease: LUXURY_EASE },
                        },
                      }}
                      whileHover={{ x: 4 }}
                      className="group flex items-start gap-3.5"
                    >
                      <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg border border-white/10 bg-[#23252A] text-white transition group-hover:border-[#3B82F6]/50 group-hover:bg-[#3B82F6]/15 group-hover:text-[#60A5FA]">
                        <Icon className="h-4 w-4" />
                      </div>
                      <div>
                        <div className="text-xs font-bold text-white">{item.title}</div>
                        <p className="mt-1 max-w-[340px] text-[11.5px] leading-relaxed text-[#9CA3AF]">
                          {item.desc}
                        </p>
                      </div>
                    </motion.div>
                  );
                })}
              </motion.div>
            </div>

            <div className="flex justify-center lg:col-span-6 lg:justify-end">
              <div className="relative flex w-full max-w-[380px] flex-col gap-4">
                <Reveal delay={0.1} x={24} y={10} className="ml-auto w-[280px]">
                  <motion.div
                    animate={{ y: [0, -6, 0] }}
                    transition={{ duration: 5.2, repeat: Infinity, ease: 'easeInOut' }}
                    className="rounded-[24px] border border-white/10 bg-[#202226] p-5 shadow-2xl"
                  >
                    <div className="text-[11px] font-semibold text-[#9CA3AF]">
                      Admin Profit Verification
                    </div>
                    <div className="font-mono-num mt-2 text-2xl font-bold text-white">
                      <CountUpMetric to={18500} prefix="$" duration={1.6} />
                    </div>
                    <div className="mt-1 text-[11px] text-[#9CA3AF]">
                      Lumen Labs AI · 14 Investors Notified
                    </div>
                  </motion.div>
                </Reveal>
                <Reveal delay={0.22} x={-20} y={14} className="w-[300px]">
                  <TiltCard maxTilt={5}>
                    <div className="rounded-[24px] border border-white/15 bg-[#111317] p-5 shadow-2xl">
                      <div className="text-sm font-bold text-white">Sign in to Funderaa</div>
                      <p className="mt-1 text-[11px] text-[#9CA3AF]">
                        Switch seamlessly between Investor, Founder, and Admin workspaces.
                      </p>
                      <button
                        type="button"
                        onClick={() => navigate('/login')}
                        className="mt-4 w-full rounded-xl bg-[#3B82F6] py-2.5 text-xs font-bold text-white transition hover:bg-[#2563EB]"
                      >
                        Continue to Portal
                      </button>
                    </div>
                  </TiltCard>
                </Reveal>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* 8. Final Conversion Banner + Giant Wordmark Footer */}
      <section className="mx-auto max-w-[1200px] px-6 pt-16 pb-10 lg:px-10">
        <Reveal y={28} scale={0.985}>
          <div className="grid items-center gap-10 rounded-[28px] bg-[#F4F5F7] p-8 md:grid-cols-12 lg:p-14">
            <div className="md:col-span-7">
              <h2
                className="text-[36px] leading-[1.02] font-semibold tracking-[-0.04em] text-[#232528] lg:text-[54px]"
                style={{ textWrap: 'balance' }}
              >
                <MaskedLine>Make your capital move.</MaskedLine>
              </h2>
              <p className="mt-4 max-w-[360px] text-xs leading-relaxed text-[#6B7280]">
                Explore vetted startups, track Ethereum Sepolia receipts, and manage profit
                distributions in one clean workspace.
              </p>

              <form onSubmit={handleWaitlistStart} className="mt-6 flex max-w-[400px] flex-col gap-2.5 sm:flex-row">
                <input
                  type="email"
                  value={emailInput}
                  onChange={(e) => {
                    setEmailInput(e.target.value);
                    setEmailError(null);
                  }}
                  placeholder="Enter your email"
                  className="flex-1 rounded-full border border-[#E2E5EA] bg-white px-4 py-2.5 text-xs text-[#1C1E21] placeholder-[#9CA3AF] focus:border-[#1C1E21] focus:outline-none"
                />
                <motion.button
                  type="submit"
                  whileHover={{ scale: 1.03 }}
                  whileTap={{ scale: 0.97 }}
                  className="shrink-0 rounded-full bg-gradient-to-b from-[#34373D] to-[#1B1D20] px-5 py-2.5 text-xs font-semibold whitespace-nowrap text-white shadow-md transition hover:brightness-110"
                >
                  Get Started
                </motion.button>
              </form>
              {emailError && <p className="mt-2 text-xs text-[#EF4444]">{emailError}</p>}
            </div>

            <div className="flex justify-center md:col-span-5 md:justify-end">
              <ParallaxStage offsetY={[24, -18]} scaleRange={[0.96, 1.02]}>
                <TiltCard maxTilt={6} className="w-full max-w-[260px]">
                  <div className="w-full rounded-[26px] border-[5px] border-[#1F2124] bg-white p-4 shadow-[0_20px_40px_rgba(15,23,42,0.14)]">
                    <div className="rounded-xl bg-[#111317] p-4 text-white">
                      <div className="text-[10px] text-white/65">Verified Returns</div>
                      <div className="font-mono-num mt-1 text-2xl font-bold">
                        <CountUpMetric to={4170} prefix="$" decimals={2} duration={1.5} />
                      </div>
                    </div>
                    <div className="mt-3 space-y-2 text-[11px]">
                      <div className="flex justify-between font-semibold text-[#1C1E21]">
                        <span>Gridline Automation</span>
                        <span className="text-[#15803D]">Released</span>
                      </div>
                      <div className="flex justify-between text-[#6B7280]">
                        <span>PayRail Mesh</span>
                        <span className="font-mono-num">$920 Ready</span>
                      </div>
                    </div>
                  </div>
                </TiltCard>
              </ParallaxStage>
            </div>
          </div>
        </Reveal>
      </section>

      {/* Footer */}
      <footer className="mx-auto max-w-[1200px] px-6 pt-10 pb-8 lg:px-10">
        <Reveal y={20}>
          <div className="grid gap-10 border-t border-[#EFEFEF] pt-10 md:grid-cols-12">
            <div className="md:col-span-4">
              <div className="flex items-center gap-2 text-sm font-bold text-[#1C1E21]">
                <svg width="16" height="16" viewBox="0 0 18 18" fill="none" aria-hidden="true">
                  <circle cx="5" cy="5" r="2.6" fill="#1C1E21" />
                  <circle cx="13" cy="5" r="2.6" fill="#3B82F6" />
                  <circle cx="5" cy="13" r="2.6" fill="#1C1E21" />
                  <circle cx="13" cy="13" r="2.6" fill="#1C1E21" />
                </svg>
                <span>Funderaa</span>
              </div>
              <p className="mt-3 max-w-[240px] text-[11.5px] leading-relaxed text-[#6B7280]">
                Dual-ledger startup fundraising and profit distribution backed by Ethereum Sepolia.
              </p>
            </div>

            <div className="grid grid-cols-2 gap-6 text-xs sm:grid-cols-4 md:col-span-8">
              <div>
                <div className="font-bold text-[#1C1E21]">Investors</div>
                <ul className="mt-3 space-y-2 text-[#6B7280]">
                  <li>
                    <button type="button" onClick={() => navigate('/login')} className="hover:text-[#1C1E21]">
                      Marketplace
                    </button>
                  </li>
                  <li>
                    <button type="button" onClick={() => navigate('/login')} className="hover:text-[#1C1E21]">
                      Portfolio Analytics
                    </button>
                  </li>
                  <li>
                    <button type="button" onClick={() => navigate('/login')} className="hover:text-[#1C1E21]">
                      Profit Claims
                    </button>
                  </li>
                </ul>
              </div>
              <div>
                <div className="font-bold text-[#1C1E21]">Founders</div>
                <ul className="mt-3 space-y-2 text-[#6B7280]">
                  <li>
                    <button type="button" onClick={() => navigate('/register')} className="hover:text-[#1C1E21]">
                      Submit Startup
                    </button>
                  </li>
                  <li>
                    <button type="button" onClick={() => navigate('/login')} className="hover:text-[#1C1E21]">
                      Funding Rounds
                    </button>
                  </li>
                  <li>
                    <button type="button" onClick={() => navigate('/login')} className="hover:text-[#1C1E21]">
                      ProfitVault
                    </button>
                  </li>
                </ul>
              </div>
              <div>
                <div className="font-bold text-[#1C1E21]">Verification</div>
                <ul className="mt-3 space-y-2 text-[#6B7280]">
                  <li>
                    <button type="button" onClick={() => scrollTo('security')} className="hover:text-[#1C1E21]">
                      Sepolia Audit
                    </button>
                  </li>
                  <li>
                    <button type="button" onClick={() => scrollTo('capabilities')} className="hover:text-[#1C1E21]">
                      Escrow Clearing
                    </button>
                  </li>
                  <li>
                    <button type="button" onClick={() => navigate('/login')} className="hover:text-[#1C1E21]">
                      KYC Review
                    </button>
                  </li>
                </ul>
              </div>
              <div>
                <div className="font-bold text-[#1C1E21]">Portal</div>
                <ul className="mt-3 space-y-2 text-[#6B7280]">
                  <li>
                    <button type="button" onClick={() => navigate('/login')} className="hover:text-[#1C1E21]">
                      Sign In
                    </button>
                  </li>
                  <li>
                    <button type="button" onClick={() => navigate('/register')} className="hover:text-[#1C1E21]">
                      Create Account
                    </button>
                  </li>
                </ul>
              </div>
            </div>
          </div>
        </Reveal>

        {/* Signature Oversized Editorial Wordmark */}
        <div className="mt-10 overflow-hidden select-none">
          <motion.div
            initial={{ y: '48%', opacity: 0.25, scale: 0.96 }}
            whileInView={{ y: '0%', opacity: 1, scale: 1 }}
            viewport={{ once: true, amount: 'some' }}
            transition={{ duration: 0.95, ease: LUXURY_EASE }}
            className="text-center text-[clamp(4rem,16.5vw,13.5rem)] leading-[0.88] font-bold tracking-[-0.055em] text-[#2B2D30]"
          >
            Funderaa
          </motion.div>
        </div>

        <div className="mt-6 border-t border-[#F1F3F5] pt-4 text-[11px] text-[#9CA3AF]">
          © 2026 Funderaa. All rights reserved.
        </div>
      </footer>
    </div>
    </MotionConfig>
  );
};
