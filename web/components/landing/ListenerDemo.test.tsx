import { act, cleanup, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { ListenerDemo } from './ListenerDemo';
import { FAQS, IN_DEVELOPMENT, LISTENER_POINTS, TAGLINE } from './content';
import { HELPLINES } from '@/lib/helplines';

afterEach(() => { cleanup(); vi.useRealTimers(); });

describe('Danger listener illustration', () => {
  it('starts off, then only opens a countdown that can be stopped', () => {
    vi.useFakeTimers();
    render(<ListenerDemo />);
    expect(screen.getByText(/Listener off/)).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Play the example' }));
    act(() => { vi.advanceTimersByTime(2200); });
    act(() => { vi.advanceTimersByTime(1100); });
    expect(screen.getByText(/Countdown: 5\. You can still stop it\./)).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Stop the example' }));
    expect(screen.getByText(/Listener off/)).toBeInTheDocument();
  });

  it('never claims to send anything when the countdown ends', () => {
    vi.useFakeTimers();
    render(<ListenerDemo />);
    fireEvent.click(screen.getByRole('button', { name: 'Play the example' }));
    act(() => { vi.advanceTimersByTime(2200); });
    act(() => { vi.advanceTimersByTime(1100); });
    for (let i = 0; i < 5; i++) act(() => { vi.advanceTimersByTime(1000); });
    expect(screen.getByText('In the app, the SOS would continue here. This page sends nothing.')).toBeInTheDocument();
  });

  it('avoids button names the browser smoke test reserves', () => {
    render(<ListenerDemo />);
    expect(screen.queryByRole('button', { name: /Cancel|Alert/ })).not.toBeInTheDocument();
  });
});

describe('Landing copy honesty', () => {
  it('labels every unreleased feature as in development', () => {
    expect(IN_DEVELOPMENT.length).toBeGreaterThan(0);
    for (const feature of IN_DEVELOPMENT) expect(feature.status).toBe('in-development');
  });

  it('says the listener only starts the countdown and is opt-in', () => {
    const text = LISTENER_POINTS.map((p) => `${p.title} ${p.body}`).join(' ');
    expect(text).toMatch(/opt-in/);
    expect(text).toMatch(/only start the countdown/);
  });

  it('lists exactly the four national helplines', () => {
    expect(HELPLINES.map((h) => h.number)).toEqual(['112', '181', '1091', '1098']);
  });

  it('never calls an SMS delivered', () => {
    const answers = FAQS.map((f) => f.answer).join(' ');
    expect(answers).not.toMatch(/\bwas delivered\b|\bguaranteed delivery\b/i);
  });

  it('keeps a tagline constant for the brand swap', () => {
    expect(TAGLINE.length).toBeGreaterThan(0);
  });
});
