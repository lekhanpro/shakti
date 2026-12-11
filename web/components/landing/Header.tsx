'use client';

import { useEffect, useRef, useState } from 'react';
import { ArrowDownToLine, Menu, X } from 'lucide-react';

const NAV_LINKS = [
  { href: '#features', label: 'Features' },
  { href: '#story', label: 'How it works' },
  { href: '#network', label: 'Guardians' },
  { href: '#privacy', label: 'Privacy' },
  { href: '#opensource', label: 'Open source' },
  { href: '#faq', label: 'FAQ' },
] as const;

export function LogoMark({ className = '' }: { className?: string }) {
  return (
    // Shakti v2 "Guardian Ring": mirrors brand/tools/build_logo.mjs.
    <svg className={`s-logo ${className}`} width="28" height="28" viewBox="0 0 256 256" fill="none" aria-hidden="true">
      <path d="M153.88 31.41 A100 100 0 0 1 224.59 153.88 M198.71 198.71 A100 100 0 0 1 57.29 198.71 M31.41 153.88 A100 100 0 0 1 102.12 31.41" stroke="currentColor" strokeWidth="16" strokeLinecap="round" />
      <path d="M116 28 A12 12 0 1 0 140 28 A12 12 0 1 0 116 28 Z M202.6 178 A12 12 0 1 0 226.6 178 A12 12 0 1 0 202.6 178 Z M29.4 178 A12 12 0 1 0 53.4 178 A12 12 0 1 0 29.4 178 Z" fill="currentColor" />
      <path d="M134 48 C128 70 150 84 162 104 C176 128 172 166 150 182 C138 191 118 192 104 184 C84 172 80 146 90 124 C96 112 104 104 108 96 C110 108 116 116 122 120 C118 96 120 68 134 48 Z M130 122 C134 136 146 144 146 158 C146 168 138 174 128 174 C118 174 110 168 110 158 C110 146 122 140 130 122 Z" fill="currentColor" fillRule="evenodd" />
    </svg>
  );
}

export function GitHubMark({ size = 16 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 16 16" fill="currentColor" aria-hidden="true">
      <path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z" />
    </svg>
  );
}

/** A floating glass bar that firms up once the page has scrolled. */
export function Header({ downloadHref, githubHref }: { downloadHref: string; githubHref: string }) {
  const [open, setOpen] = useState(false);
  const [scrolled, setScrolled] = useState(false);
  const toggleRef = useRef<HTMLButtonElement>(null);
  const navRef = useRef<HTMLElement>(null);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 24);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    if (!open) return;
    function close(event: KeyboardEvent) {
      if (event.key === 'Escape') { setOpen(false); toggleRef.current?.focus(); }
    }
    function outside(event: PointerEvent) {
      if (!navRef.current?.contains(event.target as Node)) setOpen(false);
    }
    const media = window.matchMedia('(min-width: 960px)');
    function onDesktop() { if (media.matches) setOpen(false); }
    document.addEventListener('keydown', close);
    document.addEventListener('pointerdown', outside);
    media.addEventListener('change', onDesktop);
    return () => {
      document.removeEventListener('keydown', close);
      document.removeEventListener('pointerdown', outside);
      media.removeEventListener('change', onDesktop);
    };
  }, [open]);

  return (
    <header className="s-header" data-scrolled={scrolled ? 'true' : 'false'}>
      <nav ref={navRef} className="s-nav glass lg-refract" aria-label="Primary">
        <a href="#main" className="s-brand" aria-label="Shakti, back to top">
          <LogoMark />
          <span>shakti</span>
        </a>
        <div className="s-nav-links">
          {NAV_LINKS.map((link) => <a key={link.href} href={link.href}>{link.label}</a>)}
        </div>
        <div className="s-nav-actions">
          <a href={githubHref} className="s-nav-icon" aria-label="Shakti on GitHub" rel="noopener noreferrer" target="_blank">
            <GitHubMark size={18} />
          </a>
          <a href={downloadHref} className="s-nav-cta">
            <ArrowDownToLine size={15} aria-hidden="true" />
            Download
          </a>
          <button
            ref={toggleRef}
            type="button"
            className="s-menu-toggle"
            aria-expanded={open}
            aria-controls="s-mobile-nav"
            aria-label={open ? 'Close navigation' : 'Open navigation'}
            onClick={() => setOpen((value) => !value)}
          >
            {open ? <X size={20} aria-hidden="true" /> : <Menu size={20} aria-hidden="true" />}
          </button>
        </div>
        <div id="s-mobile-nav" className="s-mobile-nav" hidden={!open}>
          {NAV_LINKS.map((link) => (
            <a key={link.href} href={link.href} onClick={() => setOpen(false)}>{link.label}</a>
          ))}
        </div>
      </nav>
    </header>
  );
}
