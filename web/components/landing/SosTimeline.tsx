'use client';

import { useEffect, useRef, useState } from 'react';
import { motion, useReducedMotion, useScroll, useSpring } from 'motion/react';
import { SOS_STEPS, STORY_SCREENS } from './content';

/**
 * "How an SOS works" as scroll-driven storytelling. The five stages are an
 * ordinary ordered list that is always present, readable and in order. Beside
 * it, a sticky handset shows the screen for the step nearest the middle of the
 * viewport, and scroll draws the rail. Reduced motion keeps the same layout
 * with no transitions; narrow screens drop the sticky handset entirely.
 */
export function SosTimeline() {
  const ref = useRef<HTMLOListElement>(null);
  const reduce = useReducedMotion();
  const [active, setActive] = useState(0);
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start 75%', 'end 55%'] });
  const fill = useSpring(scrollYProgress, { stiffness: 140, damping: 28, mass: 0.4 });

  useEffect(() => {
    const list = ref.current;
    if (!list) return;
    const items = Array.from(list.querySelectorAll<HTMLElement>('.sos-step'));
    const io = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) setActive(Number((entry.target as HTMLElement).dataset.index ?? 0));
        }
      },
      { rootMargin: '-45% 0px -45% 0px' },
    );
    items.forEach((item) => io.observe(item));
    return () => io.disconnect();
  }, []);

  const screen = STORY_SCREENS[active];

  return (
    <div className="story">
      <div className="story-device-col" aria-hidden="true">
        <div className="story-device" data-step={active}>
          <span className="story-island" />
          <div className="story-screen" key={reduce ? undefined : active}>
            <span className="story-kicker">{screen.kicker}</span>
            <span className="story-visual">
              {active === 1 ? <b className="story-count">{screen.title}</b> : <b>{screen.title}</b>}
            </span>
            <span className="story-detail">{screen.detail}</span>
          </div>
          <ol className="story-dots">
            {STORY_SCREENS.map((item, index) => <li key={item.kicker} data-on={index <= active ? 'true' : 'false'} />)}
          </ol>
        </div>
      </div>
      <div className="tl">
        <div className="tl-rail" aria-hidden="true">
          <motion.span style={reduce ? { scaleY: 1 } : { scaleY: fill }} />
        </div>
        <ol ref={ref} className="tl-list">
          {SOS_STEPS.map((step, index) => (
            <li key={step.title} className="sos-step glass" data-index={index} data-active={index === active ? 'true' : 'false'}>
              <span className="tl-index" aria-hidden="true">{String(index + 1).padStart(2, '0')}</span>
              <div>
                <h3>{step.title}</h3>
                <p>{step.body}</p>
                <p className="tl-note">{step.note}</p>
              </div>
            </li>
          ))}
        </ol>
      </div>
    </div>
  );
}
