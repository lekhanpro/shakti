<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="brand/logos/shakti-horizontal-dark.svg">
    <img src="brand/logos/shakti-horizontal-light.svg" width="360" alt="Shakti logo: a shield with a flame, next to the word Shakti">
  </picture>
</p>

<h3 align="center">Your people. One signal away.</h3>

<p align="center">
  An Android personal-safety app that keeps working without mobile data.<br>
  Local SOS, carrier SMS to the people you trust, encrypted evidence, and a guardian tracker that opens in any browser.
</p>

<p align="center">
  <a href="https://github.com/lekhanpro/shakti/actions/workflows/ci.yml"><img src="https://github.com/lekhanpro/shakti/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI status on the main branch"></a>
  <a href="https://github.com/lekhanpro/shakti/releases"><img src="https://img.shields.io/github/v/release/lekhanpro/shakti?include_prereleases&amp;label=release" alt="Latest release, including prereleases"></a>
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&amp;logoColor=white" alt="Android 7.0 and later">
  <img src="https://img.shields.io/badge/Flutter-3.47.5-02569B?logo=flutter&amp;logoColor=white" alt="Flutter 3.47.5">
  <a href="#license"><img src="https://img.shields.io/badge/license-not_yet_chosen-lightgrey" alt="License not yet chosen"></a>
  <img src="https://img.shields.io/badge/stage-alpha-b7a8ee" alt="Alpha stage">
</p>

<p align="center">
  <a href="https://github.com/lekhanpro/shakti/releases/latest"><img src="https://img.shields.io/badge/Download_for_Android-APK-635BFF?style=for-the-badge&amp;logo=android&amp;logoColor=white" alt="Download the Android APK from the latest GitHub release"></a>
</p>

<p align="center"><sub>If the button finds nothing, only prereleases are published so far. See the <a href="https://github.com/lekhanpro/shakti/releases">Releases page</a>.<br>
Testing builds are debug-signed and built without a hosted backend. Local SOS and carrier SMS work in them, but cloud alerts, the guardian tracker and AI need a configured backend. Production signing and Play distribution are separate steps.</sub></p>

<p align="center">
  <a href="#whats-new-in-200">What's new</a> ·
  <a href="#features">Features</a> ·
  <a href="#how-an-sos-works">How an SOS works</a> ·
  <a href="#how-shakti-compares">Compare</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#privacy-and-security">Privacy</a> ·
  <a href="#contributing">Contributing</a>
</p>

<p align="center">
  <img src="docs/assets/shakti-overview.svg" width="100%" alt="Shakti product illustration: a phone connected to its trusted guardian circle. Not a screenshot or live incident.">
</p>

## Why Shakti

When someone is in danger they may have only a moment to act. Their guardian may not have any app installed. Their phone may have a cellular signal but no mobile data.

Shakti is designed for those conditions. Raising an SOS saves the incident on the phone first. Carrier SMS, cloud alerts, audio evidence and the siren are then each attempted on their own, so a slow or failed internet request never holds up the SMS. Guardians open a private tracker link in any browser, with no app to install and no account to create.

- **Source available.** The code is public and can be reviewed. A license has not been chosen yet (see [License](#license)).
- **Offline first.** The countdown, local storage and carrier SMS run without mobile data.
- **Zero install for guardians.** A token-scoped link opens the tracker in a browser.
- **Built for coercion.** A duress PIN opens a decoy notes screen and silently raises an SOS.
- **Your evidence stays local.** Audio is encrypted with AES-256-GCM on the device.
- **No account needed for core SOS.** A background anonymous session is created only for optional cloud and AI features.

> [!IMPORTANT]
> **Development status.** Shakti is alpha software built as an academic community project. Its reliability on physical devices, hosted integrations, signed release readiness and Play distribution each still need their own evidence. Shakti does not replace emergency services. In danger, call **112**. [Read the implementation audit](docs/implementation-audit.md).

## What's new in 2.0.0

*Released 2026-12-09. Full details are in the [changelog](CHANGELOG.md).*

| | Feature | What it does |
| --- | --- | --- |
| 🚕 | **Ride Safe** | Log a cab, auto, bike taxi or bus: plate, driver and destination. Shakti checks and formats Indian plates, both state series (`KA 01 AB 1234`) and Bharat series (`22 BH 1234 AA`). It then texts your trusted circle with your location. It can also start Walk With Me for the trip's ETA. An unusual plate still goes through, because a partial plate is better than none. |
| ✅ | **"I'm safe" check-in** | One tap sends a calm SMS check-in, with your location, to your circle. |
| 🩺 | **Medical ID** | Record your blood group, allergies, medical notes and emergency contacts. You can let responders open it from the lock screen. That option is **off by default** and hidden in stealth mode. |
| 📘 | **Offline Safety Guides** | Guidance that works offline for rides, walking at night, public transport, being followed, and online harassment (with a pointer to the [cybercrime.gov.in](https://cybercrime.gov.in) portal). They also cover your rights when reporting, including Zero FIR. This is general information, not legal advice. |
| 🫧 | **Liquid-glass design system** | Every button has a spring press animation and haptics. Reduced-motion and high-contrast fallbacks are included. Emergency controls stay solid and legible. |
| 🌐 | **Redesigned website** | A new landing page for the project site and guardian tracker. |

## Features

### Raise an alert

| Feature | Details |
| --- | --- |
| **SOS button and countdown** | A large SOS control with a 5-second default countdown, haptics and swipe-to-cancel |
| **Alternate triggers** | Triple power-button press, filtered shake and a fuzzy-matched voice phrase. Each is optional and behaves differently across devices |
| **Duress PIN** | Entering a decoy PIN opens a harmless notes screen and silently raises an SOS, skipping the countdown |
| **Walk With Me** | Set an escort timer with check-ins. If it runs out without your PIN, an SOS is raised. Prompts you when you arrive at a saved safe place |
| **Ride Safe** *(new)* | Send your vehicle plate, driver and destination to your circle before the trip begins |

### Reach your people

| Feature | Details |
| --- | --- |
| **Carrier SMS** | Alerts go to your enabled trusted contacts and use the last known location. SMS never waits for the network |
| **Guardian tracker** | Guardians open a private link in a browser to see the latest trail, battery, status and time of the last update |
| **Cloud alerts** | Optional Telegram alerts sent through Supabase Edge Functions, once configured |
| **Check-in** *(new)* | One-tap "I'm safe" SMS with your location |
| **Trusted contacts** | Manage guardians and choose who gets alerts |
| **Helpline dial** | One-tap calls to 112, 181 and 1091 from inside the app |

### Deter and de-escalate

| Feature | Details |
| --- | --- |
| **Fake call** | An incoming-call screen with presets and a delay |
| **Siren and strobe** | A loud alarm and torch strobe, subject to device volume policy and hardware |

### Record and report

| Feature | Details |
| --- | --- |
| **Encrypted audio evidence** | Optional 60-second recording during an SOS, encrypted with AES-256-GCM, with playback and export from the vault |
| **Incident history** | Resolving an incident requires your PIN. Every incident is kept locally |
| **FIR draft** | A draft written with AI help or from an offline template, which you review and export as a PDF. It is **not** an official submission |
| **AI Guard** | Safety chat through a server-side AI provider, with offline tips and a distress banner. Not clinical or legal advice |
| **Safety Guides** *(new)* | Offline reading on rides, night walking, transport, being followed, online harassment and your rights when reporting |

### Plan and protect

| Feature | Details |
| --- | --- |
| **Safety map** | Nearby police, hospitals, pharmacies (with a 24/7 filter) and other havens from OpenStreetMap, with one-tap dialling |
| **Scored routes** | Alternative walking routes with scores. A score is guidance, **not** a guarantee of safety |
| **Medical ID** *(new)* | Blood group, allergies, notes and emergency contacts, with lock-screen access only if you opt in |
| **Lock and privacy** | PIN (PBKDF2-SHA256) and biometrics, auto-lock, and blocked screenshots and backups |
| **Accessible by default** | 48 dp minimum tap targets, semantic labels, readable at 200% text size, reduced motion, and light, dark or system appearance |

## How an SOS works

1. A trigger starts the countdown. The duress PIN skips it silently.
2. Shakti saves the incident on the phone.
3. SMS, configured cloud alerts and optional audio and siren then run as **independent channels**. One failing does not block the others.
4. Location breadcrumbs are saved locally and queued for upload. The guardian tracker refreshes whenever new data arrives.
5. Resolving the incident with your PIN updates it and attempts a follow-up "I'm safe" message.

<p align="center">
  <img src="docs/assets/sos-flow.gif" width="720" alt="Animated explanatory diagram: an SOS trigger leads to a local save, then independent SMS and cloud branches. SMS needs cellular service; cloud needs internet. No alerts are sent.">
</p>

<p align="center"><sub>Explanatory motion graphic. It shows no real alert, recipient, location or delivery result.</sub></p>

### Works without mobile data

| Works on the device or over cellular service | Needs internet when requested |
| --- | --- |
| Contacts, settings, countdown, incident storage, PIN and decoy screens | Cloud alert dispatch and remote tracker updates |
| Carrier SMS, given a SIM, the SMS permission, cellular service and a suitable plan | AI-generated responses |
| Audio recording and encryption, and the siren and strobe, given the permissions and hardware | Fresh map tiles, routing, geocoding and nearby-place requests |
| GPS and local breadcrumbs, given location permission and a usable fix | Uploading queued incidents and breadcrumbs |
| Safety Guides, Medical ID, previously cached places and the offline FIR template | Guardian access to the hosted tracker |

> [!WARNING]
> **Handing an SMS to the carrier does not confirm delivery.** An acknowledgment from the backend also does not show that a guardian has seen an alert. Test with informed contacts, and confirm receipt independently.

## How Shakti compares

The other products below are grouped by well-known public descriptions. **This table is not the result of hands-on testing.** Features change, and many differ by region or plan. "Varies" means we are not confident of a single answer.

| | **Shakti** | bSafe | Life360 | Noonlight | Google Personal Safety | 112 India (govt.) |
| --- | --- | --- | --- | --- | --- | --- |
| Primary focus | Trusted circle and offline SOS | Personal safety alarm | Family location sharing | Professional dispatch | Emergency features on Android | Official emergency response |
| Public source code | ✅ Source available (license pending) | ❌ | ❌ | ❌ | ❌ | ❌ |
| SOS SMS that does not wait for mobile data | ✅ Carrier SMS sent independently | Varies | Varies | Varies | Varies | Varies |
| Guardians need no app or account | ✅ Browser link | Varies | ❌ App needed | n/a (dispatch) | Varies | n/a |
| Duress PIN with a decoy screen | ✅ | Varies | ❌ | ❌ | ❌ | Varies |
| Evidence encrypted on the device | ✅ AES-256-GCM audio | Varies | ❌ | ❌ | Varies | Varies |
| Core SOS without creating an account | ✅ | Varies | ❌ | ❌ | Varies | Varies |
| Ride logging with plate | ✅ Indian plate formats | Varies | Varies | Varies | Varies | Varies |
| Connects to official emergency services | ❌ One-tap dial to 112 | Varies | Varies | ✅ | Varies | ✅ |
| Platform | Android | Android, iOS | Android, iOS | Android, iOS | Android (Pixel and others) | Android, iOS |

<sub>Based on high-level public descriptions as of 2026-12-09. Product names belong to their owners, and no affiliation is implied. If a cell is wrong, please <a href="https://github.com/lekhanpro/shakti/issues">open an issue</a> with a source.</sub>

## Quick start

**Toolchain:** Flutter **3.47.5** with its bundled Dart (`^3.13.4`), Android SDK with JDK **21** (min SDK 24), Node.js **22**, Deno **2**, and the Supabase CLI (Docker for a local database).

### Android app

```bash
git clone https://github.com/lekhanpro/shakti.git
cd shakti/app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run
```

Complete onboarding, set a PIN, add **consenting** test contacts, and grant the permissions the features you test need. An emulator is fine for UI work, but it cannot prove carrier SMS delivery or power-key behaviour.

> [!TIP]
> **Windows:** if your user-profile path contains a space, Flutter's default pub cache can fail. Point `PUB_CACHE` at a directory without spaces before running Flutter or Dart commands, for example `$env:PUB_CACHE = 'C:\pub-cache'` in PowerShell or `export PUB_CACHE="C:\\pub-cache"` in Git Bash.

### Website and guardian tracker

```bash
cd web
npm ci
cp .env.example .env.local   # PowerShell: Copy-Item .env.example .env.local
npm run dev
```

Open `http://localhost:3000`. The page at `/track/demo` uses synthetic data.

### Backend (Supabase)

Apply the migrations in [`supabase/migrations`](supabase/migrations) and deploy the Edge Functions in [`supabase/functions`](supabase/functions) (`emergency-dispatch`, `track`, `guardian-invite`, `ai-guard`). Enable anonymous sign-ins and set provider secrets **on the server only**. Then connect the app:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY \
  --dart-define=TRACK_BASE_URL=https://YOUR_TRACKER_HOST
```

The phone, the functions and the website must all use the same Supabase project. Never put service-role, AI, Telegram or signing credentials in client code. For a release build, use `flutter build apk --release` with the same `--dart-define` values.

Full instructions: the [development guide](docs/development-guide.md), [AI provider setup](docs/ai-setup.md), and [Android testing and release](docs/android-testing-release.md).

## Architecture

```mermaid
flowchart TD
    subgraph Phone["Android phone (Flutter)"]
        UI["Features: SOS, Walk With Me, Ride Safe, Map, Guard, Settings"]
        DI["core/di/providers.dart (Riverpod)"]
        D["domain: pure Dart engines and entities"]
        DATA["data: Drift DB, platform services, Kotlin guard service"]
        UI --> DI --> D
        DI --> DATA
    end
    DATA -->|"carrier SMS (no internet needed)"| SMS["Trusted contacts' phones"]
    DATA -->|"durable sync queue"| SB["Supabase: Postgres + RLS, Edge Functions"]
    SB -->|"token-scoped RPC + Realtime"| TR["Guardian browser tracker (Next.js)"]
    SB -->|"server-side secrets"| EXT["Telegram alerts, AI provider"]
    DATA -->|"when online"| OSM["OpenStreetMap: tiles, Overpass, OSRM, Nominatim"]
```

| Layer | Stack | Responsibility |
| --- | --- | --- |
| Android app | Flutter, Riverpod 3, Drift, Kotlin | Local state, SOS orchestration, triggers, contacts, maps and evidence. `lib/domain` is pure Dart, and plugins live only in `lib/data` |
| Backend | Supabase Postgres/Auth with RLS, Deno Edge Functions | Incident data owned by each user, invitations, token-scoped tracker reads, AI and cloud dispatch |
| Website | Next.js, React, TypeScript, Three.js, Leaflet | Product story, interactive demos and the guardian tracker at `/track/<token>` |
| Delivery | GitHub Actions | Analysis, tests, coverage gate, native tests, migration and RLS checks, builds and gated releases |

The tracker reads through a token-scoped RPC. Realtime sends empty invalidation signals that trigger a fresh, token-checked read, with 10-second polling as a fallback. Anonymous clients get no direct grants on the incident tables.

<details>
<summary><strong>Repository map</strong></summary>

| Path | Contents |
| --- | --- |
| [`app/`](app/) | Flutter app, Android integration and tests |
| [`supabase/`](supabase/) | Migrations, Edge Functions and SQL assertions |
| [`web/`](web/) | Product website and guardian tracker |
| [`brand/`](brand/) | Identity kit: logos, icons, store and social artwork |
| [`docs/`](docs/) | Specification, plan, audit, QA, release and review documents |
| [`.github/workflows/`](.github/workflows/) | CI and release workflows |

</details>

### Verification

| CI check | What it establishes |
| --- | --- |
| Flutter analyze, tests and coverage gate | App behaviour in automated tests, with domain and data line coverage of at least 80% |
| Android debug APK, permission audit and Kotlin tests | The app compiles, its packaged permissions are as expected, and native detectors pass their unit tests |
| Deno check and test | Edge Function validation and handler behaviour |
| Fresh migrations and RLS assertions | Schema and access control on a disposable database |
| Web typecheck, test, build and Chromium smoke | Website build, mobile layout, reduced motion and WebGL fallback |

Passing CI does **not** certify real SMS receipt, behaviour with the screen locked, OEM power management or battery use. Those checks are in the [hardware QA checklist](docs/qa-checklist.md).

## Privacy and security

- **Local first.** Contacts, settings, incidents and evidence live on the device in a Drift database and in secure storage.
- **PIN** hashed with PBKDF2-HMAC-SHA256 (100,000 iterations, per-PIN salt) in a background isolate.
- **Evidence** encrypted with AES-256-GCM, and its key is held in platform secure storage.
- **Screenshots and backups** are restricted on Android.
- **Backend:** tables with RLS enabled, JWT validation, incident ownership checks and per-user rate limits.
- **Tracker links** use random 24-character tokens and a restricted projection of the incident, so guardians never get raw table access.
- **Secrets stay on the server.** AI, Telegram and FCM credentials stay there, and the APK holds only public Supabase configuration.
- **External services:** map, routing and AI requests go to third-party providers when you use those features.

**Treat a guardian link as sensitive.** Anyone with the token can see the incident projection while the token is valid. These controls describe the implementation and are **not** an independent security audit. To report a vulnerability, follow [SECURITY.md](SECURITY.md).

## Roadmap

- [x] Local SOS with independent SMS, cloud, audio and siren channels
- [x] Browser guardian tracker with token-scoped access
- [x] Duress PIN and decoy screen, encrypted evidence vault
- [x] Ride Safe, check-in, Medical ID and offline Safety Guides (2.0.0)
- [ ] Field trials on physical devices: SMS receipt, locked-screen triggers, OEM power management, battery
- [ ] Production-signed release and a Play Store alpha
- [ ] Choose and publish a project license
- [ ] Indian language localisation
- [ ] Independent security review

Progress is tracked in [issues](https://github.com/lekhanpro/shakti/issues). The academic review checkpoints are recorded in [docs/review-milestones.md](docs/review-milestones.md).

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md) first. The ground rules:

- **The SOS path never waits on the network before the SMS is handed off.**
- `lib/domain/**` stays pure Dart. Plugins are imported only in `lib/data/**` and `lib/bootstrap.dart`. Features get their dependencies through `lib/core/di/providers.dart`.
- Styling comes from `lib/core/theme/tokens.dart`. Keep 48 dp tap targets and semantics labels, and respect reduced motion.
- `flutter analyze` must report no issues, and tests must pass.
- Send test alerts **only** to informed contacts. Never commit real phone numbers, locations, guardian links, audio or signing keys.

Project conventions are in [CLAUDE.md](CLAUDE.md), and the design system is in [DESIGN.md](DESIGN.md).

## Helplines (India)

| Number | Service |
| --- | --- |
| **112** | National emergency number |
| **181** | Women helpline |
| **1091** | Women police helpline |
| **1098** | Childline |

Shakti is not an emergency service and does not contact these services for you. If you are in danger, call **112**.

## License

**No license has been chosen for this repository yet.** The source is public so that people can review it, but that alone does not grant permission to reuse, modify or redistribute it. Until a `LICENSE` file is added, please contact the maintainers before any reuse. Bundled fonts (SIL Open Font License), three.js textures (MIT) and other third-party components keep their own licenses. Brand artwork terms are in [brand/LICENSE.md](brand/LICENSE.md).

## Acknowledgements

- Built by **Lekhan · Manas · Vikat · Hemanth**, Don Bosco Institute of Technology, Bengaluru, as a VTU community project (1BCP308).
- Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. Routing by OSRM, places by Overpass, geocoding by Nominatim.
- Built with [Flutter](https://flutter.dev), [Riverpod](https://riverpod.dev), [Drift](https://drift.simonbinder.eu), [Supabase](https://supabase.com), [Next.js](https://nextjs.org) and [three.js](https://threejs.org).
- Fonts: Manrope and Inter in the app, Poppins and Nunito in the brand kit, all under the SIL Open Font License.

<p align="center"><sub>Shakti supports your own judgement and the people you trust. It does not guarantee safety.</sub></p>
