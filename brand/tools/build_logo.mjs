// Shakti v2 identity generator ("Guardian Ring").
//
//   node brand/tools/build_logo.mjs
//
// Writes the master SVGs under brand/logos/, PNG exports, the Android launcher
// and notification icons, and the website favicon/apple icon. Rasterising uses
// `sharp`, resolved from web/node_modules. No network access, no fonts: the
// wordmark is drawn from geometric strokes so every renderer shows the same art.
//
// Geometry lives on a 256-unit grid centred on (128, 128). The Flutter painter
// (app/lib/core/widgets/shakti_mark.dart) and the website LogoMark
// (web/components/landing/Header.tsx) mirror these numbers; keep them in sync.
import { mkdirSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

// LEGACY: v3 ("Sakhi S", brand/tools/build_logo_v3.mjs) replaced this mark. This
// script writes the same Android and website files, so running it would silently
// revert v3. It refuses unless asked for explicitly.
if (!process.argv.includes('--legacy-v2')) {
  console.error('build_logo.mjs is the retired v2 generator. Use brand/tools/build_logo_v3.mjs (or pass --legacy-v2).');
  process.exit(1);
}

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const require = createRequire(join(root, 'web', 'package.json'));
const sharp = require('sharp');

// ---------------------------------------------------------------- palette --
export const C = {
  jamun: '#5E22C7', // brand / primary (light)
  jamunDeep: '#3B1590', // icon gradient end
  lilac: '#CDB6FF', // brand on dark
  peacock: '#0E8FA3', // decorative accent
  peacockSoft: '#5FD4E6',
  ink: '#1B1631',
  night: '#0E0A1A',
  paper: '#F6F4FB',
  white: '#FFFFFF',
  black: '#000000',
};

// --------------------------------------------------------------- geometry --
const CX = 128;
const R = 100; // ring centre-line radius
const RING_W = 16; // ring stroke
const NODE_R = 12; // guardian node radius
const GAP = 15; // half-angle of each gap, degrees
const NODES = [-90, 30, 150]; // gap centres: top, lower right, lower left

const pt = (deg, r = R) => {
  const a = (deg * Math.PI) / 180;
  return [+(CX + r * Math.cos(a)).toFixed(2), +(CX + r * Math.sin(a)).toFixed(2)];
};

/** Three arcs between the guardian nodes. */
export const ringPath = NODES.map((n, i) => {
  const from = n + GAP;
  const to = NODES[(i + 1) % 3] + (i === 2 ? 360 : 0) - GAP;
  const [x1, y1] = pt(from);
  const [x2, y2] = pt(to);
  return `M${x1} ${y1} A${R} ${R} 0 0 1 ${x2} ${y2}`;
}).join(' ');

export const nodes = NODES.map((n) => pt(n));

const circle = (x, y, r) => `M${x - r} ${y} A${r} ${r} 0 1 0 ${x + r} ${y} A${r} ${r} 0 1 0 ${x - r} ${y} Z`;
export const nodesPath = nodes.map(([x, y]) => circle(x, y, NODE_R)).join(' ');

/** Flame / lotus bud with an inner flame cut out (even-odd). */
export const flameOuter =
  'M134 48 C128 70 150 84 162 104 C176 128 172 166 150 182 C138 191 118 192 104 184 C84 172 80 146 90 124 C96 112 104 104 108 96 C110 108 116 116 122 120 C118 96 120 68 134 48 Z';
export const flameInner =
  'M130 122 C134 136 146 144 146 158 C146 168 138 174 128 174 C118 174 110 168 110 158 C110 146 122 140 130 122 Z';
export const flamePath = `${flameOuter} ${flameInner}`;

// Ring + nodes outlined as fills, for consumers that cannot stroke (Android
// notification icon, favicons). Ring arcs become closed annular sectors.
const R_OUT = R + RING_W / 2;
const R_IN = R - RING_W / 2;
const ringFill = NODES.map((n, i) => {
  const from = n + GAP;
  const to = NODES[(i + 1) % 3] + (i === 2 ? 360 : 0) - GAP;
  const [ox1, oy1] = pt(from, R_OUT);
  const [ox2, oy2] = pt(to, R_OUT);
  const [ix2, iy2] = pt(to, R_IN);
  const [ix1, iy1] = pt(from, R_IN);
  const cap = RING_W / 2;
  return (
    `M${ox1} ${oy1} A${R_OUT} ${R_OUT} 0 0 1 ${ox2} ${oy2} ` +
    `A${cap} ${cap} 0 0 1 ${ix2} ${iy2} ` +
    `A${R_IN} ${R_IN} 0 0 0 ${ix1} ${iy1} ` +
    `A${cap} ${cap} 0 0 1 ${ox1} ${oy1} Z`
  );
}).join(' ');
export const symbolFillPath = `${ringFill} ${nodesPath}`;

// --------------------------------------------------------------- wordmark --
// Monoline lowercase "shakti": 12-unit strokes, round caps, x-height 44..100.
// The dot of the i is a guardian node.
const WORD_W = 12;
const letters = [
  // [advance origin, stroke path]
  [0, 'M32.1 51 A14 14 0 1 0 20 72 A14 14 0 1 1 7.9 93'],
  [54, 'M6 16 V100 M6 64 A20 20 0 0 1 46 64 V100'],
  [120, 'M50 72 A22 22 0 1 0 50 72.01 M50 50 V100'],
  [190, 'M6 16 V100 M40 48 L8 78 M21 66 L44 100'],
  [250, 'M18 24 V86 A14 14 0 0 0 32 100 H38 M6 50 H36'],
  [306, 'M6 50 V100'],
];
const I_DOT = [312, 24, 9];
export const WORD_WIDTH = 318;
export const wordPath = letters
  .map(([x, d]) => d.replace(/([MLHVA])\s*([^MLHVA]*)/g, (_, cmd, args) => {
    const n = args.trim().split(/[\s,]+/).filter(Boolean).map(Number);
    if (cmd === 'H') return `H${n[0] + x} `;
    if (cmd === 'V') return `V${n[0]} `;
    if (cmd === 'A') return `A${n.slice(0, 5).join(' ')} ${n[5] + x} ${n[6]} `;
    return `${cmd}${n[0] + x} ${n[1]} `;
  }))
  .join('')
  .trim();

// ------------------------------------------------------------- SVG pieces --
const svg = (w, h, body, title = 'Shakti') =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" role="img" aria-label="${title}">\n<title>${title}</title>\n${body}\n</svg>\n`;

/** Symbol on the 256 grid. `ring` and `flame` are fills (or gradient refs). */
const symbolBody = ({ ring, flame, defs = '' }) =>
  `${defs}<path d="${ringPath}" fill="none" stroke="${ring}" stroke-width="${RING_W}" stroke-linecap="round"/>
<path d="${nodesPath}" fill="${ring}"/>
<path d="${flamePath}" fill="${flame}" fill-rule="evenodd"/>`;

const flameGradient = (id, top, bottom) =>
  `<defs><linearGradient id="${id}" x1="128" y1="50" x2="128" y2="190" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${top}"/><stop offset="1" stop-color="${bottom}"/></linearGradient></defs>\n`;

const SYMBOLS = {
  colour: { ring: C.jamun, flame: 'url(#flame)', defs: flameGradient('flame', C.peacock, C.jamun) },
  'on-dark': { ring: C.lilac, flame: 'url(#flameD)', defs: flameGradient('flameD', C.peacockSoft, C.lilac) },
  white: { ring: C.white, flame: C.white },
  black: { ring: C.black, flame: C.black },
};

const wordBody = (ink, dot, x, y, s) =>
  `<g transform="translate(${x} ${y}) scale(${s})"><path d="${wordPath}" fill="none" stroke="${ink}" stroke-width="${WORD_W}" stroke-linecap="round" stroke-linejoin="round"/><circle cx="${I_DOT[0]}" cy="${I_DOT[1]}" r="${I_DOT[2]}" fill="${dot}"/></g>`;

const lockup = (sym, ink, dot, bg) => {
  // Symbol 128 px tall; wordmark x-height aligned to the flame body.
  const W = 500;
  const H = 160;
  const s = 0.5;
  const ws = 0.95;
  const body =
    (bg ? `<rect width="${W}" height="${H}" rx="24" fill="${bg}"/>\n` : '') +
    `<g transform="translate(16 16) scale(${s})">${symbolBody(sym)}</g>\n` +
    wordBody(ink, dot, 172, 80 - 58 * ws, ws);
  return svg(W, H, body, 'Shakti');
};

/** Adaptive icon layers on a 108-unit canvas (Android dp). Safe circle r=33. */
const ICON_SCALE = 31 / (R + NODE_R); // symbol extent fits inside the 66 dp circle
const iconSymbol = (fill, flame = fill) =>
  `<g transform="translate(${54 - 128 * ICON_SCALE} ${54 - 128 * ICON_SCALE}) scale(${ICON_SCALE})">${symbolBody({ ring: fill, flame })}</g>`;
const iconBackground = (rx = 0) =>
  `<defs><linearGradient id="bg" x1="0" y1="0" x2="108" y2="108" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.jamun}"/><stop offset="1" stop-color="${C.jamunDeep}"/></linearGradient>` +
  `<radialGradient id="glow" cx="34" cy="26" r="70" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.peacockSoft}" stop-opacity="0.38"/><stop offset="1" stop-color="${C.peacockSoft}" stop-opacity="0"/></radialGradient></defs>\n` +
  `<rect width="108" height="108" rx="${rx}" fill="url(#bg)"/><rect width="108" height="108" rx="${rx}" fill="url(#glow)"/>`;

// ----------------------------------------------------------------- write --
const out = (rel, data) => {
  const p = join(root, rel);
  mkdirSync(dirname(p), { recursive: true });
  writeFileSync(p, data);
  return p;
};
/** Rasterise at 2x the target so nothing is ever upscaled (SVG width is in px at 72 dpi). */
const densityFor = (svgText, px) => (72 * 2 * px) / Number(/width="([\d.]+)"/.exec(svgText)[1]);
const png = async (svgText, size, rel, h = size) =>
  sharp(Buffer.from(svgText), { density: densityFor(svgText, size) }).resize(size, h).png({ compressionLevel: 9 }).toFile(join(root, rel));

const files = {};
for (const [name, spec] of Object.entries(SYMBOLS)) {
  files[`brand/logos/shakti-v2-symbol-${name}.svg`] = svg(256, 256, symbolBody(spec));
}
files['brand/logos/shakti-v2-horizontal-light.svg'] = lockup(SYMBOLS.colour, C.ink, C.peacock);
files['brand/logos/shakti-v2-horizontal-dark.svg'] = lockup(SYMBOLS['on-dark'], C.white, C.peacockSoft);
files['brand/logos/shakti-v2-horizontal-mono-black.svg'] = lockup(SYMBOLS.black, C.black, C.black);
files['brand/logos/shakti-v2-horizontal-mono-white.svg'] = lockup(SYMBOLS.white, C.white, C.white);
files['brand/logos/shakti-v2-app-icon.svg'] = svg(108, 108, `${iconBackground(24)}\n${iconSymbol(C.white)}`, 'Shakti app icon');
files['brand/logos/shakti-v2-app-icon-background.svg'] = svg(108, 108, iconBackground(0), 'Shakti icon background');
files['brand/logos/shakti-v2-app-icon-foreground.svg'] = svg(108, 108, iconSymbol(C.white), 'Shakti icon foreground');
files['brand/logos/shakti-v2-app-icon-monochrome.svg'] = svg(108, 108, iconSymbol(C.black), 'Shakti themed icon');
for (const [rel, text] of Object.entries(files)) out(rel, text);

// Website: favicon SVG uses the full icon (rounded square) for legibility.
out('web/app/icon.svg', files['brand/logos/shakti-v2-app-icon.svg']);
out('web/public/brand/shakti-horizontal-light.svg', files['brand/logos/shakti-v2-horizontal-light.svg']);
out('web/public/brand/shakti-horizontal-dark.svg', files['brand/logos/shakti-v2-horizontal-dark.svg']);
out('web/public/brand/shakti-symbol-white.svg', files['brand/logos/shakti-v2-symbol-white.svg']);

// PNG exports.
await png(files['brand/logos/shakti-v2-symbol-colour.svg'], 512, 'brand/logos/shakti-v2-symbol-colour-512.png');
await png(files['brand/logos/shakti-v2-symbol-on-dark.svg'], 512, 'brand/logos/shakti-v2-symbol-on-dark-512.png');
await png(files['brand/logos/shakti-v2-horizontal-light.svg'], 960, 'brand/logos/shakti-v2-horizontal-light.png', 307);
await png(files['brand/logos/shakti-v2-horizontal-dark.svg'], 960, 'brand/logos/shakti-v2-horizontal-dark.png', 307);
await png(files['brand/logos/shakti-v2-app-icon.svg'], 1024, 'brand/logos/shakti-v2-app-icon-1024.png');
// Play store icon: full-bleed square (Play applies its own mask).
const playIcon = svg(108, 108, `${iconBackground(0)}\n${iconSymbol(C.white)}`);
await png(playIcon, 512, 'brand/logos/shakti-v2-play-icon-512.png');
await png(files['brand/logos/shakti-v2-app-icon.svg'], 180, 'web/app/apple-icon.png');

// Legacy (pre-API 26) launcher PNGs: rounded square, all densities.
const DENSITIES = { mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 };
const res = 'app/android/app/src/main/res';
const legacy = svg(108, 108, `<g transform="translate(4 4) scale(${100 / 108})">${iconBackground(22)}\n${iconSymbol(C.white)}</g>`);
for (const [d, size] of Object.entries(DENSITIES)) await png(legacy, size, `${res}/mipmap-${d}/ic_launcher.png`);

// Favicon.ico with PNG payloads (16, 32, 48).
const icoSizes = [16, 32, 48];
const icoPngs = await Promise.all(
  icoSizes.map((s) => sharp(Buffer.from(files['brand/logos/shakti-v2-app-icon.svg']), { density: densityFor(files['brand/logos/shakti-v2-app-icon.svg'], s) }).resize(s, s).png().toBuffer()),
);
const header = Buffer.alloc(6 + 16 * icoSizes.length);
header.writeUInt16LE(0, 0);
header.writeUInt16LE(1, 2);
header.writeUInt16LE(icoSizes.length, 4);
let offset = header.length;
icoSizes.forEach((s, i) => {
  const e = 6 + 16 * i;
  header.writeUInt8(s, e);
  header.writeUInt8(s, e + 1);
  header.writeUInt16LE(1, e + 4);
  header.writeUInt16LE(32, e + 6);
  header.writeUInt32LE(icoPngs[i].length, e + 8);
  header.writeUInt32LE(offset, e + 12);
  offset += icoPngs[i].length;
});
out('web/app/favicon.ico', Buffer.concat([header, ...icoPngs]));

// Android vector drawables (adaptive layers + notification icon).
const vec = (w, vw, body, extra = '') =>
  `<?xml version="1.0" encoding="utf-8"?>\n<!-- Generated by brand/tools/build_logo.mjs. Shakti v2 "Guardian Ring". -->\n<vector xmlns:android="http://schemas.android.com/apk/res/android"${extra}\n    android:width="${w}dp" android:height="${w}dp"\n    android:viewportWidth="${vw}" android:viewportHeight="${vw}">\n${body}\n</vector>\n`;
const fr = (n) => +n.toFixed(3);
const adaptiveGroup = (color) =>
  `  <group android:scaleX="${fr(ICON_SCALE)}" android:scaleY="${fr(ICON_SCALE)}" android:translateX="${fr(54 - 128 * ICON_SCALE)}" android:translateY="${fr(54 - 128 * ICON_SCALE)}">\n` +
  `    <path android:pathData="${symbolFillPath}" android:fillColor="${color}"/>\n` +
  `    <path android:pathData="${flamePath}" android:fillColor="${color}" android:fillType="evenOdd"/>\n  </group>`;
out(`${res}/drawable/ic_launcher_foreground.xml`, vec(108, 108, adaptiveGroup('#FFFFFFFF')));
out(`${res}/drawable/ic_launcher_monochrome.xml`, vec(108, 108, adaptiveGroup('#FFFFFFFF')));
out(
  `${res}/drawable/ic_launcher_background.xml`,
  vec(
    108,
    108,
    `  <path android:pathData="M0 0 H108 V108 H0 Z">\n    <aapt:attr name="android:fillColor">\n      <gradient android:type="linear" android:startX="0" android:startY="0" android:endX="108" android:endY="108">\n        <item android:offset="0" android:color="#FF${C.jamun.slice(1)}"/>\n        <item android:offset="1" android:color="#FF${C.jamunDeep.slice(1)}"/>\n      </gradient>\n    </aapt:attr>\n  </path>\n  <path android:pathData="M0 0 H108 V108 H0 Z">\n    <aapt:attr name="android:fillColor">\n      <gradient android:type="radial" android:centerX="34" android:centerY="26" android:gradientRadius="70">\n        <item android:offset="0" android:color="#61${C.peacockSoft.slice(1)}"/>\n        <item android:offset="1" android:color="#00${C.peacockSoft.slice(1)}"/>\n      </gradient>\n    </aapt:attr>\n  </path>`,
    '\n    xmlns:aapt="http://schemas.android.com/aapt"',
  ),
);
const notifScale = 11.5 / (R + NODE_R);
out(
  `${res}/drawable/ic_stat_shakti.xml`,
  vec(
    24,
    24,
    `  <group android:scaleX="${fr(notifScale)}" android:scaleY="${fr(notifScale)}" android:translateX="${fr(12 - 128 * notifScale)}" android:translateY="${fr(12 - 128 * notifScale)}">\n` +
      `    <path android:pathData="${symbolFillPath}" android:fillColor="#FFFFFFFF"/>\n` +
      `    <path android:pathData="${flamePath}" android:fillColor="#FFFFFFFF" android:fillType="evenOdd"/>\n  </group>`,
    '\n    android:tint="#FFFFFFFF"',
  ),
);

// Contact sheet for review.
const sheet = svg(
  1000,
  560,
  `<rect width="1000" height="560" fill="${C.paper}"/><rect x="500" width="500" height="560" fill="${C.night}"/>
<g transform="translate(30 30)">${files['brand/logos/shakti-v2-horizontal-light.svg'].replace(/<\/?svg[^>]*>|<title>.*<\/title>/g, '')}</g>
<g transform="translate(510 30)">${lockup(SYMBOLS['on-dark'], C.white, C.peacockSoft).replace(/<\/?svg[^>]*>|<title>.*<\/title>/g, '')}</g>
<g transform="translate(40 230) scale(0.9)">${iconBackground(24)}${iconSymbol(C.white)}</g>
<g transform="translate(160 230)">${symbolBody({ ...SYMBOLS.colour, defs: flameGradient('f2', C.peacock, C.jamun) }).replace(/scale/g, 'scale')}</g>
<g transform="translate(560 260) scale(0.6)">${symbolBody({ ...SYMBOLS['on-dark'], defs: flameGradient('f3', C.peacockSoft, C.lilac) })}</g>
<g transform="translate(760 300) scale(0.125)">${symbolBody(SYMBOLS.white)}</g>
<g transform="translate(820 300) scale(0.1875)">${symbolBody(SYMBOLS.white)}</g>`,
);
await png(sheet, 1000, 'brand/logos/shakti-v2-contact-sheet.png', 560);
console.log(`Wrote ${Object.keys(files).length} SVG masters plus PNG, Android and web exports.`);
