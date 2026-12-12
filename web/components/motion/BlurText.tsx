'use client';

import { Fragment, useEffect, useRef, type ElementType, type ReactNode } from 'react';

/**
 * Word-by-word blur-in for display headings, in the spirit of Forge UI's and
 * Magic UI's text reveals, written for Shakti. The text is server-rendered and
 * visible; the hidden state is armed by script only when the heading is still
 * below the fold and motion is allowed, so crawlers, no-JS and reduced-motion
 * visitors always get the plain heading.
 *
 * `lines` are rendered as separate lines; a line can be marked `soft` to use
 * the quieter second colour.
 */
export function BlurText({
  as: Tag = 'h2',
  id,
  lines,
  className = '',
}: {
  as?: ElementType;
  id?: string;
  lines: readonly (string | { text: string; soft?: boolean })[];
  className?: string;
}) {
  const ref = useRef<HTMLElement>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const r = el.getBoundingClientRect();
    if (r.top < window.innerHeight * 0.9 && r.bottom > 0) return;
    el.dataset.armed = 'true';
    const io = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) return;
        el.dataset.in = 'true';
        io.disconnect();
      },
      { threshold: 0.2, rootMargin: '0px 0px -8% 0px' },
    );
    io.observe(el);
    return () => io.disconnect();
  }, []);

  let wordIndex = 0;
  const content: ReactNode[] = lines.map((line, lineIndex) => {
    const text = typeof line === 'string' ? line : line.text;
    const soft = typeof line !== 'string' && line.soft;
    const words = text.split(' ');
    return (
      <span key={lineIndex} className={`bt-line${soft ? ' s-soft' : ''}`}>
        {words.map((word, i) => {
          const delay = wordIndex++ * 55;
          return (
            <Fragment key={i}>
              <span className="bt-word" style={{ transitionDelay: `${delay}ms` }}>{word}</span>
              {i < words.length - 1 ? ' ' : null}
            </Fragment>
          );
        })}
      </span>
    );
  });

  return (
    <Tag ref={ref} id={id} className={`bt ${className}`}>
      {content}
    </Tag>
  );
}
