---
name: Shakti Android
description: Lavender-white and jamun violet with clear glass for floating safety controls
colors:
  primary: "#5E22C7"
  identity: "#5E22C7"
  primary-hover: "#7445DB"
  on-primary: "#FFFFFF"
  accent-container: "#EDE5FF"
  peacock: "#0E8FA3"
  emergency: "#E11D48"
  emergency-deep: "#BE123C"
  emergency-highlight: "#FB7185"
  safe: "#126B47"
  warning: "#875800"
  info: "#1D5FA3"
  ground: "#F6F4FB"
  ambient: "#F6F4FB"
  surface: "#FFFFFF"
  surface-high: "#EEEAF6"
  outline: "#DDD7EA"
  field-outline: "#776F90"
  glass-edge: "#DDD7EA"
  text-primary: "#1B1631"
  text-secondary: "#4B4463"
  text-muted: "#5F5879"
  dark-primary: "#CDB6FF"
  dark-accent-container: "#3A2378"
  dark-peacock: "#5FD4E6"
  dark-ground: "#0E0A1A"
  dark-surface: "#1A1530"
  dark-surface-high: "#262043"
  dark-outline: "#3D355F"
  dark-glass-edge: "#4A4170"
  dark-text-primary: "#F5F2FD"
  dark-text-secondary: "#CCC5E3"
  dark-text-muted: "#AAA2C8"
  dark-safe: "#7BDCAE"
  dark-warning: "#F0C066"
  dark-info: "#8DC3F4"
typography:
  display:
    fontFamily: Google Sans Flex
    fontSize: 48px
    fontWeight: 800
    lineHeight: 1.02
    letterSpacing: -1.6px
  headline:
    fontFamily: Google Sans Flex
    fontSize: 26px
    fontWeight: 700
    lineHeight: 1.18
    letterSpacing: -0.6px
  title:
    fontFamily: Google Sans Flex
    fontSize: 18px
    fontWeight: 600
    lineHeight: 1.18
    letterSpacing: 0px
  body:
    fontFamily: Google Sans Flex
    fontSize: 14px
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: Google Sans Flex
    fontSize: 15px
    fontWeight: 600
    lineHeight: 1.2
rounded:
  sm: 12px
  md: 16px
  card: 20px
  lg: 28px
  dock: 24px
  pill: 999px
spacing:
  xxs: 4px
  xs: 8px
  sm: 12px
  md: 16px
  lg: 24px
  xl: 32px
  xxl: 48px
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: 56px
  button-outlined:
    textColor: "{colors.text-primary}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: 56px
  input:
    backgroundColor: "{colors.surface-high}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.md}"
    padding: 18px 16px
  chip-selected:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.on-primary}"
    rounded: "{rounded.pill}"
  glass-surface:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.card}"
    padding: 16px
  navigation-dock:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.dock}"
    padding: 6px
  sos:
    backgroundColor: "{colors.emergency}"
    textColor: "{colors.on-primary}"
    size: 220px
---

# Design System: Shakti Android

## Overview

**Creative North Star: "Jamun violet, peacock light, clear glass"**

On 23 October 2026 the owner replaced the earlier dark-first direction with a light
layout and requested the clear Liquid Glass appearance seen in current iOS
references. In December 2026 the identity moved to the "Jamun & Peacock" palette,
which replaced warm ivory and plum, first with the v2 "Guardian Ring" mark and then
with the v3 "Sakhi S" mark: two hands that together draw an S, with a spark beside
it. The tagline is "Your strength. Your circle." and the wordmark is outlined
Google Sans Flex; `brand/v3/README.md` holds the v3 rules and asset list. The Android app keeps its light layout
and uses optical glass for floating controls. Jamun violet carries ordinary actions,
peacock teal is decoration only, and rose keeps SOS distinct. `brand/README.md`
holds the logo rules and the WCAG table produced by `brand/tools/contrast.mjs`.

This is a Flutter Android task interface. Material 3 controls, system navigation,
safe areas and readable instructions govern its behavior. Apple materials inform
its optical treatment; the Flutter rendering is a project implementation with a
blur fallback. It does not establish Apple rendering parity or handset performance.
Runtime source is normative. This file and `.impeccable/design.json` describe
`app/`; `web/DESIGN.md` governs the website. Frontmatter pixel values represent
Flutter logical dp, with system text scaling applied separately.

**Key Characteristics:**

- Lavender-white light mode by default, with persisted Light, Dark and System choices.
- Clear floating navigation and map controls above solid, quiet content surfaces.
- Bundled Google Sans Flex for every role: big, tight display cuts and rounder, friendly body text.
- One glass material (`ShaktiGlass`) for every surface, from the dock to cards, sheets and chips.
- Immediate safety actions, readable state labels and reduced-motion alternatives.

## Colors

### Primary

Jamun violet (`#5E22C7`) is the light-mode action, focus and selection color.
Filled primary buttons use white text (8.3:1), and pale violet containers
(`#EDE5FF`) carry quieter selections and icon fields. In the dark appearance,
pale violet actions (`#CDB6FF`) sit on a violet-black night, and filled primary
controls use night text. Features resolve roles through `context.shakti` and the
Material color scheme. The legacy `lilac` and `brand` getters are aliases of the
current primary role.

Peacock teal (`ShaktiColors.peacock` `#0E8FA3`, `peacockSoft` `#5FD4E6`) is a
brand accent for the logo (circle hand and spark), glows and illustration only. It never marks
state and never replaces a semantic color.

### Semantic

Dark green, amber and blue support safe/resolved, caution and information states
in light mode. Their lighter dark-mode counterparts preserve legibility. Pair
state color with text or an icon. A configured contact or trigger does not promise
protection. SOS uses rose with white labels. Emergency text, including the danger
status pill, uses deep rose in light mode and the bright rose highlight in dark
mode.

### Neutral

The page field is a cool lavender-white (`#F6F4FB`) with white and pale lavender
surfaces, so clear glass reads as glass. Dark mode uses violet-tinted night
surfaces (`#0E0A1A` / `#1A1530` / `#262043`). Hairline group boundaries and stronger
field outlines serve different purposes. Content ink stays opaque. Glass veils and
specular light are restricted to floating material, preserving clear text. On
floating clear glass, where content can pass beneath, text uses the primary text
role. Muted text sits only on the dock's 94% label band, on in-flow clear cards
(whose backdrop is the ground) or on solid surfaces. `brand/tools/contrast.mjs` checks every pair,
including veils over black, white, primary and rose backdrops.

**The Emergency Priority Rule.** Keep SOS clearly labeled and visually dominant;
decoration and navigation never delay an emergency callback.

## Typography

Google Sans Flex (SIL OFL 1.1, `ofl/googlesansflex` in the Google Fonts
repository) is the one bundled family, with its license available offline
through Settings. It is a variable font. `FontWeight` drives `wght`.
`ShaktiFonts.axes` sets optical size (`opsz` follows the point size) and
roundness (`ROND`): 0 for display, 20 for headlines, 45 for body and 70 for
labels. Platform fallback renders characters outside its coverage.

The runtime ramp uses display sizes 48/36/30 (weights 800/800/700, line heights
1.02/1.06/1.1, tracking -1.6/-1.1/-0.7), headlines 26/23/20, title sizes 18/16/14,
body sizes 16/14/12 and labels 15/13/11. Other headings use 1.18, body 1.5 and
labels 1.2. Display and headline tracking is tight; body and labels open slightly
(+0.1 to +0.3).

Shared page headings, the home greeting and onboarding use smaller heading roles
on narrow layouts with large text. The app caps text scaling at 2x; body copy
continues to scale within that range. Decorative avatar initials and the SOS
wordmark may fit within their fixed shapes without changing body-text scaling.

## Layout

Pages normally use a 24 dp side inset and the spacing scale above. Lists below the
floating dock reserve 128 dp at the end. Native safe areas and keyboard insets keep
controls usable; focused input hides the phone dock.

Four destinations retain branch state: Shield, Map, Guardian and Settings. A round
glass Tools button beside the dock opens a sheet with Walk with me (Escort, a
full-screen route), Ride safe, I'm safe, Fake call, Siren, Medical ID, Safety guides
and Evidence vault. The shell becomes a Material navigation rail at 760 dp, with
Tools as its trailing button. The phone dock uses five 48 dp-or-larger semantic
targets. When scaled 11 dp labels exceed 15 dp, visible
labels yield to icons while destination names remain available to assistive tools.

Home presents the brand, greeting, truthful contact status, real-contact preview
and prominent SOS, then walk/fake-call actions. Supporting lists and instructions
remain scrollable. Contacts, evidence and safe places use plain introductions and
grouped records rather than putting every paragraph inside a card.

## Elevation & Depth

**One material.** `lib/core/glass/shakti_glass.dart` is the single source of
truth. `ShaktiGlass` takes a `GlassStyle` preset:

- `bar`: navigation bars, the dock fallback and the rail.
- `control`: floating buttons such as Locate and the Tools drop.
- `sheet`: sheets, dialogs and other text-rich overlays.
- `card`: grouped content and list sections.
- `field`: inputs.
- `chip`: chips and small pills.

Every preset shares the dock's language: a surface veil, a diagonal sheen, a
curved specular rim (`paintGlassRim`), a fingertip light, an outside-only shadow
and a spring press (`GlassMotion`). Material widgets get the same rim through
`GlassRimBorder` in the theme: cards, dialogs, bottom sheets, snackbars, chips,
segmented buttons and menus. Sheets open through `showShaktiSheet`, which puts
the content in a `GlassSheet` pane. `GlassSurface` and `ShaktiCard` are thin
wrappers. Floating presets (`bar`, `control`, `sheet`) sample the backdrop.
In-flow presets (`card`, `field`, `chip`) keep the veil, sheen, rim and shadow
without a filter, so long lists stay cheap. `GlassSurface` enables the
backdrop only when `blur: true`, as used by the rail and selected floating map
controls.

**The dock outline (Shakti 3).** The 2.1.0 dock showed an outline rectangle on
device. Host Impeller renders with Flutter GPU did not reproduce it. Three
causes that only appear on device are now closed:

- The Android navigation bar under the dock had no style of its own. Three-button
  navigation added a contrast scrim and divider, and Android 14 and earlier took
  the default `AppBar` style's black bar. `shaktiOverlayStyle` now makes the bar
  transparent, without scrim or divider, and the app is edge to edge on every
  version.
- Outlined cards that scrolled under the clear capsule framed it. The
  `DockScrollEdge` band now fades them into the ground.
- The renderer filters through a rectangular clip. The dock now sits inside a
  rounded `DockEnvelopeClipper`, so nothing rectangular can leave it.

`test/widget/glass_dock_edge_test.dart` guards the result. Text-rich overlays use an 88% surface veil. Explicit `clear: true`
controls, including the dock and home quick actions, use 57% in light mode and 76%
in dark mode, with a further gradient for ink contrast, a curved specular rim,
local touch light and a soft outside-only offset shadow. Dark touch light peaks at 6% white;
light touch light peaks at 38%. The dock additionally enables `protectText`,
grading from its clear rim veil to 94% opacity across the central band at stops
0/0.22/0.8/1. Scrolling words therefore soften beneath the icon and label area.
Home clear controls keep their uniform veil. These stronger veils adapt the
clear-glass reference to Shakti's opaque ink and safety controls.

The bounded backdrop path uses an Impeller fragment shader for refraction when
supported, with a clipped sigma-7 blur fallback. Its fixed 25-tap Gaussian softens
the underlying scene at approximately 3 dp sigma, with up to 2.5 dp rim refraction.
Foreground labels remain sharp. This static cost stays confined to clipped
floating controls. The outside-only shadow avoids feeding a filled shadow plane
back through the lens.

Host GPU tests with `--enable-impeller` have exercised the shader and asserted an
active shader filter. Separate software renders exercise the fallback. Android
device rendering, platform-view composition and GPU frame timing still need
physical verification. High contrast or accessible navigation removes optical effects and
uses opaque material. Reduced motion removes press scaling and lensing, while
retaining readable static separation. There is no full-screen glass animation.

The solid SOS circle uses a rose-to-deep-rose fill and one deep-rose shadow with
24 dp blur, a (0, 10) offset and 16% opacity. Its quiet ripple is local to the
emergency control.

**The Bounded Material Rule.** Keep refraction and blur clipped to floating controls;
ordinary content groups use in-flow glass without a backdrop filter, and accessibility fallbacks stay opaque.

## Shapes

Controls use 16 dp corners, grouped content 20 dp and sheets 28 dp. The phone dock
uses a 24 dp outer radius and 18 dp selection shape. Pills identify compact state
and choice. SOS remains a 220 dp circle within a 253 dp ripple canvas. Preserve
native Material switch, dialog and input structure.

## Components

### Buttons and choices

Primary buttons have a 56 dp minimum height with white text on jamun violet in light mode.
Outlined buttons use opaque ink and a restrained boundary. Every interactive
control has a minimum 48 dp target. Selected duration/caller chips use primary and
on-primary roles; relationship choices use a violet container with a checkmark.
Map filters retain their category icons. Appearance uses full-width Material radio
rows with an explicit selected state for Light, Dark and System.

### Content groups and fields

Groups default to 16 dp padding and in-flow `GlassStyle.card` glass. Pressable groups spring down
to 0.985 (snappy) and back (bouncy) when motion is enabled. Fields use the field veil,
18 dp vertical/16 dp horizontal padding, a stronger neutral outline and a 1.5 dp
primary focus border. Labels, disabled controls and validation errors retain their
Material states.

### Navigation and motion

The **SIGNATURE INTERACTION** is the dock's 240 ms `easeOutCubic` selection glide
inside bounded optical glass. Navigation callbacks run immediately. Icons change
over 140 ms; onboarding uses the 240 ms page transition. Touch light follows local
pointer position without a continuous animation loop. SOS press feedback uses
0.94 scale over 150 ms and a 1600 ms local breathing cycle. Shared state changes
use 300 ms.

Glass presses are springs (`GlassMotion`): a snappy 260 ms spring presses down,
and a bouncy 420 ms spring releases with a small overshoot. Glass sheets arrive
on a smooth 380 ms spring curve. Pushed pages use the Material 3 Expressive
fade-forwards shared axis, and predictive back on Android
(`ShaktiPageTransitionsBuilder`). Supporting sections on Home and the Tools
tiles rise 16 dp and fade in once, 45 ms apart, on the emphasized-decelerate
curve (`Entrance`). The SOS orb is never part of an entrance. Only an opacity
and a translation animate around constant children, so no large tree rebuilds
per frame.

Reduced motion removes spatial transitions, page transitions, entrances, sheet
animation, press springs, lensing and continuous breathing. SOS routing has no page transition, and the countdown keeps a fixed
cancellation footer. Fake-call ringing starts before optional preference saving;
the call stays a believable dialer and the decoy Notes interface stays neutral.

### Supporting states

Keep loading, error and empty states truthful. Guardian keeps its draft and a
keyboard-aware composer. The map exposes attribution and uses standard OSM tiles
when no CARTO key is configured; keyed CARTO selects matching light/dark artwork.
Evidence and history describe storage and dispatch status without implying
confirmed delivery. AI errors offer recovery and do not claim hosted service
availability without a successful deployed check.

## Do's and Don'ts

### Do

- Do resolve feature colors through semantic roles in both appearances.
- Do preserve 48 dp targets, semantic actions and the visible SOS cancellation control.
- Do keep content ink opaque and accessibility glass fallbacks solid.
- Do verify narrow screens, 200% text, dark appearance and real populated data.
- Do distinguish software fallback renders, host Impeller renders and Android device verification.

### Don't

- Don't delay emergency actions for animation, network access or optional preferences.
- Don't extend backdrop refraction or blur to ordinary content rows or the whole page.
- Don't invent contacts, readiness, delivery confirmations or live service results.
- Don't reintroduce the removed volume/accessibility trigger.
- Don't treat static screenshots as proof of smoothness, Apple parity or Play Protect approval.
