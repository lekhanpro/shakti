'use client';

import { useEffect, useRef, type ReactNode } from 'react';

/**
 * Lets light follow the pointer across glass tiles: each `.spot` child gets
 * --mx/--my in its own coordinates. Fine pointers only, never for reduced motion.
 */
export function Spotlight({ children, className = '' }: { children: ReactNode; className?: string }) {
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const root = ref.current;
    if (!root) return;
    if (!window.matchMedia('(pointer: fine) and (prefers-reduced-motion: no-preference)').matches) return;
    let raf = 0;
    const move = (event: PointerEvent) => {
      cancelAnimationFrame(raf);
      raf = requestAnimationFrame(() => {
        root.querySelectorAll<HTMLElement>('.spot').forEach((tile) => {
          const rect = tile.getBoundingClientRect();
          tile.style.setProperty('--mx', `${event.clientX - rect.left}px`);
          tile.style.setProperty('--my', `${event.clientY - rect.top}px`);
        });
      });
    };
    root.addEventListener('pointermove', move, { passive: true });
    return () => {
      cancelAnimationFrame(raf);
      root.removeEventListener('pointermove', move);
    };
  }, []);

  return <div ref={ref} className={className}>{children}</div>;
}
