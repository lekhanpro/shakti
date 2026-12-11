'use client';

import { useEffect, useRef } from 'react';
import { motion, useReducedMotion, useScroll, useSpring, useTransform } from 'motion/react';
import { HardDrive, Link2, MessageSquareText } from 'lucide-react';
import { HeroPhone } from '@/components/landing/HeroPhone';

const CHIPS = [
  { icon: HardDrive, label: 'Saved on the phone first', className: 'hx-chip-a', depth: 1.6 },
  { icon: MessageSquareText, label: 'SMS without mobile data', className: 'hx-chip-b', depth: 1.1 },
  { icon: Link2, label: 'Tracker in any browser', className: 'hx-chip-c', depth: 0.7 },
] as const;

/**
 * The handset in depth. Scrolling lifts and tips the phone while the glass
 * chips around it travel at their own depths (parallax); a fine pointer leans
 * the whole stage. Reduced motion gets the same composition, still.
 */
export function HeroStage() {
  const ref = useRef<HTMLDivElement>(null);
  const reduce = useReducedMotion();
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start start', 'end start'] });
  const progress = useSpring(scrollYProgress, { stiffness: 120, damping: 26, mass: 0.5 });

  const phoneY = useTransform(progress, [0, 1], [0, -90]);
  const phoneTilt = useTransform(progress, [0, 1], [0, 16]);
  const phoneScale = useTransform(progress, [0, 1], [1, 0.92]);
  const chipA = useTransform(progress, [0, 1], [0, -90 * CHIPS[0].depth]);
  const chipB = useTransform(progress, [0, 1], [0, -90 * CHIPS[1].depth]);
  const chipC = useTransform(progress, [0, 1], [0, -90 * CHIPS[2].depth]);
  const chipY = [chipA, chipB, chipC];

  useEffect(() => {
    const el = ref.current;
    if (!el || reduce) return;
    if (!window.matchMedia('(pointer: fine)').matches) return;
    let raf = 0;
    const move = (event: PointerEvent) => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(() => {
        const x = event.clientX / window.innerWidth - 0.5;
        const y = event.clientY / window.innerHeight - 0.5;
        el.style.setProperty('--lean-x', `${(-y * 7).toFixed(2)}deg`);
        el.style.setProperty('--lean-y', `${(x * 9).toFixed(2)}deg`);
      });
    };
    window.addEventListener('pointermove', move, { passive: true });
    return () => { cancelAnimationFrame(raf); window.removeEventListener('pointermove', move); };
  }, [reduce]);

  return (
    <div ref={ref} className="hx-stage">
      <div className="hx-lean">
        <motion.div
          className="hx-phone"
          style={reduce ? undefined : { y: phoneY, rotateX: phoneTilt, scale: phoneScale }}
        >
          <HeroPhone />
        </motion.div>
        {CHIPS.map((chip, index) => {
          const Icon = chip.icon;
          return (
            <motion.span
              key={chip.label}
              className={`hx-chip glass ${chip.className}`}
              style={reduce ? undefined : { y: chipY[index] }}
              aria-hidden="true"
            >
              <Icon size={15} /> {chip.label}
            </motion.span>
          );
        })}
      </div>
    </div>
  );
}
