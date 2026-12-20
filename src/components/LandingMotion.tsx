import React, { useEffect, useRef } from 'react';
import {
  animate,
  motion,
  useInView,
  useMotionValue,
  useScroll,
  useSpring,
  useTransform,
} from 'framer-motion';

export const LUXURY_EASE: [number, number, number, number] = [0.22, 1, 0.36, 1];

interface RevealProps {
  children: React.ReactNode;
  className?: string;
  delay?: number;
  duration?: number;
  y?: number;
  x?: number;
  scale?: number;
}

export const Reveal: React.FC<RevealProps> = ({
  children,
  className,
  delay = 0,
  duration = 0.72,
  y = 26,
  x = 0,
  scale = 1,
}) => (
  <motion.div
    className={className}
    initial={{ opacity: 0, y, x, scale }}
    whileInView={{ opacity: 1, y: 0, x: 0, scale: 1 }}
    viewport={{ once: true, amount: 'some' }}
    transition={{ duration, delay, ease: LUXURY_EASE }}
  >
    {children}
  </motion.div>
);

interface MaskedLineProps {
  children: React.ReactNode;
  className?: string;
  delay?: number;
}

export const MaskedLine: React.FC<MaskedLineProps> = ({
  children,
  className = '',
  delay = 0,
}) => (
  <span className={`block overflow-hidden pb-[0.06em] ${className}`}>
    <motion.span
      className="block"
      initial={{ y: '108%', opacity: 0 }}
      whileInView={{ y: '0%', opacity: 1 }}
      viewport={{ once: true, amount: 'some' }}
      transition={{ duration: 0.78, delay, ease: LUXURY_EASE }}
    >
      {children}
    </motion.span>
  </span>
);

interface ParallaxStageProps {
  children: React.ReactNode;
  className?: string;
  offsetY?: [number, number];
  scaleRange?: [number, number];
}

export const ParallaxStage: React.FC<ParallaxStageProps> = ({
  children,
  className,
  offsetY = [34, -26],
  scaleRange = [0.965, 1.025],
}) => {
  const ref = useRef<HTMLDivElement | null>(null);
  const { scrollYProgress } = useScroll({
    target: ref,
    offset: ['start end', 'end start'],
  });
  const smoothProgress = useSpring(scrollYProgress, {
    stiffness: 150,
    damping: 28,
    mass: 0.22,
  });
  const y = useTransform(smoothProgress, [0, 1], offsetY);
  const scale = useTransform(smoothProgress, [0, 0.55, 1], [scaleRange[0], 1, scaleRange[1]]);

  return (
    <div ref={ref} className={className}>
      <motion.div style={{ y, scale }} className="transform-gpu will-change-transform">
        {children}
      </motion.div>
    </div>
  );
};

interface ParallaxPhotoProps {
  src: string;
  alt: string;
  className?: string;
}

export const ParallaxPhoto: React.FC<ParallaxPhotoProps> = ({
  src,
  alt,
  className = '',
}) => {
  const ref = useRef<HTMLDivElement | null>(null);
  const { scrollYProgress } = useScroll({
    target: ref,
    offset: ['start end', 'end start'],
  });
  const y = useTransform(scrollYProgress, [0, 1], ['-5%', '5%']);
  const scale = useTransform(scrollYProgress, [0, 0.5, 1], [1.1, 1.05, 1.12]);

  return (
    <div ref={ref} className="absolute inset-0 overflow-hidden">
      <motion.img
        src={src}
        alt={alt}
        loading="lazy"
        decoding="async"
        referrerPolicy="no-referrer"
        style={{ y, scale }}
        className={`h-full w-full transform-gpu object-cover will-change-transform ${className}`}
      />
    </div>
  );
};

interface TiltCardProps {
  children: React.ReactNode;
  className?: string;
  maxTilt?: number;
}

export const TiltCard: React.FC<TiltCardProps> = ({
  children,
  className = '',
  maxTilt = 4,
}) => {
  const ref = useRef<HTMLDivElement | null>(null);
  const rawRotateX = useMotionValue(0);
  const rawRotateY = useMotionValue(0);
  const rotateX = useSpring(rawRotateX, { stiffness: 180, damping: 22 });
  const rotateY = useSpring(rawRotateY, { stiffness: 180, damping: 22 });

  const handleMouseMove = (e: React.MouseEvent<HTMLDivElement>) => {
    const el = ref.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const px = (e.clientX - rect.left) / rect.width - 0.5;
    const py = (e.clientY - rect.top) / rect.height - 0.5;
    rawRotateX.set(-py * maxTilt * 2);
    rawRotateY.set(px * maxTilt * 2);
  };

  const handleMouseLeave = () => {
    rawRotateX.set(0);
    rawRotateY.set(0);
  };

  return (
    <motion.div
      ref={ref}
      onMouseMove={handleMouseMove}
      onMouseLeave={handleMouseLeave}
      style={{
        rotateX,
        rotateY,
        transformPerspective: 1000,
        transformStyle: 'preserve-3d',
      }}
      className={`transform-gpu will-change-transform ${className}`}
    >
      {children}
    </motion.div>
  );
};

interface CountUpMetricProps {
  to: number;
  prefix?: string;
  suffix?: string;
  decimals?: number;
  duration?: number;
  className?: string;
}

export const CountUpMetric: React.FC<CountUpMetricProps> = ({
  to,
  prefix = '',
  suffix = '',
  decimals = 0,
  duration = 1.4,
  className = '',
}) => {
  const ref = useRef<HTMLSpanElement | null>(null);
  const isInView = useInView(ref, { once: true, amount: 'some' });

  useEffect(() => {
    if (!isInView || !ref.current) return;
    const node = ref.current;
    const controls = animate(0, to, {
      duration,
      ease: LUXURY_EASE,
      onUpdate(value) {
        const formatted = value.toLocaleString('en-US', {
          minimumFractionDigits: decimals,
          maximumFractionDigits: decimals,
        });
        node.textContent = `${prefix}${formatted}${suffix}`;
      },
    });
    return () => controls.stop();
  }, [isInView, to, prefix, suffix, decimals, duration]);

  const initialText = `${prefix}${(0).toLocaleString('en-US', {
    minimumFractionDigits: decimals,
    maximumFractionDigits: decimals,
  })}${suffix}`;

  return (
    <span ref={ref} className={className}>
      {initialText}
    </span>
  );
};
