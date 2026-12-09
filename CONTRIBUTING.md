# Contributing to Shakti

Thank you for helping. Shakti is a personal-safety app. A bug here can mean an alert that never leaves the phone, so we put reliability and honesty ahead of speed.

Please read the [Code of Conduct](CODE_OF_CONDUCT.md) before taking part.

> **Licensing note:** the repository has no license yet (see the [README](README.md#license)). By opening a pull request, you agree that your contribution may be distributed under whatever license the maintainers adopt for the project.

## Before you start

- Read the [design specification](docs/specs/2026-09-29-shakti-design.md), the [implementation plan](docs/plans/2026-09-29-shakti-implementation-plan.md) and the [development guide](docs/development-guide.md).
- For anything bigger than a small fix, open an issue first so we can agree on the approach.
- **Never put sensitive data in issues, commits, screenshots or logs.** That includes real phone numbers, guardian or tracker links, precise locations, audio recordings, API keys and signing keys.

## Setting up

Follow [Quick start](README.md#quick-start). In short, from `app/`:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

On Windows, if your user-profile path contains a space, set `PUB_CACHE` to a directory without spaces before running Flutter or Dart commands.

## Ground rules for code

These come from [CLAUDE.md](CLAUDE.md) and are checked in review:

1. **The SOS path never waits on the network before the SMS is handed off.** Each alert channel (local save, SMS, cloud, audio, siren) succeeds or fails on its own.
2. `app/lib/domain/**` is pure Dart, with no Flutter or plugin imports.
3. Plugins are imported only in `app/lib/data/**` and `app/lib/bootstrap.dart`.
4. Features get their dependencies only through `app/lib/core/di/providers.dart`.
5. Use Riverpod 3 `Notifier`/`AsyncNotifier`, written by hand, with no code generation.
6. Styling comes from `app/lib/core/theme/tokens.dart` only. Keep tap targets at least 48 dp, add semantics labels, and respect `ShaktiMotion.reduced(context)`.
7. The helplines shown in the app are 112, 181, 1091 and 1098. Do not add or change numbers without a verified official source.
8. Status text must tell the truth. "SMS handed to the carrier" is not "delivered", and a route score is not a safety guarantee.

## Checks before you open a pull request

| Area | Commands (run from the folder shown) |
| --- | --- |
| App (`app/`) | `flutter analyze` (no issues), `flutter test --coverage` (domain and data coverage of at least 80%) |
| Edge Functions (`supabase/functions/`) | `deno task check`, `deno task test` |
| Website (`web/`) | `npm run typecheck`, `npm test`, `npm run build` |

CI runs all of these, plus the Android build and the migration and RLS checks.

If your change affects SMS, triggers, location, audio or anything else that touches hardware, describe what you tested **on a real device**: the model, Android version and result. Also list what you could not test. The [QA checklist](docs/qa-checklist.md) can help.

## Commits and pull requests

- Use [Conventional Commits](https://www.conventionalcommits.org/), for example `feat(escort): ...`, `fix(panic): ...` or `docs: ...`.
- Keep each pull request focused, and fill in the pull request template.
- If the user-visible behaviour changes, update [CHANGELOG.md](CHANGELOG.md) under **Unreleased**.
- Send test alerts **only** to people who know they are part of a test.

## Reporting security issues

Do not open a public issue. Follow [SECURITY.md](SECURITY.md).
