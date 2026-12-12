'use client';

import { useEffect, useRef, useState } from 'react';
import type { HeroShaderHandle } from './heroShader';

/** True when a WebGL2 context can be created. Never throws. */
function canUseWebGL(): boolean {
  try {
    const probe = document.createElement('canvas');
    const gl = probe.getContext('webgl2');
    if (!gl) return false;
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return true;
  } catch {
    return false;
  }
}

/**
 * The hero's backdrop. The CSS field (gradient light and rings) is always
 * rendered, so the first paint, reduced motion and no-WebGL visitors all see a
 * finished hero. When the browser is idle, WebGL works and motion is allowed,
 * the three.js shader loads in its own chunk and fades in over it.
 */
export function HeroBackdrop() {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const [live, setLive] = useState(false);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
    if (reduce.matches || !canUseWebGL()) return;

    let handle: HeroShaderHandle | null = null;
    let cancelled = false;
    let paused = document.querySelector<HTMLElement>('.shakti-site')?.dataset.motion === 'paused';

    const onMotion = (event: Event) => {
      paused = Boolean((event as CustomEvent<{ paused: boolean }>).detail?.paused);
      handle?.setPaused(paused);
    };
    const onScroll = () => handle?.setScroll(window.scrollY / Math.max(window.innerHeight, 1));
    const onReduce = () => { if (reduce.matches) handle?.setPaused(true); };

    const start = () => {
      import('./heroShader')
        .then(({ mountHeroShader }) => {
          if (cancelled) return;
          handle = mountHeroShader(canvas);
          handle.setPaused(paused);
          setLive(true);
        })
        .catch(() => { /* The CSS field stays. */ });
    };
    const hasIdle = typeof window.requestIdleCallback === 'function';
    const idle = hasIdle ? window.requestIdleCallback(start, { timeout: 1800 }) : globalThis.setTimeout(start, 600);

    document.addEventListener('shakti:motion', onMotion);
    window.addEventListener('scroll', onScroll, { passive: true });
    reduce.addEventListener('change', onReduce);
    return () => {
      cancelled = true;
      if (hasIdle) window.cancelIdleCallback(idle as number);
      else globalThis.clearTimeout(idle);
      document.removeEventListener('shakti:motion', onMotion);
      window.removeEventListener('scroll', onScroll);
      reduce.removeEventListener('change', onReduce);
      handle?.destroy();
    };
  }, []);

  return (
    <div className="hx-backdrop" aria-hidden="true" data-live={live ? 'true' : 'false'}>
      <div className="hx-field" />
      <div className="hx-rings"><i /><i /><i /><i /></div>
      <canvas ref={canvasRef} className="hx-canvas" />
    </div>
  );
}
