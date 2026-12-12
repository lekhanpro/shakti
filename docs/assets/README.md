# Shakti README assets

| File | Use | Meaning |
|---|---|---|
| shakti-symbol.png | Rejected draft retained in source history | Not used in the README or launcher; replacement assets pending |
| shakti-overview.svg | README product banner | Original product illustration, not an app screenshot or live incident |
| sos-flow.gif | README motion graphic | Schematic local-save / independent SMS and cloud channels |
| generate-sos-flow.mjs | Dependency-free asset source | Regenerates the explanatory GIF with Node.js |
| shakti-v3-hero.png | README hero (3.0) | v3 lockup, tagline and three real app screens rendered by widget tests with fictional data |
| screenshots/v3/*.png | README gallery (3.0) | Real screens from `app/test/_preview/screenshots_test.dart` (fictional names, 98765 0000x placeholder numbers), framed by `screenshots/frame.mjs`. The MapLibre basemap cannot render in widget tests, so map shots show a blank map. The glass shows its fallback rendering, not on-device Impeller glass |
| screenshots/frame.mjs | Asset source | Frames raw captures on the plum gradient with captions and builds the hero (needs sharp) |

To regenerate (from `app/`): `SHAKTI_SCREENSHOTS=1 SHAKTI_SHOTS_DIR=<dir> flutter test test/_preview`,
then `node docs/assets/screenshots/frame.mjs <dir>` from the repository root.

The standalone mark proposal was rejected by the project owner and has been
removed from the README. Replacement visual assets will be supplied by the owner.
The existing production launcher icons have not been replaced. Do not reuse the
rejected proposal as finalized branding.

The product banner and workflow diagram use synthetic illustrations. They contain
no actual incident, recipient, location, delivery status or measured performance.
The static banner and alt text communicate the product when animation is not viewed.
GitHub does not offer a per-reader reduced-motion control for embedded GIFs.

Palette: indigo #635BFF, mint #C0ECDB, lilac #B7A8EE, warm white #F2F0EA, dark #101218.
Keep the symbol legible and preserve clear space. Do not use an emergency color
to imply a successful delivery or confirmed safety.

## README references

The information hierarchy was informed by these public READMEs, inspected
21 October 2026. No claim of an official "number one README" ranking is made.

- https://github.com/flutter/flutter/blob/master/README.md — identity, visuals, documentation paths
- https://github.com/microsoft/vscode/blob/main/README.md — product preview and contributor navigation
- https://github.com/freeCodeCamp/freeCodeCamp/blob/main/README.md — clear entry point and table of contents

Shakti's text, illustration and diagram were authored for this project rather than
copied from those repositories. Third-party font/dependency licenses remain separate.
