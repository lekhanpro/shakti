'use client';

import dynamic from 'next/dynamic';
import { useEffect, useState } from 'react';

const SceneCanvas = dynamic(() => import('./SceneCanvas'), { ssr: false });

/** Mounts the 3D scene only with motion allowed and WebGL present; otherwise the static figures carry the page. */
export function SceneMount() {
  const [ok, setOk] = useState(false);
  useEffect(() => {
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
    const check = () => {
      let gl = false;
      try {
        const c = document.createElement('canvas');
        gl = !!(c.getContext('webgl2') || c.getContext('webgl'));
      } catch {
        gl = false;
      }
      setOk(gl && !reduce.matches);
    };
    check();
    reduce.addEventListener('change', check);
    return () => reduce.removeEventListener('change', check);
  }, []);
  return ok ? <SceneCanvas /> : null;
}
