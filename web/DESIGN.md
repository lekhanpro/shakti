---
name: Shakti / Liquid Glass, in depth
description: A calm jamun night with one living light, refractive glass, expressive variable type, and demonstrations that show real product behaviour.
colors:
  bg: "#0b0917"
  bg-2: "#141128"
  bg-3: "#1e1a38"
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
  family: "Google Sans Flex (variable: wdth 75-125, wght 300-900, ROND 0-100), self-hosted latin subset"
  display: "h1 clamp(3.1rem, 7.4vw, 7rem) / 0.9 / -0.055em, wght 720, wdth 88, ROND 0"
  display-accent: "same size, wght 560, wdth 104, ROND 100 (rounded), lilac light gradient"
  h2: "clamp(2.3rem, 5.4vw, 4.6rem) / 1.0 / -0.042em, wght 640, wdth 92"
  h3: "1.2rem / 1.25 / -0.018em, wght 600, ROND 30 -> ROND 100 + wdth 104 on hover"
  body: "1.0625rem / 1.6, wght 400, ROND 40"
  eyebrow: "0.8125rem, wght 600, +0.1em, uppercase, lilac"
rounded:
  control: "999px (pill)"
  tile: "28px"
  panel: "2rem to 2.25rem"
motion:
  ease: "cubic-bezier(0.22, 1, 0.36, 1)"
  ease-in-out: "cubic-bezier(0.65, 0, 0.35, 1)"
  spring: "cubic-bezier(0.34, 1.56, 0.64, 1)"
  durations: "160ms fast, 320ms base, 700ms slow; reveals 700-1000ms"
---

# Design System: Shakti / Liquid Glass, in depth

Colours mirror `app/lib/core/theme/tokens.dart` (the Android app) through the
`@theme` tokens in `app/globals.css`. The landing page's own variables are at
the top of `app/landing.css`; the styles of the interactive demos kept from 2.x
are in `app/demos.css`.

## North star

The page is read at night, often by someone uneasy. It should feel like the
app: calm, warm, legible and honest, and it should feel *made*: deep, tactile
and alive. Depth comes from light and layers, not noise.

## References and what was taken from them

Brand DESIGN.md files from VoltAgent's `awesome-design-md` (MIT; Linear,
Apple, Vercel, Raycast, Stripe) were read as references. What Shakti adopted:

- **Type scale (Linear, Vercel).** Display tracking tightens as size grows:
  about -2% at 48px, -4% to -5.5% at hero sizes, with line-height 0.9 to 1.0.
  Body stays at 16 to 18px with a line-height of 1.5 to 1.6.
- **Surface steps (Linear, Raycast).** Depth on dark comes from stepping the
  surface (`bg` → `bg-2` → `bg-3`) and 1px hairlines at 8% and 14% white, not
  from heavy shadows. Shadows are reserved for floating glass.
- **Glass used with intent (Apple).** Blur and saturate on the navigation,
  cards and the handset. Emergency surfaces (helplines, the SOS) stay solid
  enough to read.
- **One atmosphere (Vercel, Stripe).** There is one living light source, the
  hero shader. Everything else is quiet, and accent colour is rare: the brand
  mark, the focus ring and the primary button.
- **Rhythm (all).** A 4px base; sections sit `clamp(5rem, 10vw, 9rem)` apart;
  cards use 24 to 32px padding.

The motion-led hero (an ambient generative background, staggered headline
reveals, scroll-linked transitions) follows the direction of motion-first
landing galleries such as motionsites.ai, implemented from scratch.

## Ground and light

- **Ground.** One violet-black field (`#0b0917`) with three fixed, static radial
  lights (jamun, peacock and lilac) and a 5% grain.
- **Hero light.** `components/landing/hero/heroShader.ts` is one three.js
  full-screen pass. A domain-warped noise field forms slow liquid folds, the
  Guardian pulse radiates from behind the handset, and ThreeUI's *Liquid Form*
  (MIT) raymarches a liquid-glass body behind the phone. It loads in its own
  chunk on idle, only after a WebGL2 probe, never under reduced motion, and
  pauses off-screen or when the page's pause control is pressed. A quality
  governor draws the field alone first, adds the raymarched form only if
  frames are fast, and stops animating (keeping a still frame) on software
  WebGL. The CSS field (gradients and rings) is always painted underneath, so
  the hero is complete without WebGL.

## Liquid glass

- `.glass`: translucent gradient fill, `backdrop-filter: blur(18px)
  saturate(160%)`, an inner top highlight, a faint inner lilac glow, a deep
  soft shadow, and a specular rim drawn by a masked gradient border
  (`::before`) that catches light top-left and bottom-right. Without
  backdrop-filter support it falls back to a solid `#1e1a38`.
- **Refraction.** `components/landing/LiquidGlass.tsx` defines an SVG
  displacement filter (`#liquid-glass`): a tiny inline map bends the backdrop
  near the edges like a thick lens and leaves the centre flat. Only Chromium
  renders `backdrop-filter: url(#…)`, so it is armed by `html[data-refract]`
  there and applied to the navigation (`.lg-refract`). Other browsers keep the
  blur-and-rim glass.
- **Spotlight.** Bento tiles carry a pointer-following radial light
  (`Spotlight.tsx`), on fine pointers only.

## Typography

Google Sans Flex (SIL OFL 1.1) is self-hosted through `next/font/local` as one
latin-subset variable woff2 (174 KB) with the `wdth`, `wght` and `ROND` axes.
There is no runtime request, and the CSP keeps `font-src 'self'`.

- **Display** is huge, tight and slightly condensed (`wdth` 88 to 92). The
  accent line of the h1 and the soft second line of every h2 switch to the
  rounded cut (`ROND` 100, `wdth` 100 to 104), so each heading has two voices:
  firm, then warm.
- **Body** uses `ROND` 40, rounded but still crisp at small sizes.
- **Expressive interaction.** Bento titles shift to rounded and wider on
  hover through `font-variation-settings` transitions.
- Hindi lines (`हिम्मत भी, साथ भी।`) are set with `lang="hi"` and a Devanagari
  fallback stack, because Google Sans Flex has no Devanagari.

## Colour meaning

- **Jamun violet / lilac** is the brand (the `--plum*` variable names are kept
  from the October palette): the logo, eyebrows, icons, the focus ring and the
  primary button (a lilac pearl with deep violet text and a one-time sheen on
  hover). **Peacock** teal is decoration only (the logo's circle hand and
  spark, one ambient light) and never carries state. The logo is the v3
  "Sakhi S"; see `brand/v3/README.md`.
- **Emerald** means reached or safe.
- **Amber** means waiting, and labels features that are **In development**.
- **Rose** is emergency meaning only: the SOS button, an active SOS and the four
  helpline cards. It never decorates.

## Layout and sections

A 1240px field, fluid gutter. In order:

1. Hero: copy and a 3D handset stage. The phone tips and lifts with scroll, and
   three glass chips travel at their own depths (parallax).
2. Trigger marquee.
3. `#features`: bento, plus "Being built for 3.0".
4. `#story`: sticky handset plus the five-step list.
5. `#trigger`: press demo.
6. `#response`: response lab.
7. `#ride`: Ride Safe, with parallax layers.
8. `#network`: guardians, the globe and the tracker demo link.
9. `#map`: safety map.
10. `#listener`: the danger listener illustration.
11. `#ai`: AI guard.
12. `#safe-home`: quiet and discreet, with a "leave this page" link.
13. `#privacy`: privacy cards and the offline table.
14. `#helplines`.
15. `#opensource`.
16. `#faq`.
17. `#download`: the animated v3 lockup.
18. Footer.

Everything collapses to one column below 1024px and is checked from 320px.

## Motion

- **Tokens.** One ease for UI, `cubic-bezier(.22,1,.36,1)`, and one spring for
  lifts, `cubic-bezier(.34,1.56,.64,1)`. Durations are 160, 320 and 700ms, and
  700 to 1000ms for reveals.
- **Hero.** The headline and copy rise in once, staggered, using transform,
  opacity and blur only, so there is no layout shift.
- **Scroll.**
  - Lenis smooth scrolling.
  - Headings blur in word by word (`BlurText`).
  - Blocks reveal (`Reveal`).
  - Parallax layers (`Parallax`, the hero stage).
  - The story rail draws as you scroll, and the sticky handset follows the
    step nearest the middle of the viewport.
- **Micro-interactions.**
  - Magnetic primary buttons.
  - Pointer lean on the hero stage.
  - Spotlight on bento tiles, plus a spring lift and the type-axis shift on
    hover.
  - The marquee pauses on hover.
- **Reduced motion.**
  - Lenis, all CSS animation and transitions, parallax and transforms are off.
  - The shader never loads.
  - The marquee becomes a still, wrapped list.
- **Pause.** The floating control (`MotionToggle`) pauses every continuous
  animation, the shader and the globe.
- **Content never depends on motion.** Reveals and blur-ins are armed by
  script, and only for content still below the fold.

## Honesty rules for copy

Every claim is in `components/landing/content.ts` and checked against the app,
the README and the CHANGELOG.

- SMS handoff is never called delivery.
- Internet, backend and permission requirements are stated where they apply.
- Route scores are context, not safety.
- Features not in a release ("Check on me", saved places, the offline safety
  pack, the danger listener) carry an **In development** tag until they ship.
- The danger listener is described as opt-in and on-device, and as able only
  to start the cancellable countdown.
- No user counts, testimonials, press logos or timing numbers.
- Helplines come only from `lib/helplines.ts` (112, 181, 1091, 1098).

## Verification

`node scripts/browser-smoke.mjs` (Playwright) checks:

- the h1 and every section id;
- the hero SOS simulation and the response lab's offline state;
- the reduced-motion story list;
- horizontal overflow;
- the no-WebGL fallback.
