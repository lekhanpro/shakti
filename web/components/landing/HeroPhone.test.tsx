import { act, cleanup, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { HeroPhone } from './HeroPhone';

afterEach(() => { cleanup(); vi.useRealTimers(); });

describe('Hero SOS simulation', () => {
  it('counts down, can be cancelled, and says nothing is sent', () => {
    vi.useFakeTimers();
    render(<HeroPhone />);
    expect(screen.getByText('Simulation. Nothing is sent from this page.')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'SOS, tap to try the demo' }));
    expect(screen.getByText('5')).toBeInTheDocument();
    act(() => { vi.advanceTimersByTime(1000); });
    expect(screen.getByText('4')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Cancel' }));
    expect(screen.getByRole('button', { name: 'SOS, tap to try the demo' })).toBeInTheDocument();
  });

  it('never presents the SMS handoff as delivery, and resolves with I am safe', () => {
    vi.useFakeTimers();
    render(<HeroPhone />);
    fireEvent.click(screen.getByRole('button', { name: 'SOS, tap to try the demo' }));
    for (let i = 0; i < 5; i++) act(() => { vi.advanceTimersByTime(1000); });
    act(() => { vi.advanceTimersByTime(3000); });
    expect(screen.getByText('Handoff, not proof of delivery')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: /I.m safe/ }));
    expect(screen.getByText('Marked safe')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Run the demo again' }));
    expect(screen.getByRole('button', { name: 'SOS, tap to try the demo' })).toBeInTheDocument();
  });
});
