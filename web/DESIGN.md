---
name: Shakti / Liquid Glass
description: A calm jamun-violet night, refractive glass surfaces, and demonstrations that show real product behaviour.
colors:
  bg: "#0b0917"
  bg-2: "#141128"
  ink: "#f5f2fd"
  ink-2: "#ccc5e3"
  ink-3: "#aaa2c8"
  plum: "#5e22c7"
  plum-2: "#7445db"
  lilac: "#cdb6ff"
  peacock: "#0e8fa3"
  peacock-soft: "#5fd4e6"
  safe: "#6ee7b7"
  warn: "#fcd34d"
  sos: "#fb7185"
  sos-strong: "#e11d48"
typography:
  display: "Bricolage Grotesque, 700, tracking -0.04em to -0.048em"
  body: "Instrument Sans, 400-600, line-height 1.6"
  label: "platform mono, only for sequence numbers"
rounded:
  card: "28px"
  sheet: "2rem to 2.5rem"
  pill: "999px"
---

# Design System: Shakti / Liquid Glass

Colours mirror `app/lib/core/theme/tokens.dart` (the Android app) through the
`@theme` tokens in `app/globals.css`. The landing page's own variables live at
the top of `app/landing.css`.

## North star

The page is read at night, often by someone uneasy. It should feel like the
app: calm, warm, legible, and honest. Depth comes from light, not noise.

- **Ground.** One violet-black field (`#0b0917`). Three slow radial "aurora"
  blobs (jamun, peacock, lilac) drift behind everything, plus a 6% static grain.
  They exist so the glass has something to refract.
- **Liquid glass.** `.glass` = translucent gradient fill, `backdrop-filter:
  blur(22px) saturate(150%)`, an inner top highlight, a deep soft shadow, and a
  specular rim drawn by a masked gradient border (`::before`) that catches light
  top-left and bottom-right. Without backdrop-filter support it falls back to a
  solid `#1e1a38`.
- **Spotlight.** Bento tiles carry a pointer-following radial light
  (`Spotlight.tsx`), fine pointers only.

## Colour meaning

- **Jamun violet / lilac** is the brand (the `--plum*` variable names are kept
  from the October palette): logo, eyebrows, icons, focus ring, primary
  button (a lilac pearl with deep violet text). **Peacock** teal is decoration
  only (logo circle hand and spark, one aurora blob) and never carries state. The logo is the v3
  "Sakhi S"; see `brand/v3/README.md`.
- **Emerald** means reached or safe: completed channels, "I'm safe", checks.
- **Amber** means waiting: countdowns, queued cloud updates.
- **Rose** is emergency meaning only: the SOS button, an active SOS, and the
  four helpline cards. It never decorates.

## Layout

1200px field, fluid gutter, rhythm `clamp(4.5rem, 8vw, 7.5rem)`. Sections:
hero (copy + interactive handset), principles, features bento, trigger demo,
"How an SOS works" timeline, response lab, guardians + globe, safety map, AI
guard, privacy + offline table, helplines, FAQ, download, footer. Everything
collapses to one column below 1024px and is checked from 320px.

## Motion

Lenis smooth scroll, magnetic primary buttons, scroll-drawn timeline rail
(motion `useScroll` + spring), reveal-on-scroll, gentle handset tilt.
`prefers-reduced-motion` disables Lenis, all animations and transforms; the
floating pause control (`MotionToggle`) pauses every continuous animation and
the globe. Content never depends on motion: reveals are only armed by script.

## Honesty rules for copy

Every claim is in `components/landing/content.ts` and checked against the app
and README. SMS handoff is never called delivery. Internet, backend and
permission requirements are stated where they apply. Route scores are context,
not safety. No user counts, testimonials, press logos or timing numbers.

## Verification

`node scripts/browser-smoke.mjs` (Playwright) checks the h1, every section id,
the hero SOS simulation, the response lab's offline state, the reduced-motion
timeline, horizontal overflow and the no-WebGL fallback.
