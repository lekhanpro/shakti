<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="brand/v3/lockup-horizontal-dark.svg">
    <img src="brand/v3/lockup-horizontal-light.svg" width="340" alt="Shakti logo: two hands drawing one S, with a small spark beside it, next to the word shakti">
  </picture>
</p>

<h3 align="center">Your strength. Your circle.</h3>

<p align="center">
  Shakti is a free, open-source Android app that sends your SOS by text message to the people you trust, no internet needed.
</p>

<p align="center">
  <a href="https://github.com/lekhanpro/shakti/actions/workflows/ci.yml"><img src="https://github.com/lekhanpro/shakti/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI status on the main branch"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache_2.0-blue" alt="Apache License 2.0"></a>
  <a href="https://github.com/lekhanpro/shakti/releases/latest"><img src="https://img.shields.io/github/v/release/lekhanpro/shakti?label=latest%20release" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/3.0-in_testing-7445DB" alt="Shakti 3.0 is in testing">
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&amp;logoColor=white" alt="Android 7.0 and later">
</p>

<p align="center">
  <a href="#screenshots">Screenshots</a> ·
  <a href="#features">Features</a> ·
  <a href="#honest-limits">Honest limits</a> ·
  <a href="#backed-by-research">Research</a> ·
  <a href="#build-it">Build it</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#contributing">Contributing</a>
</p>

<p align="center">
  <img src="docs/assets/shakti-v3-hero.png" width="100%" alt="Three Shakti screens on a plum background: saved places on the map, the home screen with the SOS orb, and an active SOS showing that Android accepted the SMS while delivery is unconfirmed.">
</p>

> [!IMPORTANT]
> **Shakti 3.0 is in testing.** The latest published release is 2.1.0. Everything below describes Shakti 3.0, which still needs testing on real phones. Shakti is not an emergency service. If you are in danger, call **112**.

## Why Shakti

Most women who seek help turn first to family and friends, not to the police ([research](#backed-by-research)). A phone may have signal but no mobile data. There may be only a few seconds to act.

So Shakti puts your own people first. An SOS is saved on the phone, then sent as an ordinary text message to your trusted contacts. Internet features (cloud alerts, the browser tracker, AI) run alongside it and never hold it up. Guardians need no app and no account.

## Screenshots

<p align="center"><sub>Real screens rendered from the app's widget tests, with made-up people and placeholder numbers. They are not photos of a real incident.</sub></p>

<table>
  <tr>
    <td><img src="docs/assets/screenshots/v3/home-light.png" alt="Home: the SOS orb, status chips, quick actions and the glass dock" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/sos-countdown-dark.png" alt="SOS countdown at 3 seconds, with swipe to cancel" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/sos-active-light.png" alt="Active SOS: each channel listed; Android accepted SMS for 3 contacts, delivery unconfirmed" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/map-light.png" alt="Map: find a place nearby, filters, and your saved places with Route and Share ETA" width="200"></td>
  </tr>
  <tr>
    <td><img src="docs/assets/screenshots/v3/check-on-me.png" alt="Check on me: a daily and a one-off check-in" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/danger-consent.png" alt="Danger listener: the consent card that explains what it does before it can be turned on" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/danger-test.png" alt="Danger listener test mode with a live microphone level meter" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/safe-home.png" alt="Safe Home asking for the PIN" width="200"></td>
  </tr>
  <tr>
    <td><img src="docs/assets/screenshots/v3/ride-safe.png" alt="Ride safe: vehicle type, a checked number plate, driver and destination" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/tools-light.png" alt="The Tools sheet with every tool that is not a tab" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/settings-dark.png" alt="Settings in dark mode: name, appearance and your safety network" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/home-dark.png" alt="Home in dark mode" width="200"></td>
  </tr>
</table>

<details>
<summary><strong>More screens (light and dark)</strong></summary>

<table>
  <tr>
    <td><img src="docs/assets/screenshots/v3/sos-countdown-light.png" alt="SOS countdown, light" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/sos-active-dark.png" alt="Active SOS, dark" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/map-dark.png" alt="Map, dark" width="200"></td>
  </tr>
  <tr>
    <td><img src="docs/assets/screenshots/v3/tools-dark.png" alt="Tools sheet, dark" width="200"></td>
    <td><img src="docs/assets/screenshots/v3/settings-light.png" alt="Settings, light" width="200"></td>
    <td></td>
  </tr>
</table>

The map basemap is a native view that widget tests cannot draw, so the map shots show the app's controls over a blank map. To regenerate the screenshots, see [`app/test/_preview/screenshots_test.dart`](app/test/_preview/screenshots_test.dart) and [`docs/assets/screenshots/frame.mjs`](docs/assets/screenshots/frame.mjs).

</details>

## Features

### Emergency

- **SOS with a countdown.** Tap the orb, then you have 5 seconds (you can change this) to swipe or tap Cancel.
- **Other triggers.** Press the power button three times, shake the phone, or say a phrase. Each one is optional, and how well it works depends on the phone.
- **Text messages to your circle.** Up to five trusted contacts, with your last known location. The SMS never waits for the internet. A failed SMS can be retried from the SOS screen.
- **Independent channels.** Saving, SMS, location, cloud alerts, audio evidence, siren and live tracking are each tried on their own. One failing does not block the others.
- **Duress PIN.** Entering it opens a harmless notes screen and quietly raises an SOS.
- **One-tap helplines.** 112, 181, 1091 and 1098 ([see the note](#helplines-india)).

### Everyday safety

- **Walk with me.** A check-in timer for a walk. If you don't check in with your PIN, the SOS countdown starts. If Android closes Shakti, the timer resumes when you reopen it, and a deadline missed within the last 30 minutes then starts the countdown.
- **Check on me** *(3.0)*. One-off or daily check-ins. Shakti asks "Are you safe?" and you confirm with your PIN. If the grace time passes while Shakti is running (or you reopen it within 30 minutes), the normal SOS countdown starts. An older miss is recorded, not raised.
- **Ride safe.** Text the vehicle plate (Indian formats are checked), driver and destination to your circle before you get in.
- **Map and saved places** *(3.0)*. Police, hospitals, 24/7 pharmacies and shelters nearby. Home, College and Work have a walking route and a one-tap Share ETA text.
- **Offline safety pack** *(3.0)*. Save nearby places within 5, 10 or 15 km for when you have no data. Map tiles are not saved.
- **"Where are you?" reply** *(3.0)*. Text your current location to one chosen contact. You start it; Shakti never reads your messages.
- **"I'm safe", fake call, siren and strobe.** Quick ways to check in, leave a situation or draw attention.

### Private and discreet

- **Safe Home.** A private journal for documenting abuse, encrypted (AES-256-GCM) and hash-chained, with a safety plan, a rights guide and a PDF export. It is hidden by default, asks for the PIN every time and has a quick exit.
- **Neutral wording.** Check-in and ride texts can use plain wording, because Shakti's texts also appear in the phone's Messages app.
- **Local first.** Contacts, incidents and evidence stay on the phone. PIN, biometrics, auto-lock, and screenshots blocked by default.
- **Medical ID.** Blood group and allergies. It can go in the SOS text (off by default) or open from the lock screen (off by default).

### Smart and on-device

- **Danger listener** *(3.0, opt-in)*. On-device models listen for distress phrases (English, plus a few Hindi phrases such as "bachao") and for sounds like screaming or breaking glass. A detection only **starts the cancellable SOS countdown**. It runs only while Shakti is open or Walk with me is running. No audio leaves the phone and nothing is recorded while it listens. A test mode shows a live meter and never starts an SOS.
- **AI Guard.** An optional safety chat through a server-side AI provider, with offline tips when no backend is set up. It is not legal or medical advice.
- **FIR draft.** A first-information-report draft, written with AI or from an offline template, that you review and export as a PDF. It is not an official filing.

### Open

- **Apache-2.0** source code: app, backend and website.
- **No account needed** for SOS. An anonymous session is created only for optional cloud and AI features.
- **Guardian tracker** in any browser through a private link. No app to install.
- **Accessible.** 48 dp tap targets, screen-reader labels, text up to 200%, reduced motion, and light or dark appearance.

## Honest limits

> [!WARNING]
> Read these before you rely on Shakti.

- **Handing an SMS to Android is not delivery.** "Android accepted SMS" means the phone took the message. It needs a SIM, signal, the SMS permission and an SMS-capable plan. Shakti cannot confirm that anyone received or read it. Test with contacts who know, and confirm receipt yourself.
- **No guarantee.** Shakti cannot guarantee your safety, contact emergency services for you, or make anyone respond. In danger, call **112**.
- **"No internet needed" means no mobile data.** Carrier SMS still needs cellular service.
- **The danger listener will make mistakes.** TV, games, festivals and loud places can cause false alarms, which is why a detection only starts a countdown you can cancel. It can also miss real danger. Real-world false-alarm rates are not yet measured, and the Hindi phrases are matched by an English model. It works only while Shakti is open or Walk with me is running, and it uses extra battery.
- **3.0 needs device testing.** Check on me, the danger listener, saved places, the offline pack and the other 3.0 features pass automated tests, but not yet field tests on real phones. Locked-screen behaviour, battery-saver modes and the power-button and shake triggers vary between phone makers.
- **Check-ins and Walk with me need Shakti running.** If Android or a battery saver closes Shakti, a missed check-in only starts the countdown when the app is running again, and a miss older than 30 minutes is recorded instead of raising a late SOS.
- **Not audited.** The security controls below describe the code. They are not an independent security audit.

## Backed by research

The 3.0 design follows a literature survey written for this project: [**Women's safety: a literature survey**](docs/research/report/Shakti_Women_Safety_Literature_Survey_2026-12-11.pdf) (PDF, December 2026; LaTeX source in [`docs/research/report`](docs/research/report)). Some findings:

1. **The problem is large and mostly hidden.** In NFHS-5 (2019–21), about 29% of ever-married women aged 18–49 reported ever experiencing spousal physical or sexual violence. Only 14.2% of women facing such violence sought any help.
2. **People turn to family first.** About 95% of those who sought help turned to family, not to the police or health services. That is why Shakti alerts your own circle first and keeps 112 and 181 one tap away.
3. **Safety apps are rarely tested.** Peer-reviewed evaluations are few and mostly qualitative. They show that people feel safer, not that victimisation goes down.
4. **Safety tools can be turned against women.** Location sharing and "safety" apps are also used for intimate-partner surveillance. Shakti responds with a duress PIN, a hidden Safe Home, neutral texts and data kept on the phone.
5. **Automatic detection has a false-alarm problem.** Small sound models now run on phones, but real-world false-alarm rates are largely unmeasured, and, as fall detectors have shown, lab accuracy can drop sharply in real use. So any automatic trigger in Shakti only starts a cancellable countdown and never calls 112 by itself.

## Helplines (India)

| Number | Service |
| --- | --- |
| **112** | National emergency number (ERSS) |
| **181** | Women helpline |
| **1091** | Women police helpline |
| **1098** | Child helpline |

The app's one-tap list uses these four numbers. **About 1091:** the National Commission for Women lists 112, 181 and 1098, but not 1091. Women's police helpline numbers vary by state (Himachal Pradesh, for example, uses 1090). Check your state's number. Shakti dials the number you tap; it does not contact any service for you.

## Build it

**Toolchain:** Flutter **3.47.5** with its bundled Dart (`^3.13`), the Android SDK with JDK **21** (min SDK 24), Node.js **22**, Deno **2**, and the Supabase CLI (with Docker for a local database).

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

Finish onboarding, set a PIN, add test contacts **who have agreed to it**, and grant the permissions the features need. An emulator is fine for UI work. It cannot prove carrier SMS delivery or power-button behaviour.

> [!TIP]
> **Windows:** if your user-profile path contains a space, Flutter's default pub cache can fail. Point `PUB_CACHE` at a folder without spaces before running Flutter or Dart, for example `$env:PUB_CACHE = 'C:\pub-cache'` in PowerShell or `export PUB_CACHE="C:\\pub-cache"` in Git Bash.

### Backend (Supabase, optional)

Local SOS and SMS work without a backend. For cloud alerts, the guardian tracker and AI, apply the migrations in [`supabase/migrations`](supabase/migrations) and deploy the Edge Functions in [`supabase/functions`](supabase/functions) (`emergency-dispatch`, `track`, `guardian-invite`, `ai-guard`). Enable anonymous sign-ins and set provider secrets **on the server only**. Then connect the app:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY \
  --dart-define=TRACK_BASE_URL=https://YOUR_TRACKER_HOST
```

For a release build, use `flutter build apk --release` with the same `--dart-define` values. Never put service-role, AI, Telegram or signing keys in client code.

### Website and guardian tracker

```bash
cd web
npm ci
cp .env.example .env.local   # PowerShell: Copy-Item .env.example .env.local
npm run dev
```

Open `http://localhost:3000`. The page at `/track/demo` uses made-up data.

More detail: [development guide](docs/development-guide.md), [AI provider setup](docs/ai-setup.md), [Android testing and release](docs/android-testing-release.md).

## Architecture

```mermaid
flowchart TD
    subgraph Phone["Android phone (Flutter)"]
        UI["Features: SOS, Check on me, Walk with me, Ride safe, Map, Safe Home, Danger listener, Guardian"]
        DI["core/di/providers.dart (Riverpod)"]
        D["domain: pure Dart engines and entities"]
        DATA["data: Drift DB, platform services, on-device models, Kotlin guard service"]
        UI --> DI --> D
        DI --> DATA
    end
    DATA -->|"carrier SMS (no mobile data needed)"| SMS["Trusted contacts' phones"]
    DATA -->|"durable sync queue"| SB["Supabase: Postgres + RLS, Edge Functions"]
    SB -->|"token-scoped RPC + Realtime"| TR["Guardian browser tracker (Next.js)"]
    SB -->|"server-side secrets"| EXT["Telegram alerts, AI provider"]
    DATA -->|"when online"| OSM["OpenFreeMap tiles, Photon search, OSRM routing, Overpass places, Nominatim"]
```

| Layer | Stack | What it does |
| --- | --- | --- |
| Android app | Flutter, Riverpod 3, Drift, MapLibre, sherpa-onnx, Kotlin | Local state, the SOS flow, triggers, contacts, maps, evidence and on-device detection. `lib/domain` is pure Dart; plugins live only in `lib/data` and `lib/bootstrap.dart` |
| Backend | Supabase Postgres and Auth with RLS, Deno Edge Functions | Per-user incident data, invitations, token-scoped tracker reads, AI and cloud dispatch |
| Website | Next.js, React, TypeScript, three.js | Project site and the guardian tracker at `/track/<token>` |
| Delivery | GitHub Actions | Analysis, tests, coverage gate, Kotlin tests, migration and RLS checks, builds and gated releases |

Passing CI does **not** prove real SMS receipt, locked-screen behaviour, phone-maker power management or battery use. Those are in the [hardware QA checklist](docs/qa-checklist.md).

<details>
<summary><strong>Repository map</strong></summary>

| Path | Contents |
| --- | --- |
| [`app/`](app/) | Flutter app, Android integration and tests |
| [`supabase/`](supabase/) | Migrations, Edge Functions and SQL assertions |
| [`web/`](web/) | Project website and guardian tracker |
| [`brand/v3/`](brand/v3/) | Identity kit: logo, icons, store and social artwork |
| [`docs/`](docs/) | Specification, plan, audit, QA, release and research documents |
| [`.github/workflows/`](.github/workflows/) | CI and release workflows |

</details>

## Privacy

- **On the phone first.** Contacts, settings, incidents, evidence and the Safe Home journal live on the device (Drift database and secure storage).
- **PIN** hashed with PBKDF2-HMAC-SHA256 (100,000 iterations, per-PIN salt).
- **Evidence and Safe Home** encrypted with AES-256-GCM; keys stay in Android secure storage.
- **Danger listener** runs on the phone. No audio is uploaded or saved while it listens.
- **Screenshots and backups** are blocked on Android by default.
- **Backend:** row-level security, JWT checks, ownership checks and per-user rate limits. Tracker links use random 24-character tokens and show only a limited view of the incident. Treat a tracker link as sensitive.
- **Secrets stay on the server.** The APK holds only public Supabase configuration.
- **Third parties:** map, search, routing and AI requests go to outside providers when you use those features.

To report a vulnerability, follow [SECURITY.md](SECURITY.md).

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md) first. The ground rules:

- **The SOS path never waits for the network before the SMS is handed off.**
- `lib/domain/**` stays pure Dart. Plugins are imported only in `lib/data/**` and `lib/bootstrap.dart`. Features get dependencies through `lib/core/di/providers.dart`.
- Styling comes from `lib/core/theme/tokens.dart`. Keep 48 dp tap targets and screen-reader labels, and respect reduced motion.
- `flutter analyze` reports no issues and the tests pass.
- Send test alerts **only** to contacts who know. Never commit real phone numbers, locations, tracker links, audio or signing keys.

Project conventions are in [CLAUDE.md](CLAUDE.md), and the design system is in [DESIGN.md](DESIGN.md).

## Licence

Shakti's source code is licensed under the [Apache License 2.0](LICENSE). Third-party parts keep their own licences, and the brand artwork terms are in [brand/LICENSE.md](brand/LICENSE.md).

## Credits

- Built by **Lekhan · Manas · Vikat · Hemanth**, Don Bosco Institute of Technology, Bengaluru, as a VTU community project (1BCP308).
- **Fonts:** Google Sans Flex and Nunito, under the SIL Open Font License 1.1. "Google Sans Flex" is a Google trademark; Shakti uses the font, not the name.
- **On-device models:** the sherpa-onnx keyword-spotting Zipformer and CED-Tiny audio tagger, both Apache-2.0, run with [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) (Apache-2.0). See [`app/assets/models/NOTICE`](app/assets/models/NOTICE).
- **Glass:** [liquid_glass_renderer](https://pub.dev/packages/liquid_glass_renderer) (Apache-2.0). The website's hero shader is adapted from ThreeUI's Community "Liquid Form" shader (MIT); see [`web/THIRD_PARTY_NOTICES.md`](web/THIRD_PARTY_NOTICES.md).
- **Maps:** map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. Tiles by OpenFreeMap (OpenMapTiles schema), search by Photon (komoot), routing by OSRM (FOSSGIS), places by Overpass, reverse geocoding by Nominatim.
- Built with [Flutter](https://flutter.dev), [Riverpod](https://riverpod.dev), [Drift](https://drift.simonbinder.eu), [MapLibre](https://maplibre.org), [Supabase](https://supabase.com), [Next.js](https://nextjs.org) and [three.js](https://threejs.org).

<p align="center"><sub>Shakti supports your own judgement and the people you trust. It does not guarantee safety.</sub></p>
