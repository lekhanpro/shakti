'use client';

import { useEffect, useState } from 'react';
import { Car, Check, CircleCheckBig, Footprints, HardDrive, Link2, MessageSquareText, RotateCcw } from 'lucide-react';

type Stage = 'idle' | 'countdown' | 'reaching' | 'safe';

const COUNTDOWN = 5;
const RING = 2 * Math.PI * 54;

const CHANNELS = [
  { icon: HardDrive, label: 'Incident saved on the phone', detail: 'Before any network request' },
  { icon: MessageSquareText, label: 'SMS handed to your carrier', detail: 'Handoff, not proof of delivery' },
  { icon: Link2, label: 'Tracker link for your circle', detail: 'Updates when the phone is online' },
] as const;

/**
 * The hero's handset: a scripted, local walk through the app's SOS screen.
 * It sends nothing and records nothing, and it says so beside the phone.
 */
export function HeroPhone() {
  const [stage, setStage] = useState<Stage>('idle');
  const [left, setLeft] = useState(COUNTDOWN);
  const [shown, setShown] = useState(0);

  useEffect(() => {
    if (stage !== 'countdown') return;
    const id = window.setTimeout(() => {
      if (left <= 1) {
        setStage('reaching');
        setShown(0);
      } else {
        setLeft(left - 1);
      }
    }, 1000);
    return () => window.clearTimeout(id);
  }, [stage, left]);

  useEffect(() => {
    if (stage !== 'reaching' || shown >= CHANNELS.length) return;
    const id = window.setTimeout(() => setShown((n) => n + 1), shown === 0 ? 250 : 650);
    return () => window.clearTimeout(id);
  }, [stage, shown]);

  const start = () => { setLeft(COUNTDOWN); setStage('countdown'); };
  const reset = () => { setStage('idle'); setLeft(COUNTDOWN); setShown(0); };

  const announce =
    stage === 'countdown' ? `Demo countdown: ${left} seconds. Cancel to stop.`
      : stage === 'reaching' ? 'Demo SOS running. Nothing was really sent.'
        : stage === 'safe' ? 'Demo marked safe.'
          : '';

  return (
    <div className="hp">
      <div className="hp-device" data-stage={stage}>
        <span className="hp-sheen" aria-hidden="true" />
        <span className="hp-island" aria-hidden="true" />
        <div className="hp-screen">
          <div className="hp-status" aria-hidden="true">
            <span>21:47</span>
            <span className="hp-status-dots"><i /><i /><i /></span>
          </div>

          {stage === 'idle' ? (
            <div className="hp-view hp-idle" key="idle">
              <p className="hp-kicker">Good evening</p>
              <p className="hp-title">You&rsquo;re covered.</p>
              <p className="hp-sub">3 guardians in your circle</p>
              <button type="button" className="hp-sos" onClick={start} aria-label="SOS, tap to try the demo">
                <span className="hp-sos-ring" aria-hidden="true" />
                <span className="hp-sos-ring hp-sos-ring-2" aria-hidden="true" />
                <span className="hp-sos-core">
                  <strong>SOS</strong>
                  <small>Tap to try</small>
                </span>
              </button>
              <ul className="hp-quick" aria-hidden="true">
                <li><Car size={16} /> Ride Safe</li>
                <li><Footprints size={16} /> Walk</li>
                <li><CircleCheckBig size={16} /> I&rsquo;m safe</li>
              </ul>
            </div>
          ) : null}

          {stage === 'countdown' ? (
            <div className="hp-view hp-count" key="count">
              <p className="hp-kicker hp-kicker-warn">Sending SOS in</p>
              <div className="hp-dial" aria-hidden="true">
                <svg viewBox="0 0 120 120">
                  <circle cx="60" cy="60" r="54" className="hp-dial-track" />
                  <circle
                    cx="60"
                    cy="60"
                    r="54"
                    className="hp-dial-fill"
                    strokeDasharray={RING}
                    strokeDashoffset={RING * (1 - left / COUNTDOWN)}
                  />
                </svg>
                <strong>{left}</strong>
              </div>
              <button type="button" className="hp-cancel" onClick={reset}>Cancel</button>
              <p className="hp-sub">Swipe or tap to stop. Nothing is sent yet.</p>
            </div>
          ) : null}

          {stage === 'reaching' ? (
            <div className="hp-view hp-reach" key="reach">
              <p className="hp-kicker hp-kicker-sos"><span className="hp-live" aria-hidden="true" /> SOS active</p>
              <p className="hp-title">Reaching your people</p>
              <ul className="hp-channels">
                {CHANNELS.map((channel, index) => {
                  const Icon = channel.icon;
                  return (
                    <li key={channel.label} data-on={index < shown ? 'true' : 'false'}>
                      <Icon size={16} aria-hidden="true" />
                      <span><b>{channel.label}</b><small>{channel.detail}</small></span>
                      <Check size={14} className="hp-tick" aria-hidden="true" />
                    </li>
                  );
                })}
              </ul>
              <button type="button" className="hp-safe" onClick={() => setStage('safe')}>
                <CircleCheckBig size={17} aria-hidden="true" /> I&rsquo;m safe
              </button>
            </div>
          ) : null}

          {stage === 'safe' ? (
            <div className="hp-view hp-done" key="safe">
              <span className="hp-done-mark" aria-hidden="true"><Check size={34} /></span>
              <p className="hp-title">Marked safe</p>
              <p className="hp-sub">In the app this needs your PIN, then Shakti tries to tell your circle.</p>
              <button type="button" className="hp-again" onClick={reset}>
                <RotateCcw size={15} aria-hidden="true" /> Run the demo again
              </button>
            </div>
          ) : null}
        </div>
      </div>
      <p className="hp-caption">Simulation. Nothing is sent from this page.</p>
      <p className="sr-only" role="status" aria-live="polite">{announce}</p>
    </div>
  );
}
