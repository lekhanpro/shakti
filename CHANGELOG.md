# Changelog

All notable changes to Shakti are recorded in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Check on me**: one-off or daily scheduled check-ins. A local notification asks "Are you safe?"; confirm with your PIN (the duress PIN looks like success and raises a silent SOS). If the grace time passes, the normal SOS countdown starts. Schedules persist and are re-armed on startup; a miss older than 30 minutes (phone off, app closed) is recorded instead of raising a late SOS.
- **Saved places on the map**: Home, College and Work are drawn as hexagon markers, listed under "Your places", with a walking route and a one-tap "Share ETA" SMS.
- **Offline safety pack**: save police stations, hospitals, 24/7 pharmacies and shelters within 5, 10 or 15 km, with a "last updated" stamp and manual refresh. Ordinary map loads now merge into the cache instead of replacing it. Map tiles are not saved (offline regions need a hosted style URL; Shakti uses a locally filtered style).
- **Where are you? reply**: text your current location to one chosen contact. User-initiated only; messages are never read.
- **Medical info in SOS SMS** (opt-in, off by default): blood group and allergies, dropped first when the SMS would exceed 3 parts.
- **Battery-aware mode**: at 15% or below during Walk With Me or a check-in, offers once to text a low-battery notice to your circle.
- SOS countdown length can be changed in Settings; a failed SOS SMS can be retried from the SOS screen; evidence recordings can be deleted.

### Fixed
- A duress-PIN (covert) SOS no longer blocks every later SOS: a visible trigger, or the new Home card, brings it on screen to follow or resolve.
- An SOS SMS no longer fails because a ride or check-in SMS is still being sent; sends are queued.
- When the first SOS SMS had no location, one follow-up SMS with the maps link is sent once a fix arrives.
- The SOS SMS no longer includes a dead "Track live" link when cloud alerts are off or no backend is configured.
- The duress PIN now works at a Walk With Me check-in (and at the arrival prompt it no longer also sends "I reached safely").
- Walk With Me survives Android killing the app: the deadline is saved and resumed on startup; a deadline missed within 30 minutes starts the SOS countdown.
- History entries show the recorded position and open an FIR draft for that incident.
- An open "Are you safe?" check-in is shown as a card on Home, so it is visible after unlocking from the notification.
- AI Guard no longer offers a retry that cannot succeed when no backend is configured.
- Retry and "add" actions for empty or failed states in Walk With Me, Medical ID and the "I'm safe" sheet; FIR "Export PDF" is disabled for an empty draft; honest wording after resolving an SOS and in onboarding.

## [2.1.0] - 2026-12-10

### Added
- **Safe Home**: a private, encrypted (AES-256-GCM), hash-chained journal for documenting domestic abuse, with an offline safety plan, a rights guide (DV Act 2005, Zero FIR, 181) and a PDF export. Hidden by default, re-locked with the PIN, never reachable in decoy mode, with quick exit.
- Optional neutral wording for check-in and ride SMS, plus an explainer that Shakti's texts also appear in the phone's Messages app.
- Floating liquid-glass dock with four tabs and a Tools sheet; Walk With Me moved into Tools.
- Glass icons and a new rose glass SOS orb.
- "Guardian Ring" logo and the "Jamun & Peacock" palette (WCAG AA checked).
- MapLibre map with OpenFreeMap vector tiles and Photon place search.
- Research brief in `docs/research/`.

### Fixed
- AI: backend config is validated, each failure has a specific error, and the app falls back to offline mode clearly.
- Location: permission and location-service states, last-known fix fallback, a longer fresh fix, live follow, an accuracy circle and a working locate-me button.
- Boundary lines are removed from the map style.

## [2.0.0] - 2026-12-09

### Added

- **Ride Safe.** Log a cab, auto, bike taxi or bus with its plate, driver and destination, then send an SMS with your location to your trusted circle. Indian registration numbers are normalised and formatted for both state series (`KA 01 AB 1234`) and Bharat series (`22 BH 1234 AA`). The check is advisory, so a partial plate can still be sent. If the message would be too long, the destination is dropped first and then the driver, so the plate and location link always fit. Optionally starts Walk With Me for the trip's ETA.
- **"I'm safe" check-in.** One tap sends an SMS check-in with your location to your trusted circle.
- **Medical ID.** Blood group, allergies, medical notes and emergency contacts. Responders can open it from the lock screen only if you opt in. That option is off by default and hidden in stealth mode.
- **Offline Safety Guides.** Covers rides, walking at night, public transport, being followed, online harassment (with a pointer to the cybercrime.gov.in portal) and your rights when reporting, including Zero FIR. General information, not legal advice.

### Changed

- **Liquid-glass design system** across every button, with a spring press animation, haptics, and reduced-motion and high-contrast fallbacks. Emergency surfaces stay solid for legibility.
- **Redesigned website landing page.**
- README rewritten, with a comparison table, architecture diagram, privacy model and roadmap.
- Added community files: contributing guide, code of conduct, security policy, issue templates and pull request template.

## [1.0.0] - Initial development (from 2026-09-29)

### Added

- Local SOS with a countdown, swipe-to-cancel, and triggers from a triple power press, shake and a voice phrase.
- SMS to trusted contacts that does not wait for internet requests, plus optional Telegram cloud alerts through Supabase Edge Functions.
- A guardian tracker that opens in the browser, with token-scoped access, Realtime invalidation and polling as a fallback.
- Walk With Me escort timer with PIN check-in and safe-place arrival prompts.
- Duress PIN with a decoy notes screen and a silent SOS. PIN hashing with PBKDF2-SHA256, biometrics and auto-lock.
- Encrypted (AES-256-GCM) audio evidence vault with playback and export.
- Safety map with nearby havens from OpenStreetMap and scored walking routes.
- Fake call, siren and strobe.
- AI Guard chat, distress banner, and an FIR draft written with AI help or from an offline template, exported as a PDF.
- CI covering Flutter analysis, tests and coverage, the Android build, Kotlin tests, Deno functions, migrations and RLS, and website checks.

[Unreleased]: https://github.com/lekhanpro/shakti/commits/main
