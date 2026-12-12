'use client';

import { useEffect, useState } from 'react';
import { AudioLines, Ear, Play, RotateCcw, Square } from 'lucide-react';

type Phase = 'off' | 'listening' | 'heard' | 'countdown' | 'stopped';

const COUNT = 5;
const BARS = 28;

/**
 * A scripted illustration of the danger listener (in development for 3.0).
 * It never touches the microphone: the waveform is drawn from fixed numbers.
 * The point it makes is the limit: a match only opens the cancellable countdown.
 */
export function ListenerDemo() {
  const [phase, setPhase] = useState<Phase>('off');
  const [left, setLeft] = useState(COUNT);

  useEffect(() => {
    if (phase === 'listening') {
      const id = window.setTimeout(() => setPhase('heard'), 2200);
      return () => window.clearTimeout(id);
    }
    if (phase === 'heard') {
      const id = window.setTimeout(() => { setLeft(COUNT); setPhase('countdown'); }, 1100);
      return () => window.clearTimeout(id);
    }
    if (phase === 'countdown') {
      const id = window.setTimeout(() => {
        if (left <= 1) setPhase('stopped');
        else setLeft(left - 1);
      }, 1000);
      return () => window.clearTimeout(id);
    }
  }, [phase, left]);

  const status =
    phase === 'off' ? 'Listener off. Nothing is heard until you turn it on.'
      : phase === 'listening' ? 'Listening on the phone (illustration)…'
        : phase === 'heard' ? 'A distress phrase was heard (illustration).'
          : phase === 'countdown' ? `Countdown: ${left}. You can still stop it.`
            : 'In the app, the SOS would continue here. This page sends nothing.';

  return (
    <div className="ld glass" data-phase={phase}>
      <div className="ld-top">
        <span className="ld-badge"><Ear size={15} aria-hidden="true" /> Danger listener · illustration</span>
        <span className="ld-mic" data-on={phase === 'listening' || phase === 'heard' ? 'true' : 'false'}>
          <span aria-hidden="true" /> {phase === 'listening' || phase === 'heard' ? 'Mic in use' : 'Mic off'}
        </span>
      </div>
      <div className="ld-wave" aria-hidden="true">
        {Array.from({ length: BARS }, (_, i) => {
          const base = 0.18 + 0.5 * Math.abs(Math.sin(i * 1.7)) * Math.abs(Math.cos(i * 0.45));
          return <i key={i} style={{ ['--h' as string]: base.toFixed(3), animationDelay: `${(i % 7) * 90}ms` }} />;
        })}
      </div>
      <div className="ld-screen">
        {phase === 'countdown' ? <b className="ld-count">{left}</b> : <AudioLines size={30} aria-hidden="true" />}
        <p role="status" aria-live="polite">{status}</p>
      </div>
      <div className="ld-actions">
        {phase === 'off' || phase === 'stopped' ? (
          <button type="button" className="s-button s-button-glass" onClick={() => setPhase('listening')}>
            {phase === 'off' ? <Play size={15} aria-hidden="true" /> : <RotateCcw size={15} aria-hidden="true" />}
            {phase === 'off' ? 'Play the example' : 'Play it again'}
          </button>
        ) : (
          <button type="button" className="s-button s-button-light" onClick={() => setPhase('off')}>
            <Square size={14} aria-hidden="true" /> Stop the example
          </button>
        )}
      </div>
    </div>
  );
}
