# Third-party notices: Shakti website (`web/`)

The website is part of Shakti (Apache-2.0). This file lists third-party code,
fonts and design references that are copied into, or adapted inside, `web/`.
npm dependencies keep their own licences in `node_modules` and are not
repeated here.

## Code adapted into the repository

### ThreeUI: "Liquid Form" shader (Community component)

- **Source.** `@designcodeio/threeui` 1.2.0, `liquidFormShaders.js`
  (https://threeui.com, https://github.com/MengTo/threeui).
- **Where.** `components/landing/hero/liquidFormGlsl.ts`, used by
  `components/landing/hero/heroShader.ts`.
- **Changes.**
  - It is now a compositing function with a ray/sphere bound.
  - It takes jamun and lilac environment light.
  - It uses fewer steps and has a soft edge.
  - It is run by plain three.js. React Three Fiber is not used, and the
    ThreeUI npm package is not installed.
- **Licence.** Only Community (free) code was used; Pro and Beta components
  were not.

```
MIT License

Copyright (c) 2026 Meng To

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

### webgl-noise (simplex noise, inside the Liquid Form shader)

- **Source.** Ashima Arts and Stefan Gustavson, https://github.com/ashima/webgl-noise.
- **Licence.** MIT.

```
Copyright (C) 2011 by Ashima Arts (Simplex noise)
Copyright (C) 2011-2016 by Stefan Gustavson (Classic noise and others)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
```

## Fonts

### Google Sans Flex

- **File.** `app/fonts/google-sans-flex-latin-variable.woff2`. This is the
  latin subset, with the `wdth` 75–125, `wght` 300–900 and `ROND` 0–100 axes,
  as served by Google Fonts.
- **Licence.** SIL Open Font License 1.1. The full text is in
  `app/fonts/GoogleSansFlex-OFL.txt`. Copyright 2015 The Google Sans Flex
  Authors (https://github.com/googlefonts/googlesans-flex).
- **Trademark.** "Google Sans Flex" is a Google trademark. The site uses the
  font; it does not use the name as a brand.

## Libraries reviewed but not copied

- **Forge UI** (forgeui.in, Aman Shakya).
  - Its licence is custom ("All rights reserved"). It allows use in projects,
    but it forbids uploading the code or its derivatives to repositories meant
    for distribution.
  - Shakti's repository is public, so no Forge UI code is included.
  - The word-by-word blur-in (`components/motion/BlurText.tsx`), the marquee and
    the button sheen are Shakti's own implementations of common patterns.
- **Magic UI, Aceternity UI, React Bits, motion-primitives.** Looked at as
  pattern references only. No code was copied.

## Design references (no code)

- **VoltAgent `awesome-design-md`** (MIT,
  https://github.com/VoltAgent/awesome-design-md). The DESIGN.md files for
  Linear, Apple, Vercel, Raycast and Stripe were read as references for the type
  scale, surface steps, spacing and glass usage. See `DESIGN.md`. Brand names
  belong to their owners, and no affiliation is implied.
- **threeui.com and motionsites.ai.** Used as landing-page and motion
  references. No paid prompts, templates or assets were used.
