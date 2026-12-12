# Bundled typography

The Android interface uses **Google Sans Flex** for every role: display,
headline, title, body and label. It is one variable font with five axes
(`wght` 1–1000, `wdth` 25–151, `opsz` 1–144, `ROND` 0–100, `slnt` -10–0), bundled
for offline rendering and distributed under the SIL Open Font License 1.1. Its
license text is on the app's Licenses page (`lib/core/theme/font_licenses.dart`).

Official Google Fonts source (downloaded 11 December 2026 from
`github.com/google/fonts`, path `ofl/googlesansflex/`, verified through the
GitHub contents API):

- `GoogleSansFlex[ROND,opsz,slnt,wdth,wght].ttf`, renamed on disk to
  `GoogleSansFlex-Variable.ttf` (Flutter asset paths must not contain brackets
  or commas). Upstream: <https://github.com/googlefonts/googlesans-flex> v5.000.
- `OFL.txt`, stored as `OFL-GoogleSansFlex.txt`.

The OFL declares no Reserved Font Names, but the upstream `TRADEMARKS.md` notes
that "Google Sans Flex" is a Google trademark. The file is bundled unmodified, the
name refers only to that font, and nothing in Shakti implies affiliation with or
sponsorship by Google.

Manrope, Inter and Poppins were removed in Shakti 3. The Nunito files remain for
older project assets and are not referenced by the app's code.
