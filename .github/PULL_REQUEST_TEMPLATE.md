## Summary

<!-- What does this change, and why? Link the issue: Closes #123 -->

## Type of change

- [ ] Bug fix
- [ ] New feature
- [ ] Refactor / chore
- [ ] Documentation

## Safety checklist

- [ ] The SOS path still never waits on the network before the SMS is handed off
- [ ] Status text stays truthful (handing an SMS to the carrier is not delivery, and a route score is not a guarantee)
- [ ] `lib/domain/**` stays pure Dart, plugins are only in `lib/data/**` or `bootstrap.dart`, and dependencies go through `core/di/providers.dart`
- [ ] Styling uses tokens, tap targets are at least 48 dp, semantics labels are added, and reduced motion is respected
- [ ] No real phone numbers, tracker links, locations, audio or secrets in the code, tests, screenshots or this description

## Verification

- [ ] `flutter analyze` reports no issues
- [ ] `flutter test` passes (domain and data coverage of at least 80%)
- [ ] Deno / web checks pass (if touched)
- [ ] CHANGELOG updated under **Unreleased** (if user-visible)

**Tested on a real device?** Model, Android version, what you tested, and what could **not** be tested:

<!-- e.g. Pixel 7 / Android 15: SMS received by an informed test contact with mobile data off. Not tested: locked-screen power trigger. -->

## Screenshots (if UI changed)

<!-- Use synthetic data only. -->
