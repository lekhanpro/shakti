# Security policy

Shakti handles trusted contacts, location trails and audio evidence. We take reports about weaknesses in how it protects them seriously.

> **If you are in danger right now, call 112.** This repository is not monitored for emergencies.

## Supported versions

| Version | Supported |
| --- | --- |
| 2.0.x | Yes |
| Earlier testing builds | No. Please update to the latest release |

## Reporting a vulnerability

Please **do not** open a public issue, discussion or pull request.

Report it privately through GitHub instead: go to the repository's **Security** tab, choose **Report a vulnerability**, and the advisory will be visible only to you and the maintainers.

Please include:

- The affected component (Android app, Edge Function, database or RLS, website or tracker) and the version or commit.
- Steps to reproduce, and what impact you expect.
- Any proof of concept. **Use synthetic data only.** Never include real phone numbers, live tracker tokens, real locations or recordings.

We will acknowledge your report as soon as we can and keep you updated while we work on a fix. Shakti is maintained by a small student team, so we cannot promise fixed response times. Please give us reasonable time to release a fix before you disclose the issue publicly.

## In scope

- Bypassing the PIN, biometric lock, duress PIN or decoy screen.
- Reading encrypted evidence or the key material that protects it.
- Accessing incident data across users, bypassing RLS, or forging or guessing tracker tokens.
- Leaking server-side secrets (AI, Telegram, FCM or service-role keys).
- Anything that stops or delays the SOS SMS path, or makes it report false success.

## Out of scope

- Carrier SMS delivery delays and OEM battery management. Please report these as ordinary bugs.
- Weaknesses in third-party services such as OpenStreetMap, OSRM or AI providers. Report those to the provider.
- Problems that need a rooted or already compromised device.

The security measures described in the README describe the implementation. They are not an independent audit.
