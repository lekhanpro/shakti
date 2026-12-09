'use client';

import { useEffect, useState } from 'react';
import { Pause, Play } from 'lucide-react';

/**
 * Pauses every continuous animation on the page (ambient light, rings, the
 * globe's drift). The globe listens for the `shakti:motion` event.
 */
export function MotionToggle() {
  const [paused, setPaused] = useState(false);

  useEffect(() => {
    const root = document.querySelector<HTMLElement>('.shakti-site');
    if (!root) return;
    root.dataset.motion = paused ? 'paused' : 'running';
    document.dispatchEvent(new CustomEvent('shakti:motion', { detail: { paused } }));
  }, [paused]);

  // One stable name; aria-pressed carries the state.
  return (
    <button
      className="s-motion-toggle glass"
      type="button"
      aria-pressed={paused}
      aria-label="Pause page motion"
      onClick={() => setPaused((value) => !value)}
    >
      {paused ? <Play size={15} aria-hidden="true" /> : <Pause size={15} aria-hidden="true" />}
    </button>
  );
}
