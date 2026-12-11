# Shakti v3 identity: "Sakhi S"

December 2026. Replaces the v2 "Guardian Ring" mark.

- **UI palette:** still "Jamun & Peacock", unchanged (`node brand/tools/contrast.mjs`:
  141/141 pairs pass).
- **Logo tints:** the artwork adds a few tints that are used only inside the mark and
  the icons, never as UI colours: `#24105A`, `#13A6BA`, `#8FE3EF` and `#CFF6FB`.
- **Rose:** `#E11D48` stays reserved for emergency UI and never appears in the identity.

![Contact sheet](contact-sheet.png)

## Concept exploration

![Four concepts](concepts.png)

| Concept | Idea | Verdict |
|---|---|---|
| **A. Sakhi S** (chosen) | Two hands draw one **S**. The upper hand is *you*, your own strength. The lower hand is *your circle*. Their tips cross on the spine where they hold each other. A spark beside the S is the signal you send. | Chosen |
| B. Lotus flame | Three petals; the centre petal is a flame with a hollow core | Graceful, but lotus and flame marks are common across Indian wellness and spiritual brands. It is generic at 24 px, and it has no letter, so it adds nothing to name recall. |
| C. Signal pulse | A dot with broadcast arcs | Literal. It reads as a Wi-Fi or "live" icon and collides with system glyphs. It says "network", not "person". |
| D. Guardian constellation | Nodes linked around a star | Good story, but it turns to noise below 32 px. Thin links don't survive the glass treatment. |

**Why A.**

- **Memorable.** It is a letterform people can name ("the S with the dot"). It carries the
  initial of *Shakti* and *sakhi* (a woman's friend or companion).
- **Strong silhouette.** It reads at 16 to 24 px as a solid S (see the contact sheet, bottom
  row). It is clearly different from shields, flames and pins.
- **Honest meaning.** The mark is about people holding on to each other. It does not show
  protection, and it promises nothing.
- **Built for glass.** Two overlapping translucent shapes make tinted-glass depth by
  themselves: where the hands cross, the overlap shows through.
- **Animatable.** Each hand draws on along its own centre line. They meet, the spark pops
  and sends one pulse, then a glass sheen crosses the mark.
- **Continuity.** It keeps v2's colours, the round caps and the peacock "node" (now the
  spark).

## Tagline

| # | Option | Notes |
|---|---|---|
| 1 | **Your strength. Your circle.** | **Chosen** |
| 2 | Your people, within reach. | Previous in-app line. Warm, but generic |
| 3 | Courage, connected. | Punchy, but abstract |
| 4 | Reach your people without internet. | Accurate, but sounds like a feature, not a brand |
| 5 | Held by the people you trust. | Gentle, but passive |
| 6 | One tap. Your whole circle. | Overstates: SOS also has a countdown |
| 7 | Strength you carry, people you trust. | Six words, slightly long |
| 8 | **हिम्मत भी, साथ भी।** (*Himmat bhi, saath bhi*: "Courage, and company too") | **Hindi companion line** |

**Chosen: "Your strength. Your circle."**

- It maps one-to-one onto the mark. The upper hand is *your strength* (*shakti*), and the
  lower hand is *your circle*.
- It puts the user first, not the app.
- It makes no promise of rescue, safety or delivery.
- It is four words, scans well in a launch video, and works in English-medium India.

Use **हिम्मत भी, साथ भी।** for Hindi-language material. Google Sans Flex has no Devanagari
glyphs, so set it in live text with a Devanagari face (for example Noto Sans Devanagari).
Never add it to the outlined graphics.

**Descriptor (one sentence):** *Shakti is a free, open-source Android app that sends your SOS
by text message to the people you trust, no internet needed.*

- **Honesty note.** "No internet needed" means no mobile data. Carrier SMS still needs
  cellular service, the SMS permission and an SMS-capable plan.
- **Never claim** guaranteed delivery, guaranteed safety, or emergency-service dispatch.

## Logo construction

- **Grid.** 256 units, centred on (128,128). The symbol's ink is 212 units tall
  (y 22 to 234) and about 122 units wide.
- **Each hand.** A circular bowl (radius 43 on the centre line) runs into a straight spine
  tangent through the centre. The tip continues past the centre and tapers.
- **Stroke.** The width tapers from 23 at the terminal to 37 on the spine and 5 at the tip,
  with round caps.
- **Symmetry.** The lower hand is the upper hand rotated 180 degrees.
- **Spark.** A circle of radius 11 at (178.1, 109.6).
- **Source.** All numbers are in `src/geometry.json`, which is generated.

**Wordmark.** Lowercase `shakti` in **Google Sans Flex** (SIL OFL 1.1, `fonts/OFL.txt`):

- Axes: wght 600, ROND 100, opsz 144, tracking -1%.
- **Outlined.** The text is converted to paths (`src/text-outlines.json`), so no font is
  needed to render the logo.
- **Rounded terminals.** These echo the hands' round caps.
- **Trademark.** "Google Sans Flex" is a Google trademark (`fonts/TRADEMARKS.md`). Shakti
  only uses the font; it does not use the name.

**Colour.**

| Symbol | Upper hand (self) | Lower hand (circle) | Spark |
|---|---|---|---|
| Colour | `#7445DB` to `#5E22C7` | `#0E8FA3` to `#13A6BA` at 90% opacity | `#0E8FA3` |
| On dark | `#EDE5FF` to `#CDB6FF` | `#5FD4E6` to `#8FE3EF` at 88% | `#5FD4E6` |

Mono versions merge everything into one opaque colour. The app icon uses white and
peacock-mist glass on a jamun field (`#7445DB` → `#5E22C7` → `#24105A`), with peacock and
lilac light.

## Usage rules

- **Clear space:** half the symbol's width on every side. For lockups, measure from the
  symbol.
- **Minimum size:**
  - Symbol: 16 px tall (on screen) or 6 mm (in print).
  - Horizontal lockup: 96 px wide.
  - Below 20 px, prefer the favicon tile (`favicon/icon.svg`).
- **Colour:** use the colour symbol on light grounds and the on-dark symbol on dark grounds.
  Use mono where only one ink is available.
- **Busy images:** never put the colour symbol on a photo or other busy image without a solid
  or glass plate.
- **Never:**
  - re-space, rotate, flip or stretch the hands;
  - separate the spark or move it to the other side;
  - outline the mark or add a shield, figure or pin;
  - recolour any part in emergency rose;
  - set the wordmark in another font or in capitals;
  - put the tagline inside the symbol's clear space.
- **Lockups:** the tagline may sit under the horizontal lockup, aligned to the wordmark's
  left edge, at no more than 45% of the wordmark's cap height.

## Files (stable names, for the website and video)

| File | Use |
|---|---|
| `symbol-colour.svg` · `png/symbol-colour-512.png` | Default symbol on light |
| `symbol-on-dark.svg` · `png/symbol-on-dark-512.png` | Symbol on dark |
| `symbol-mono-black.svg` / `symbol-mono-white.svg` (+ `png/…-512.png`) | One colour |
| `lockup-horizontal-light.svg` / `-dark.svg` (+ `png/…` at 3x) | Header and footer lockups |
| `lockup-horizontal-mono-black.svg` / `-mono-white.svg` | One-colour lockups |
| `lockup-stacked-light.svg` / `-dark.svg` (+ `png/…` at 3x) | Square and centred placements |
| `wordmark-ink.svg` | Wordmark alone |
| `logo-animated.svg` | Animated horizontal lockup, on-dark colours (see below) |
| `app-icon-glass.svg` · `app-icon-1024.png` | Liquid-glass app icon, rounded tile |
| `app-icon-glass-fullbleed.svg` · `app-icon-1024-fullbleed.png` | Same, square (stores, masks) |
| `app-icon-flat.svg` | Flat tile (no filters) |
| `adaptive/background.svg` · `foreground.svg` · `monochrome.svg` | Android adaptive layers (108 dp; symbol radius 32 dp, inside the 33 dp safe circle) |
| `store/play-icon-512.png` | Play Store icon (32-bit, full bleed) |
| `store/feature-graphic-1024x500.png` (+ `.svg`) | Play feature graphic (24-bit, no alpha) |
| `social/og-1200x630.png` (+ `.svg`) | Open Graph / social card |
| `favicon/icon.svg` · `favicon.ico` (16/32/48) · `favicon-16/32/48/192/512.png` | Favicons and web manifest |
| `favicon/apple-touch-icon-180.png` · `favicon/maskable-512.png` | iOS touch icon, maskable PWA icon |
| `concepts.png` · `concepts.svg` · `concepts/*.svg` | Exploration record |
| `contact-sheet.png` | Review sheet |
| `src/geometry.json` | Paths and centre lines (`handSelf`, `handCircle`, `sparkPath`, `merged`, `centreSelf`, `centreCircle`) |
| `src/text-outlines.json` | Outlined wordmark, tagline, descriptor and chips |
| `fonts/` | Google Sans Flex variable TTF, `OFL.txt`, `TRADEMARKS.md` |

### `logo-animated.svg`

**Named parts:**

- `#shakti-symbol` contains `#hand-self`, `#hand-circle`, `#pulse`, `#spark` and
  `#glass-sheen` (with `#sheen-band` inside it).
- `#wordmark` (revealed through `#wordmark-reveal`).
- `#draw-self` and `#draw-circle` are the masks' centre-line strokes, with `pathLength="1"`.

**Timeline (about 2.6 s):**

1. The self hand draws on (0.1 s).
2. The circle hand draws on (0.35 s).
3. The spark pops (1.05 s) and sends one pulse ring (1.3 s).
4. The wordmark wipes in (1.0 s).
5. The glass sheen sweeps across the mark (1.45 s).

**Controls:**

- Change the speed with the CSS custom property `--t` (1 = normal).
- Recolour with `--self`, `--self-to`, `--circle`, `--circle-to`, `--spark` and `--ink`.
- With `prefers-reduced-motion: reduce`, and in renderers without CSS animation, the
  finished logo shows statically.
- For video, export frames from a browser. librsvg and sharp show only the final frame.

## Regenerating

```powershell
# Only when brand text changes (needs fontkit installed in any scratch folder):
$env:SHAKTI_NODE_MODULES = "<scratch folder where fontkit is installed>"; node brand/tools/outline_text_v3.mjs
# Everything else (needs sharp from web/node_modules):
node brand/tools/build_logo_v3.mjs
node brand/tools/contrast.mjs
```

`build_logo_v3.mjs` also writes these integrations:

- **Android:**
  - `drawable/ic_launcher_{background,foreground,monochrome}.xml`
  - `drawable/ic_stat_shakti.xml`
  - the legacy `mipmap-*/ic_launcher.png`
- **Flutter:** `app/lib/core/widgets/shakti_mark_paths.dart`, which `ShaktiMark` paints.
- **Website:**
  - `web/app/icon.svg`, `favicon.ico`, `apple-icon.png` and `opengraph-image.png`
  - `web/public/brand/shakti-{horizontal-light,horizontal-dark,symbol-white,symbol-colour,symbol-on-dark,logo-animated}.svg`
  - `web/public/brand/shakti-opengraph.png`

`web/components/landing/Header.tsx` `LogoMark` inlines the `merged` path from
`src/geometry.json`. If the geometry changes, update it there.

The retired v2 generator (`build_logo.mjs`) refuses to run without `--legacy-v2`.
