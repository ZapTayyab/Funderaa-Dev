import React, { useEffect, useRef } from 'react';

const LIQUID_WAVE_BACK_SVG = encodeURIComponent(
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 400" preserveAspectRatio="none">
    <defs>
      <linearGradient id="lb" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#93C5FD" stop-opacity="0.62"/>
        <stop offset="38%" stop-color="#3B82F6" stop-opacity="0.58"/>
        <stop offset="100%" stop-color="#1E3A8A" stop-opacity="0.72"/>
      </linearGradient>
    </defs>
    <path d="M0,180 C100,136 200,136 300,180 C400,224 500,224 600,180 L600,400 L0,400 Z" fill="url(#lb)"/>
  </svg>`
);

const LIQUID_WAVE_FRONT_SVG = encodeURIComponent(
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 400" preserveAspectRatio="none">
    <defs>
      <linearGradient id="lf" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0%" stop-color="#60A5FA" stop-opacity="0.72"/>
        <stop offset="30%" stop-color="#2563EB" stop-opacity="0.78"/>
        <stop offset="75%" stop-color="#1E293B" stop-opacity="0.88"/>
        <stop offset="100%" stop-color="#111827" stop-opacity="0.94"/>
      </linearGradient>
    </defs>
    <path d="M0,184 C100,226 200,226 300,184 C400,142 500,142 600,184 L600,400 L0,400 Z" fill="url(#lf)"/>
    <path d="M0,184 C100,226 200,226 300,184 C400,142 500,142 600,184" fill="none" stroke="rgba(255,255,255,0.68)" stroke-width="3.5"/>
  </svg>`
);

export const AuthBackdrop: React.FC = () => {
  const wordmarkRef = useRef<HTMLDivElement | null>(null);
  const liquidMaskRef = useRef<HTMLDivElement | null>(null);
  const waveBackRef = useRef<HTMLSpanElement | null>(null);
  const waveFrontRef = useRef<HTMLSpanElement | null>(null);

  useEffect(() => {
    const wordmarkEl = wordmarkRef.current;
    const maskEl = liquidMaskRef.current;
    if (!wordmarkEl || !maskEl) return;

    let targetX = 0;
    let targetY = 0;
    let currentX = 0;
    let currentY = 0;
    let targetLevel = 46;
    let currentLevel = 46;
    let active = false;
    let initialized = false;
    let rafId: number | null = null;

    const applyMask = () => {
      const mask = `radial-gradient(250px circle at ${currentX.toFixed(1)}px ${currentY.toFixed(1)}px, rgba(0,0,0,1) 0%, rgba(0,0,0,0.88) 40%, rgba(0,0,0,0.28) 72%, rgba(0,0,0,0) 100%)`;
      maskEl.style.maskImage = mask;
      maskEl.style.webkitMaskImage = mask;
      if (waveBackRef.current) {
        waveBackRef.current.style.backgroundPositionY = `${(currentLevel + 4).toFixed(2)}%`;
      }
      if (waveFrontRef.current) {
        waveFrontRef.current.style.backgroundPositionY = `${currentLevel.toFixed(2)}%`;
      }
    };

    const tick = () => {
      const dx = targetX - currentX;
      const dy = targetY - currentY;
      const dl = targetLevel - currentLevel;

      currentX += dx * 0.14;
      currentY += dy * 0.14;
      currentLevel += dl * 0.1;

      applyMask();

      if (Math.abs(dx) > 0.25 || Math.abs(dy) > 0.25 || Math.abs(dl) > 0.08) {
        rafId = window.requestAnimationFrame(tick);
      } else {
        rafId = null;
      }
    };

    const scheduleTick = () => {
      if (rafId === null) {
        rafId = window.requestAnimationFrame(tick);
      }
    };

    const setActive = (next: boolean) => {
      if (active === next) return;
      active = next;
      maskEl.style.opacity = next ? '1' : '0';
    };

    const handlePointerMove = (e: PointerEvent) => {
      if (e.pointerType === 'touch') return;
      const rect = wordmarkEl.getBoundingClientRect();
      const target = e.target as HTMLElement | null;
      const overCard = Boolean(target?.closest('[data-auth-card]'));
      const overWordmark =
        !overCard &&
        e.clientX >= rect.left &&
        e.clientX <= rect.right &&
        e.clientY >= rect.top &&
        e.clientY <= rect.bottom;

      if (!overWordmark) {
        setActive(false);
        return;
      }

      const relX = e.clientX - rect.left;
      const relY = e.clientY - rect.top;
      const normY = Math.min(1, Math.max(0, relY / Math.max(rect.height, 1)));

      targetX = relX;
      targetY = relY;
      targetLevel = 32 + (1 - normY) * 34;

      if (!initialized || !active) {
        currentX = targetX;
        currentY = targetY;
        currentLevel = targetLevel;
        initialized = true;
        applyMask();
      }

      setActive(true);
      scheduleTick();
    };

    const handlePointerLeave = () => {
      setActive(false);
    };

    window.addEventListener('pointermove', handlePointerMove, { passive: true });
    document.documentElement.addEventListener('pointerleave', handlePointerLeave);
    window.addEventListener('blur', handlePointerLeave);

    return () => {
      window.removeEventListener('pointermove', handlePointerMove);
      document.documentElement.removeEventListener('pointerleave', handlePointerLeave);
      window.removeEventListener('blur', handlePointerLeave);
      if (rafId !== null) {
        window.cancelAnimationFrame(rafId);
      }
    };
  }, []);

  const wordmarkTypography =
    "block font-['Inter','Plus_Jakarta_Sans',sans-serif] text-[clamp(4.4rem,17.5vw,16rem)] leading-[0.88] font-semibold tracking-[-0.04em] whitespace-nowrap uppercase";

  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 overflow-hidden bg-[#FAFAFB]"
    >
      {/* Clean Soft Neutral Pearl Field */}
      <div className="absolute inset-0 bg-[radial-gradient(75%_65%_at_50%_45%,#FFFFFF_0%,#F8F9FB_78%,#F1F3F6_100%)]" />

      {/* Minimalist Swiss-Geometric Vector Artwork (framing the outer canvas, calm center) */}
      <svg
        viewBox="0 0 1440 900"
        preserveAspectRatio="xMidYMid slice"
        className="absolute inset-0 h-full w-full"
        fill="none"
      >
        <defs>
          <linearGradient id="geo-facet-light" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stopColor="#FFFFFF" />
            <stop offset="100%" stopColor="#EEF0F4" />
          </linearGradient>
          <linearGradient id="geo-facet-mid" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor="#E6E9EE" />
            <stop offset="100%" stopColor="#F5F6F8" />
          </linearGradient>
          <linearGradient id="geo-cobalt" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stopColor="#3B82F6" stopOpacity="0.16" />
            <stop offset="100%" stopColor="#3B82F6" stopOpacity="0.04" />
          </linearGradient>
        </defs>

        {/* Top-Left Geometric Composition */}
        <g>
          {/* Large quarter-arc monolith */}
          <path d="M0 0 H310 A310 310 0 0 1 0 310 Z" fill="url(#geo-facet-mid)" opacity="0.7" />
          {/* Nested crisp white quarter-circle cut */}
          <path d="M0 0 H185 A185 185 0 0 1 0 185 Z" fill="#FFFFFF" opacity="0.92" />
          {/* Soft cobalt geometric accent quadrant */}
          <path d="M185 0 H245 A245 245 0 0 1 0 245 V185 A185 185 0 0 0 185 0 Z" fill="url(#geo-cobalt)" />
          {/* Precision diagonal fold line */}
          <line x1="0" y1="310" x2="310" y2="0" stroke="#1A1A1A" strokeOpacity="0.06" strokeWidth="1" />
          {/* Charcoal anchor square */}
          <rect x="78" y="250" width="44" height="44" rx="12" fill="#1A1A1A" opacity="0.07" />
          {/* Subtle floating cobalt circle */}
          <circle cx="348" cy="128" r="18" fill="#3B82F6" opacity="0.11" />
        </g>

        {/* Bottom-Left Geometric Composition */}
        <g>
          {/* Stepped isometric architectural blocks */}
          <polygon points="0,630 190,740 190,900 0,900" fill="url(#geo-facet-light)" stroke="#1A1A1A" strokeOpacity="0.04" strokeWidth="1" />
          <polygon points="190,740 340,655 470,900 190,900" fill="#EFF1F5" opacity="0.72" />
          {/* Intersecting capsule bar echoing hero pill slot */}
          <rect
            x="48"
            y="608"
            width="164"
            height="58"
            rx="29"
            transform="rotate(-24 48 608)"
            fill="#1A1A1A"
            opacity="0.055"
          />
          <rect
            x="104"
            y="690"
            width="92"
            height="34"
            rx="17"
            transform="rotate(-24 104 690)"
            fill="#3B82F6"
            opacity="0.1"
          />
          {/* Crisp semi-circle resting on baseline */}
          <path d="M290 900 A96 96 0 0 1 482 900 Z" fill="#FFFFFF" stroke="#1A1A1A" strokeOpacity="0.055" strokeWidth="1" />
          <circle cx="238" cy="560" r="6" fill="#1A1A1A" opacity="0.12" />
        </g>

        {/* Top-Right Geometric Composition */}
        <g>
          {/* Tilted monolithic slab */}
          <polygon points="1130,0 1440,0 1440,340 1240,210" fill="url(#geo-facet-mid)" opacity="0.65" />
          {/* Clean overlapping circle */}
          <circle cx="1295" cy="148" r="106" fill="#FFFFFF" stroke="#1A1A1A" strokeOpacity="0.055" strokeWidth="1" />
          <circle cx="1295" cy="148" r="46" fill="url(#geo-cobalt)" />
          {/* Tilted charcoal capsule echoing hero pill */}
          <rect
            x="1046"
            y="148"
            width="136"
            height="48"
            rx="24"
            transform="rotate(28 1046 148)"
            fill="#1A1A1A"
            opacity="0.055"
          />
          <line x1="1130" y1="0" x2="1440" y2="340" stroke="#1A1A1A" strokeOpacity="0.05" strokeWidth="1" />
          <circle cx="1104" cy="282" r="12" fill="#FFFFFF" stroke="#1A1A1A" strokeOpacity="0.09" strokeWidth="1" />
        </g>

        {/* Bottom-Right Geometric Composition */}
        <g>
          {/* Large balanced arc */}
          <path d="M1440 530 A370 370 0 0 0 1070 900 H1440 Z" fill="url(#geo-facet-mid)" opacity="0.65" />
          <path d="M1440 660 A240 240 0 0 0 1200 900 H1440 Z" fill="#FFFFFF" opacity="0.9" />
          {/* Diagonal facet overlay */}
          <polygon points="1220,900 1440,680 1440,900" fill="url(#geo-cobalt)" />
          {/* Minimalist geometric diamond */}
          <rect
            x="1190"
            y="538"
            width="42"
            height="42"
            rx="10"
            transform="rotate(45 1190 538)"
            fill="#FFFFFF"
            stroke="#1A1A1A"
            strokeOpacity="0.08"
            strokeWidth="1"
          />
          {/* Fine framing curve */}
          <path d="M1010 900 A430 430 0 0 1 1440 470" stroke="#1A1A1A" strokeOpacity="0.045" strokeWidth="1" strokeDasharray="6 8" />
        </g>
      </svg>

      {/* Giant Ultra-Light Background Typography with Hover-Only Liquid Fill Inside Letters */}
      <div className="absolute inset-0 flex items-center justify-center overflow-hidden select-none">
        <div ref={wordmarkRef} className="relative text-center">
          {/* Calm Resting Wordmark */}
          <span className={`${wordmarkTypography} text-[#E7EAEE]/80`}>FUNDERAA</span>

          {/* Hover-Only Cursor-Masked Liquid Layer (clipped strictly to letters only) */}
          <div
            ref={liquidMaskRef}
            className="pointer-events-none absolute inset-0 opacity-0 transition-opacity duration-500 ease-out"
          >
            {/* Back Translucent Swell Wave */}
            <span
              ref={waveBackRef}
              className={`${wordmarkTypography} animate-liquid-wave-back absolute inset-0 bg-clip-text text-transparent`}
              style={{
                backgroundImage: `url("data:image/svg+xml,${LIQUID_WAVE_BACK_SVG}")`,
                backgroundRepeat: 'repeat-x',
                backgroundSize: '420px 200%',
                backgroundPositionY: '50%',
                WebkitBackgroundClip: 'text',
              }}
            >
              FUNDERAA
            </span>

            {/* Front Counter-Flowing Liquid Wave with Specular Crest */}
            <span
              ref={waveFrontRef}
              className={`${wordmarkTypography} animate-liquid-wave-front absolute inset-0 bg-clip-text text-transparent`}
              style={{
                backgroundImage: `url("data:image/svg+xml,${LIQUID_WAVE_FRONT_SVG}")`,
                backgroundRepeat: 'repeat-x',
                backgroundSize: '340px 200%',
                backgroundPositionY: '46%',
                WebkitBackgroundClip: 'text',
              }}
            >
              FUNDERAA
            </span>
          </div>
        </div>
      </div>

      {/* Tactile Gently Floating Geometric Currency & Chain Squircles */}
      <div className="absolute top-[18%] left-[10%] hidden -rotate-[8deg] lg:block">
        <div className="animate-auth-float flex h-14 w-14 items-center justify-center rounded-[18px] border border-black/[0.04] bg-white/95 text-[22px] font-medium text-[#374151] shadow-[0_16px_34px_-10px_rgba(15,23,42,0.1)]">
          $
        </div>
      </div>

      <div className="absolute bottom-[18%] left-[13%] hidden rotate-[7deg] lg:block">
        <div className="animate-auth-float [animation-delay:-2.6s] flex h-12 w-12 items-center justify-center rounded-[16px] border border-black/[0.04] bg-white/95 shadow-[0_14px_30px_-10px_rgba(15,23,42,0.09)]">
          <span className="flex h-7 w-7 items-center justify-center rounded-full bg-[#44A893] text-[13px] font-extrabold text-white">
            ₮
          </span>
        </div>
      </div>

      <div className="absolute top-[20%] right-[11%] hidden rotate-[8deg] lg:block">
        <div className="animate-auth-float [animation-delay:-1.4s] flex h-14 w-14 items-center justify-center rounded-[18px] border border-black/[0.04] bg-white/95 shadow-[0_16px_34px_-10px_rgba(15,23,42,0.1)]">
          <svg viewBox="0 0 24 24" className="h-6 w-6 fill-[#1F2937]" aria-hidden="true">
            <path d="M12 2L6 12.2L12 15.8L18 12.2L12 2ZM12 17.2L6 13.6L12 22L18 13.6L12 17.2Z" />
          </svg>
        </div>
      </div>

      <div className="absolute right-[13%] bottom-[17%] hidden -rotate-[6deg] lg:block">
        <div className="animate-auth-float [animation-delay:-4.2s] flex h-12 w-12 items-center justify-center rounded-[16px] border border-black/[0.04] bg-white/95 text-[20px] font-medium text-[#374151] shadow-[0_14px_30px_-10px_rgba(15,23,42,0.09)]">
          €
        </div>
      </div>
    </div>
  );
};
