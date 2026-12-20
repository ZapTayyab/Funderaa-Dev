import React, { useEffect, useId, useRef, useState } from 'react';

interface FundLiIconProps {
  size?: number;
  interactive?: boolean;
  /** Radius in CSS pixels (~75–95px ≈ 1.5–2cm on standard displays) */
  detectionRadius?: number;
  /** 'light' adapts eye & tail contrast for light/transparent backdrops; 'dark' uses white-cyan eyes for dark headers */
  variant?: 'light' | 'dark';
  className?: string;
}

export const FundLiIcon: React.FC<FundLiIconProps> = ({
  size = 54,
  interactive = false,
  detectionRadius = 90,
  variant = 'light',
  className = '',
}) => {
  const uid = useId().replace(/:/g, '');
  const svgRef = useRef<SVGSVGElement | null>(null);
  const [eyeOffset, setEyeOffset] = useState({ x: 0, y: 0, active: false });

  useEffect(() => {
    if (!interactive) return;

    const handleMouseMove = (e: MouseEvent) => {
      const el = svgRef.current;
      if (!el) return;
      const rect = el.getBoundingClientRect();
      const centerX = rect.left + rect.width / 2;
      const centerY = rect.top + rect.height / 2;

      const dx = e.clientX - centerX;
      const dy = e.clientY - centerY;
      const dist = Math.hypot(dx, dy);

      if (dist <= detectionRadius) {
        const strength = dist > 0 ? Math.min(1, dist / (detectionRadius * 0.65)) : 0;
        const nx = dist > 0 ? dx / dist : 0;
        const ny = dist > 0 ? dy / dist : 0;
        setEyeOffset({
          x: nx * 5.2 * strength,
          y: ny * 4.0 * strength,
          active: true,
        });
      } else {
        setEyeOffset((prev) =>
          prev.active || prev.x !== 0 || prev.y !== 0 ? { x: 0, y: 0, active: false } : prev,
        );
      }
    };

    const handleMouseLeave = () => {
      setEyeOffset({ x: 0, y: 0, active: false });
    };

    window.addEventListener('mousemove', handleMouseMove, { passive: true });
    document.addEventListener('mouseleave', handleMouseLeave);
    return () => {
      window.removeEventListener('mousemove', handleMouseMove);
      document.removeEventListener('mouseleave', handleMouseLeave);
    };
  }, [interactive, detectionRadius]);

  const strokeGradId = `fundli-stroke-${uid}`;
  const bodyGradId = `fundli-body-${uid}`;
  const eyeGradId = `fundli-eye-${uid}`;
  const glowFilterId = `fundli-glow-${uid}`;

  return (
    <svg
      ref={svgRef}
      width={size}
      height={size}
      viewBox="0 0 120 120"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
      aria-hidden="true"
    >
      <defs>
        <linearGradient
          id={strokeGradId}
          x1="16"
          y1="16"
          x2="96"
          y2="104"
          gradientUnits="userSpaceOnUse"
        >
          <stop offset="0%" stopColor="#3B82F6" />
          <stop offset="30%" stopColor="#0EA5E9" />
          <stop offset="60%" stopColor="#A855F7" />
          <stop offset="82%" stopColor="#EC4899" />
          <stop offset="100%" stopColor={variant === 'dark' ? '#FDE6D2' : '#FB923C'} />
        </linearGradient>

        <linearGradient
          id={bodyGradId}
          x1="16"
          y1="16"
          x2="96"
          y2="104"
          gradientUnits="userSpaceOnUse"
        >
          <stop offset="0%" stopColor="#3B82F6" />
          <stop offset="100%" stopColor="#EC4899" />
        </linearGradient>

        <linearGradient id={eyeGradId} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#FFFFFF" />
          <stop offset="70%" stopColor="#F8FAFC" />
          <stop offset="100%" stopColor="#E0F2FE" />
        </linearGradient>

        <filter id={glowFilterId} x="-25%" y="-25%" width="150%" height="150%">
          <feGaussianBlur stdDeviation="2.6" result="blur" />
          <feMerge>
            <feMergeNode in="blur" />
            <feMergeNode in="SourceGraphic" />
          </feMerge>
        </filter>
      </defs>

      {/* Filled glowing speech-bubble emblem */}
      <path
        d="M 18 54
           C 18 28, 34 18, 59 19
           C 84 20, 102 33, 102 52
           C 102 66, 93 74, 83 78
           C 81 91, 76 102, 68 102
           C 61 102, 58 91, 56 80
           C 33 81, 18 72, 18 54 Z"
        fill={`url(#${bodyGradId})`}
        stroke={`url(#${strokeGradId})`}
        strokeWidth="7"
        strokeLinecap="round"
        strokeLinejoin="round"
        filter={`url(#${glowFilterId})`}
      />

      {/* Cursor-tracking outer group + independent blinking inner group */}
      <g
        style={{
          transform: `translate(${eyeOffset.x.toFixed(2)}px, ${eyeOffset.y.toFixed(2)}px)`,
          transition: eyeOffset.active
            ? 'transform 95ms cubic-bezier(0.22, 1, 0.36, 1)'
            : 'transform 320ms cubic-bezier(0.22, 1, 0.36, 1)',
        }}
      >
        <g className="animate-fundli-blink">
          <rect
            x="36.5"
            y="38.5"
            width="10.5"
            height="21.5"
            rx="5.25"
            fill={`url(#${eyeGradId})`}
          />
          <rect
            x="52.5"
            y="38.5"
            width="10.5"
            height="21.5"
            rx="5.25"
            fill={`url(#${eyeGradId})`}
          />
        </g>
      </g>
    </svg>
  );
};
