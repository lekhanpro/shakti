# Shakti identity kit

> **Superseded.** The current identity is **v3 "Sakhi S"**: see [`v3/README.md`](v3/README.md)
> and `tools/build_logo_v3.mjs`. The v2 generator `tools/build_logo.mjs` now refuses to
> run without `--legacy-v2`, because it would overwrite the v3 Android and website icons.
> The palette and the contrast table below still apply to v3 unchanged.

**Previous identity: v2 "Guardian Ring" (December 2026).** This is an original mark for
**Shakti: Personal Safety Network**. It shows an inner flame held inside a ring of three
guardian nodes. Jamun violet is the brand colour and peacock teal is a decorative
accent. Rose stays reserved for emergency actions.

![Guardian Ring contact sheet](logos/shakti-v2-contact-sheet.png)

## Logo

### Concept

- **The flame** stands for *shakti* itself: the user's own strength and agency. It has
  a second tongue and a hollow core, so it reads as a living flame (or a diya / lotus
  bud). It should never read as a drop.
- **The ring** is her trusted circle. Three **guardian nodes** break it into three
  arcs. These are the contacts who receive her SOS. The gaps are deliberate: the circle
  is made of people, not a wall. It describes a support network and does not promise
  guaranteed protection.
- **The wordmark** is a geometric monoline lowercase `shakti`. It uses the same
  round-capped stroke as the ring. The dot of the *i* is a guardian node (peacock in
  the colour lockups). It uses no font, so every renderer shows identical art.

There is no trademarked imagery, no shield and no silhouette. The geometry uses a
256-unit grid: centre at 128,128, ring radius 100, stroke 16, node radius 12. The
three 30-degree gaps are centred on top, lower right and lower left.

### Files (`logos/`)

| File | Use |
|---|---|
| `shakti-v2-symbol-colour.svg` (+ `-512.png`) | Default symbol on light backgrounds: jamun ring, peacock-to-jamun flame |
| `shakti-v2-symbol-on-dark.svg` (+ `-512.png`) | Symbol on dark backgrounds: lilac ring, flame from soft peacock to lilac |
| `shakti-v2-symbol-white.svg` / `-black.svg` | Monochrome symbol (single colour, no gradient) |
| `shakti-v2-horizontal-light.svg` (+ `.png`) | Horizontal lockup for light backgrounds |
| `shakti-v2-horizontal-dark.svg` (+ `.png`) | Horizontal lockup on the night ground |
| `shakti-v2-horizontal-mono-black.svg` / `-mono-white.svg` | One-colour lockups (print, embossing, overlays) |
| `shakti-v2-app-icon.svg` (+ `-1024.png`) | Rounded app icon master |
| `shakti-v2-app-icon-background.svg` / `-foreground.svg` / `-monochrome.svg` | Android adaptive layers on the 108 dp canvas |
| `shakti-v2-play-icon-512.png` | Full-bleed 512 px Play Store icon (Play applies its own mask) |
| `shakti-v2-contact-sheet.png` | Review sheet |

One script generates all of the above. It also writes the Android launcher and
notification icons, `web/app/icon.svg`, `web/app/favicon.ico`,
`web/app/apple-icon.png` and `web/public/brand/*.svg`:

```powershell
node brand/tools/build_logo.mjs     # needs sharp from web/node_modules
node brand/tools/contrast.mjs       # WCAG table below; exits 1 on any failure
```

The Flutter painter (`app/lib/core/widgets/shakti_mark.dart`) and the website
`LogoMark` (`web/components/landing/Header.tsx`, `web/app/opengraph-image.tsx`) contain
the same paths inline. Keep them in sync with `build_logo.mjs`.

### Usage

- **Clear space:** one quarter of the symbol width on every side, which equals the
  ring's gap. For the lockup, measure from the symbol.
- **Minimum size:** the symbol is 20 px or larger. It may go down to 16 px only as the
  full favicon tile. The horizontal lockup is 120 px wide or larger. Below 20 px, use
  the app-icon tile instead of the bare symbol.
- **Colour:** use the colour symbol on light backgrounds and the on-dark symbol on dark
  backgrounds. Use monochrome where only one ink is possible. The gradient appears
  only in the flame.
- **Never** stretch or rotate the mark, re-space the nodes or close the ring gaps. Never
  add a shield or a figure, outline the flame, or recolour any part in emergency rose.
  Never place the colour symbol on busy photography without a glass or solid plate.

### Android launcher icon

`app/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` defines an adaptive
icon from vector layers in `drawable/`:

- a jamun gradient background with a soft peacock glow;
- a white foreground symbol;
- a monochrome layer for Android 13+ themed icons.

The symbol's outer extent, nodes included, sits inside the 66 dp safe circle (radius
31 dp on the 108 dp canvas). Devices below API 26 use the rounded legacy PNGs in
`mipmap-mdpi` … `mipmap-xxxhdpi` (48/72/96/144/192 px). The status-bar icon
`drawable/ic_stat_shakti.xml` is the white symbol.

## Palette: "Jamun & Peacock"

Jamun (Indian blackberry) violet replaces the September indigo and the October plum
and is distinct from both. It also sits far from emergency rose, safe green, caution
amber and info blue. It keeps its colour through blur and translucency, so liquid
glass reads as tinted glass, not grey.

### Brand and semantic

| Role | Light | Dark | Notes |
|---|---|---|---|
| Primary / brand (`actionDeep`, `brand`; dark: `lilac`) | `#5E22C7` | `#CDB6FF` | Buttons, focus, selection, logo ring |
| Primary hover / lighter (`action`) | `#7445DB` | n/a | Hover states, gradients |
| Icon gradient end | `#3B1590` | n/a | App icon background only |
| Accent container | `#EDE5FF` | `#3A2378` | Quiet selection, icon fields |
| Peacock accent (`peacock` / `peacockSoft`) | `#0E8FA3` | `#5FD4E6` | Decoration only: flame, glows, i-dot. Never a state |
| Safe (text) | `#126B47` | `#7BDCAE` | Containers `#DDF2E6` / `#163828`; vivid fill `#10B981` |
| Warn (text) | `#875800` | `#F0C066` | Containers `#FAEDCC` / `#3D3018`; vivid fill `#F59E0B` |
| Info (text) | `#1D5FA3` | `#8DC3F4` | Vivid fill `#3B9CF0` |
| **SOS (emergency only)** | `#E11D48` fill, `#BE123C` text | `#E11D48` fill, `#FB7185` text | Unchanged. Never decorative, never the brand colour |

### Neutrals

| Role | Light | Dark |
|---|---|---|
| Ground (`bg`) | `#F6F4FB` | `#0E0A1A` |
| Ambient | n/a | `#150F26` |
| Surface | `#FFFFFF` | `#1A1530` |
| Surface high | `#EEEAF6` | `#262043` |
| Hairline outline | `#DDD7EA` | `#3D355F` |
| Field outline / glass edge | `#776F90` | `#AAA2C8` / `#4A4170` |
| Text high | `#1B1631` | `#F5F2FD` |
| Text mid | `#4B4463` | `#CCC5E3` |
| Text low | `#5F5879` | `#AAA2C8` |

The website is dark only:

- **Grounds:** night `#0B0917`, deep `#141128`, panel `#1E1A38`, line `#3D355F`.
- **Ink:** `#F5F2FD` / `#CCC5E3` / `#AAA2C8`.
- **Action:** `#5E22C7`, hover `#7445DB`, soft `#CDB6FF`.
- **Peacock:** `#0E8FA3` / `#5FD4E6`.
- **Unchanged:** emerald `#6EE7B7`, amber `#FCD34D`, rose `#FB7185` / `#E11D48`.

The decoy "Notes" stealth colours stay neutral grey on purpose.

### Liquid glass rules

1. Optical glass (blur and refraction) is for **floating** material: the dock, rail,
   map controls and the website header. Clear in-flow cards (home quick actions, ride
   and medical cards) use the veil without content passing beneath. Ordinary content
   groups stay solid.
2. Tint glass with the neutral surface, never with rose. A faint jamun or peacock glow
   behind the glass is fine. The glass itself never signals state.
3. On **floating** clear glass (57% light, 76% dark), text uses **text high**. The
   checker tests it against pure black, pure white, primary and SOS content passing
   beneath. Muted ink (text mid and low) may sit on the dock's 94% label band, on
   in-flow clear cards (whose backdrop is the page ground), or on solid surfaces.
   **Known limit:** light text mid/low on a bare 57% veil over primary, SOS or black
   content falls below 4.5:1 (text mid is 4.02:1 over primary). Do not put muted ink
   on floating clear glass without the dock's text-protection band.
4. High contrast and reduced transparency fall back to opaque surfaces.
5. SOS is a solid rose control, never glass.

### Contrast results (WCAG 2.x)

`node brand/tools/contrast.mjs` generates this table from the values that ship in
`tokens.dart`, `globals.css` and `landing.css`. Text pairs need 4.5:1. The field
outline is a UI boundary and needs 3:1. **All 141 pairs pass**, within the glass rule
above. The smallest margin is white on SOS rose at 4.70:1, the unchanged emergency
fill, which uses bold labels of 15 px or larger. The light field outline measures
4.32:1 against its 3:1 requirement.

<details><summary>Full table</summary>

| Context | Foreground | Background | Ratio | Needs | Result |
|---|---|---|---|---|---|
| app light | textHi `#1B1631` | bg `#F6F4FB` | 15.97:1 | 4.5:1 | Pass |
| app light | textHi `#1B1631` | surface `#FFFFFF` | 17.42:1 | 4.5:1 | Pass |
| app light | textHi `#1B1631` | surfaceHigh `#EEEAF6` | 14.71:1 | 4.5:1 | Pass |
| app light | textMid `#4B4463` | bg `#F6F4FB` | 8.35:1 | 4.5:1 | Pass |
| app light | textMid `#4B4463` | surface `#FFFFFF` | 9.11:1 | 4.5:1 | Pass |
| app light | textMid `#4B4463` | surfaceHigh `#EEEAF6` | 7.69:1 | 4.5:1 | Pass |
| app light | textLo `#5F5879` | bg `#F6F4FB` | 6.10:1 | 4.5:1 | Pass |
| app light | textLo `#5F5879` | surface `#FFFFFF` | 6.65:1 | 4.5:1 | Pass |
| app light | textLo `#5F5879` | surfaceHigh `#EEEAF6` | 5.61:1 | 4.5:1 | Pass |
| app light | primary `#5E22C7` | bg `#F6F4FB` | 7.61:1 | 4.5:1 | Pass |
| app light | primary `#5E22C7` | surface `#FFFFFF` | 8.30:1 | 4.5:1 | Pass |
| app light | primary `#5E22C7` | surfaceHigh `#EEEAF6` | 7.01:1 | 4.5:1 | Pass |
| app light | safe `#126B47` | bg `#F6F4FB` | 5.98:1 | 4.5:1 | Pass |
| app light | safe `#126B47` | surface `#FFFFFF` | 6.52:1 | 4.5:1 | Pass |
| app light | safe `#126B47` | surfaceHigh `#EEEAF6` | 5.51:1 | 4.5:1 | Pass |
| app light | warn `#875800` | bg `#F6F4FB` | 5.62:1 | 4.5:1 | Pass |
| app light | warn `#875800` | surface `#FFFFFF` | 6.13:1 | 4.5:1 | Pass |
| app light | warn `#875800` | surfaceHigh `#EEEAF6` | 5.18:1 | 4.5:1 | Pass |
| app light | info `#1D5FA3` | bg `#F6F4FB` | 5.98:1 | 4.5:1 | Pass |
| app light | info `#1D5FA3` | surface `#FFFFFF` | 6.53:1 | 4.5:1 | Pass |
| app light | info `#1D5FA3` | surfaceHigh `#EEEAF6` | 5.51:1 | 4.5:1 | Pass |
| app light | sosText `#BE123C` | bg `#F6F4FB` | 5.76:1 | 4.5:1 | Pass |
| app light | sosText `#BE123C` | surface `#FFFFFF` | 6.29:1 | 4.5:1 | Pass |
| app light | sosText `#BE123C` | surfaceHigh `#EEEAF6` | 5.31:1 | 4.5:1 | Pass |
| app light | onPrimary `#FFFFFF` | primary `#5E22C7` | 8.30:1 | 4.5:1 | Pass |
| app light | onSafe `#FFFFFF` | safe `#126B47` | 6.52:1 | 4.5:1 | Pass |
| app light | onWarn `#FFFFFF` | warn `#875800` | 6.13:1 | 4.5:1 | Pass |
| app light | textHi `#1B1631` | accentContainer `#EDE5FF` | 14.31:1 | 4.5:1 | Pass |
| app light | primary `#5E22C7` | accentContainer `#EDE5FF` | 6.82:1 | 4.5:1 | Pass |
| app light | safe `#126B47` | safeContainer `#DDF2E6` | 5.56:1 | 4.5:1 | Pass |
| app light | warn `#875800` | warnContainer `#FAEDCC` | 5.27:1 | 4.5:1 | Pass |
| app light | textHi `#1B1631` | errorContainer (sos 16%) `#FADBE2` | 13.52:1 | 4.5:1 | Pass |
| app light | sosText `#BE123C` | danger pill (sos 9%) `#FCEBEF` | 5.47:1 | 4.5:1 | Pass |
| app light | strongOutline (UI) `#776F90` | bg `#F6F4FB` | 4.32:1 | 3:1 | Pass |
| app dark | textHi `#F5F2FD` | bg `#0E0A1A` | 17.64:1 | 4.5:1 | Pass |
| app dark | textHi `#F5F2FD` | surface `#1A1530` | 15.92:1 | 4.5:1 | Pass |
| app dark | textHi `#F5F2FD` | surfaceHigh `#262043` | 13.87:1 | 4.5:1 | Pass |
| app dark | textMid `#CCC5E3` | bg `#0E0A1A` | 11.76:1 | 4.5:1 | Pass |
| app dark | textMid `#CCC5E3` | surface `#1A1530` | 10.61:1 | 4.5:1 | Pass |
| app dark | textMid `#CCC5E3` | surfaceHigh `#262043` | 9.24:1 | 4.5:1 | Pass |
| app dark | textLo `#AAA2C8` | bg `#0E0A1A` | 8.09:1 | 4.5:1 | Pass |
| app dark | textLo `#AAA2C8` | surface `#1A1530` | 7.30:1 | 4.5:1 | Pass |
| app dark | textLo `#AAA2C8` | surfaceHigh `#262043` | 6.36:1 | 4.5:1 | Pass |
| app dark | primary `#CDB6FF` | bg `#0E0A1A` | 10.89:1 | 4.5:1 | Pass |
| app dark | primary `#CDB6FF` | surface `#1A1530` | 9.83:1 | 4.5:1 | Pass |
| app dark | primary `#CDB6FF` | surfaceHigh `#262043` | 8.56:1 | 4.5:1 | Pass |
| app dark | safe `#7BDCAE` | bg `#0E0A1A` | 11.78:1 | 4.5:1 | Pass |
| app dark | safe `#7BDCAE` | surface `#1A1530` | 10.63:1 | 4.5:1 | Pass |
| app dark | safe `#7BDCAE` | surfaceHigh `#262043` | 9.26:1 | 4.5:1 | Pass |
| app dark | warn `#F0C066` | bg `#0E0A1A` | 11.55:1 | 4.5:1 | Pass |
| app dark | warn `#F0C066` | surface `#1A1530` | 10.42:1 | 4.5:1 | Pass |
| app dark | warn `#F0C066` | surfaceHigh `#262043` | 9.08:1 | 4.5:1 | Pass |
| app dark | info `#8DC3F4` | bg `#0E0A1A` | 10.44:1 | 4.5:1 | Pass |
| app dark | info `#8DC3F4` | surface `#1A1530` | 9.42:1 | 4.5:1 | Pass |
| app dark | info `#8DC3F4` | surfaceHigh `#262043` | 8.21:1 | 4.5:1 | Pass |
| app dark | sosText `#FB7185` | bg `#0E0A1A` | 7.24:1 | 4.5:1 | Pass |
| app dark | sosText `#FB7185` | surface `#1A1530` | 6.54:1 | 4.5:1 | Pass |
| app dark | sosText `#FB7185` | surfaceHigh `#262043` | 5.70:1 | 4.5:1 | Pass |
| app dark | onPrimary `#0E0A1A` | primary `#CDB6FF` | 10.89:1 | 4.5:1 | Pass |
| app dark | onSafe `#0E0A1A` | safe `#7BDCAE` | 11.78:1 | 4.5:1 | Pass |
| app dark | onWarn `#0E0A1A` | warn `#F0C066` | 11.55:1 | 4.5:1 | Pass |
| app dark | textHi `#F5F2FD` | accentContainer `#3A2378` | 11.23:1 | 4.5:1 | Pass |
| app dark | primary `#CDB6FF` | accentContainer `#3A2378` | 6.94:1 | 4.5:1 | Pass |
| app dark | safe `#7BDCAE` | safeContainer `#163828` | 7.78:1 | 4.5:1 | Pass |
| app dark | warn `#F0C066` | warnContainer `#3D3018` | 7.61:1 | 4.5:1 | Pass |
| app dark | textHi `#F5F2FD` | errorContainer (sos 16%) `#3A1634` | 14.14:1 | 4.5:1 | Pass |
| app dark | sosText `#FB7185` | danger pill (sos 9%) `#2C1632` | 6.15:1 | 4.5:1 | Pass |
| app dark | strongOutline (UI) `#AAA2C8` | bg `#0E0A1A` | 8.09:1 | 3:1 | Pass |
| app both | white `#FFFFFF` | sos `#E11D48` | 4.70:1 | 4.5:1 | Pass |
| app both | white `#FFFFFF` | sosDeep `#BE123C` | 6.29:1 | 4.5:1 | Pass |
| glass light 57% floating | textHi `#1B1631` | veil over primary `#BAA0E7` | 7.69:1 | 4.5:1 | Pass |
| glass light 57% floating | textHi `#1B1631` | veil over sos `#F29EB0` | 8.54:1 | 4.5:1 | Pass |
| glass light 57% floating | textHi `#1B1631` | veil over black `#919191` | 5.53:1 | 4.5:1 | Pass |
| glass light 57% floating | textHi `#1B1631` | veil over white `#FFFFFF` | 17.42:1 | 4.5:1 | Pass |
| glass dark 76% floating | textHi `#F5F2FD` | veil over primary `#453C62` | 9.15:1 | 4.5:1 | Pass |
| glass dark 76% floating | textHi `#F5F2FD` | veil over sos `#4A1736` | 12.95:1 | 4.5:1 | Pass |
| glass dark 76% floating | textHi `#F5F2FD` | veil over black `#141024` | 16.83:1 | 4.5:1 | Pass |
| glass dark 76% floating | textHi `#F5F2FD` | veil over white `#514D62` | 7.34:1 | 4.5:1 | Pass |
| glass light 57% in-flow | textHi `#1B1631` | veil over ground `#FBFAFD` | 16.75:1 | 4.5:1 | Pass |
| glass light 57% in-flow | textMid `#4B4463` | veil over ground `#FBFAFD` | 8.76:1 | 4.5:1 | Pass |
| glass light 57% in-flow | textLo `#5F5879` | veil over ground `#FBFAFD` | 6.39:1 | 4.5:1 | Pass |
| glass light 57% in-flow | textHi `#1B1631` | veil over surface high `#F8F6FB` | 16.23:1 | 4.5:1 | Pass |
| glass light 57% in-flow | textMid `#4B4463` | veil over surface high `#F8F6FB` | 8.48:1 | 4.5:1 | Pass |
| glass light 57% in-flow | textLo `#5F5879` | veil over surface high `#F8F6FB` | 6.19:1 | 4.5:1 | Pass |
| glass dark 76% in-flow | textHi `#F5F2FD` | veil over ground `#17122B` | 16.41:1 | 4.5:1 | Pass |
| glass dark 76% in-flow | textMid `#CCC5E3` | veil over ground `#17122B` | 10.94:1 | 4.5:1 | Pass |
| glass dark 76% in-flow | textLo `#AAA2C8` | veil over ground `#17122B` | 7.52:1 | 4.5:1 | Pass |
| glass dark 76% in-flow | textHi `#F5F2FD` | veil over surface high `#1D1835` | 15.39:1 | 4.5:1 | Pass |
| glass dark 76% in-flow | textMid `#CCC5E3` | veil over surface high `#1D1835` | 10.26:1 | 4.5:1 | Pass |
| glass dark 76% in-flow | textLo `#AAA2C8` | veil over surface high `#1D1835` | 7.06:1 | 4.5:1 | Pass |
| glass light 94% dock band | textHi `#1B1631` | veil over primary `#F5F2FC` | 15.75:1 | 4.5:1 | Pass |
| glass light 94% dock band | textMid `#4B4463` | veil over primary `#F5F2FC` | 8.23:1 | 4.5:1 | Pass |
| glass light 94% dock band | textLo `#5F5879` | veil over primary `#F5F2FC` | 6.01:1 | 4.5:1 | Pass |
| glass light 94% dock band | textHi `#1B1631` | veil over sos `#FDF1F4` | 15.81:1 | 4.5:1 | Pass |
| glass light 94% dock band | textMid `#4B4463` | veil over sos `#FDF1F4` | 8.27:1 | 4.5:1 | Pass |
| glass light 94% dock band | textLo `#5F5879` | veil over sos `#FDF1F4` | 6.04:1 | 4.5:1 | Pass |
| glass light 94% dock band | textHi `#1B1631` | veil over black `#F0F0F0` | 15.28:1 | 4.5:1 | Pass |
| glass light 94% dock band | textMid `#4B4463` | veil over black `#F0F0F0` | 7.99:1 | 4.5:1 | Pass |
| glass light 94% dock band | textLo `#5F5879` | veil over black `#F0F0F0` | 5.83:1 | 4.5:1 | Pass |
| glass light 94% dock band | textHi `#1B1631` | veil over white `#FFFFFF` | 17.42:1 | 4.5:1 | Pass |
| glass light 94% dock band | textMid `#4B4463` | veil over white `#FFFFFF` | 9.11:1 | 4.5:1 | Pass |
| glass light 94% dock band | textLo `#5F5879` | veil over white `#FFFFFF` | 6.65:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textHi `#F5F2FD` | veil over primary `#251F3C` | 14.18:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textMid `#CCC5E3` | veil over primary `#251F3C` | 9.45:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textLo `#AAA2C8` | veil over primary `#251F3C` | 6.50:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textHi `#F5F2FD` | veil over sos `#261531` | 15.40:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textMid `#CCC5E3` | veil over sos `#261531` | 10.26:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textLo `#AAA2C8` | veil over sos `#261531` | 7.06:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textHi `#F5F2FD` | veil over black `#18142D` | 16.15:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textMid `#CCC5E3` | veil over black `#18142D` | 10.76:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textLo `#AAA2C8` | veil over black `#18142D` | 7.40:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textHi `#F5F2FD` | veil over white `#28233C` | 13.61:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textMid `#CCC5E3` | veil over white `#28233C` | 9.07:1 | 4.5:1 | Pass |
| glass dark 94% dock band | textLo `#AAA2C8` | veil over white `#28233C` | 6.24:1 | 4.5:1 | Pass |
| web | ink `#F5F2FD` | night `#0B0917` | 17.83:1 | 4.5:1 | Pass |
| web | ink `#F5F2FD` | deep `#141128` | 16.66:1 | 4.5:1 | Pass |
| web | ink `#F5F2FD` | panel `#1E1A38` | 15.08:1 | 4.5:1 | Pass |
| web | ink2 `#CCC5E3` | night `#0B0917` | 11.88:1 | 4.5:1 | Pass |
| web | ink2 `#CCC5E3` | deep `#141128` | 11.10:1 | 4.5:1 | Pass |
| web | ink2 `#CCC5E3` | panel `#1E1A38` | 10.05:1 | 4.5:1 | Pass |
| web | ink3 `#AAA2C8` | night `#0B0917` | 8.17:1 | 4.5:1 | Pass |
| web | ink3 `#AAA2C8` | deep `#141128` | 7.64:1 | 4.5:1 | Pass |
| web | ink3 `#AAA2C8` | panel `#1E1A38` | 6.91:1 | 4.5:1 | Pass |
| web | actionSoft `#CDB6FF` | night `#0B0917` | 11.01:1 | 4.5:1 | Pass |
| web | actionSoft `#CDB6FF` | deep `#141128` | 10.29:1 | 4.5:1 | Pass |
| web | actionSoft `#CDB6FF` | panel `#1E1A38` | 9.31:1 | 4.5:1 | Pass |
| web | safeSoft `#6EE7B7` | night `#0B0917` | 12.93:1 | 4.5:1 | Pass |
| web | safeSoft `#6EE7B7` | deep `#141128` | 12.08:1 | 4.5:1 | Pass |
| web | safeSoft `#6EE7B7` | panel `#1E1A38` | 10.93:1 | 4.5:1 | Pass |
| web | warnSoft `#FCD34D` | night `#0B0917` | 13.67:1 | 4.5:1 | Pass |
| web | warnSoft `#FCD34D` | deep `#141128` | 12.77:1 | 4.5:1 | Pass |
| web | warnSoft `#FCD34D` | panel `#1E1A38` | 11.56:1 | 4.5:1 | Pass |
| web | sosSoft `#FB7185` | night `#0B0917` | 7.32:1 | 4.5:1 | Pass |
| web | sosSoft `#FB7185` | deep `#141128` | 6.84:1 | 4.5:1 | Pass |
| web | sosSoft `#FB7185` | panel `#1E1A38` | 6.19:1 | 4.5:1 | Pass |
| web | white `#FFFFFF` | action-strong `#5E22C7` | 8.30:1 | 4.5:1 | Pass |
| web | white `#FFFFFF` | action (hover) `#7445DB` | 5.81:1 | 4.5:1 | Pass |
| web | pearl ink `#1D0F45` | pearl top `#F8F5FF` | 16.16:1 | 4.5:1 | Pass |
| web | pearl ink `#1D0F45` | pearl bottom `#DCCDFF` | 11.79:1 | 4.5:1 | Pass |
| web | night `#0B0917` | action-soft `#CDB6FF` | 11.01:1 | 4.5:1 | Pass |
| web | ink `#F5F2FD` | glass (deep 42% over plum glow) `#3F1B84` | 11.17:1 | 4.5:1 | Pass |

141/141 pairs pass.

</details>

## Legacy assets (do not use for new work)

Everything else in this kit predates the v2 identity and is kept for history:

- `logos/shakti-symbol-*`, `logos/shakti-horizontal-*` and `logos/shakti-stacked-*`
  hold the September 2026 indigo shield-and-flame mark.
- `icons/`, `store/`, `social/`, `presentation/`, `print/`, `illustrations/`,
  `wallpapers/`, `guides/shakti-brand-guide.pdf`, `identity-preview.*`, `preview.jpg`,
  `index.html` and `asset-manifest.json` were built from the indigo mark.
- `tools/build_brand.py` and `tools/validate_brand.py` are the legacy Python
  generator and validator. **Do not run `build_brand.py --integrate`**: it would
  overwrite the v2 Android and website icons with the old shield.

Regenerating the social, store and print artwork in the v2 identity is still to do.

The October 2026 plum palette (`#6C3B5D`) is also retired; see `legacyColors` in
`tokens.json`.

## Fonts and rights

Poppins and Nunito (`fonts/`) belong to the legacy artwork; the v2 wordmark uses no
font. The app bundles Manrope and Inter, and the website uses Bricolage Grotesque and
Instrument Sans. See `LICENSE.md`.

## Store and launch use

These were verified on 21 October 2026 against the official [Google Play graphic requirements](https://support.google.com/googleplay/android-developer/answer/9866151) and the [Android adaptive-icon guidance](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive). The Play icon must be a 512 px square, 32-bit PNG, under 1024 KB (`logos/shakti-v2-play-icon-512.png`). The 1024 × 500 feature graphic in `store/` still uses the legacy design.

Actual app screenshots must be captured separately from a tested Android build before completing the Play listing; the kit does not fabricate device captures. Do not add a Google Play availability badge or a published-release claim until the listing is live. Closed testing, open testing and production remain subject to the account, signing, policy and device gates in `docs/play-alpha-release.md`.

No legal trademark clearance is implied. Team credit: **Lekhan, Manas, Vikat and Hemanth**, DBIT, VTU 1BCP308 Community Project. The supplied syllabus calls the applicable app category Topic 22; avoid repeating the older Topic 25 label in new assets.
