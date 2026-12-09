'use client';

import { useRef } from 'react';
import { motion, useReducedMotion, useScroll, useSpring } from 'motion/react';
import { SOS_STEPS } from './content';

/**
 * Five stages of an SOS as an ordinary ordered list. Scroll only draws the
 * rail beside it; every step is always present, readable and in order, so
 * reduced motion simply shows a full rail.
 */
export function SosTimeline() {
  const ref = useRef<HTMLOListElement>(null);
  const reduce = useReducedMotion();
  const { scrollYProgress } = useScroll({ target: ref, offset: ['start 75%', 'end 55%'] });
  const fill = useSpring(scrollYProgress, { stiffness: 140, damping: 28, mass: 0.4 });

  return (
    <div className="tl">
      <div className="tl-rail" aria-hidden="true">
        <motion.span style={reduce ? { scaleY: 1 } : { scaleY: fill }} />
      </div>
      <ol ref={ref} className="tl-list">
        {SOS_STEPS.map((step, index) => (
          <li key={step.title} className="sos-step glass">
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
  );
}
