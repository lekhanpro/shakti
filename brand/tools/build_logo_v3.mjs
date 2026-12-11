// Shakti v3 identity generator ("Sakhi S": two hands that make one S).
//
//   node brand/tools/build_logo_v3.mjs
//
// Writes everything under brand/v3/, then integrates the result into the app
// and website: Android launcher/notification icons, the Flutter ShaktiMark path
// data, web favicons, apple icon, OG image and web/public/brand/*.
//
// Rasterising uses `sharp`, resolved from web/node_modules (this checkout, then
// the main checkout, then SHAKTI_NODE_MODULES). Brand text is pre-outlined from
// Google Sans Flex by outline_text_v3.mjs into brand/v3/src/text-outlines.json,
// so this script needs no fonts and every renderer shows identical art.
//
// Geometry lives on a 256-unit grid centred on (128, 128). The Flutter painter
// (app/lib/core/widgets/shakti_mark_paths.dart) is generated from it, and the
// website LogoMark (web/components/landing/Header.tsx) uses the merged path from
// brand/v3/src/geometry.json.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const sharpFrom = [join(root, 'web'), resolve(root, '..', '..', '..', 'web'), process.env.SHAKTI_NODE_MODULES].filter(Boolean);
let sharp;
for (const dir of sharpFrom) {
  try {
    sharp = createRequire(join(dir, 'package.json'))('sharp');
    break;
  } catch {
    /* next candidate */
  }
}
if (!sharp) throw new Error('sharp not found: run npm install in web/ or set SHAKTI_NODE_MODULES');
const TEXT = JSON.parse(readFileSync(join(root, 'brand/v3/src/text-outlines.json'), 'utf8'));

// ---------------------------------------------------------------- palette --
// "Jamun & Peacock", unchanged from v2 except two glass tints used only inside
// the app icon artwork. Rose (#E11D48) stays reserved for emergency UI and never
// appears in the identity.
export const C = {
  jamun: '#5E22C7',
  jamunLight: '#7445DB',
  jamunDeep: '#3B1590',
  jamunNight: '#24105A',
  lilac: '#CDB6FF',
  lilacPale: '#EDE5FF',
  peacock: '#0E8FA3',
  peacockSoft: '#5FD4E6',
  peacockMist: '#CFF6FB',
  ink: '#1B1631',
  night: '#0B0917',
  deep: '#141128',
  paper: '#F6F4FB',
  white: '#FFFFFF',
  black: '#000000',
};

// --------------------------------------------------------------- geometry --
const f = (n) => +n.toFixed(2);
const G = {
  r: 43, // bowl radius (centre line)
  cyo: 58, // bowl centre above the S centre
  th0: -24, // terminal angle of the bowl, degrees
  wT: 23, // stroke width at the outer terminal
  wM: 37, // full width, reached on the spine
  wE: 5, // width at the tip that crosses the other hand
  sM: 0.66, // where full width is reached (0..1 of length)
  ext: 0.75, // how far the tip runs past the centre (fraction of spine)
  spark: [188, 108, 12],
};
const smooth = (x) => x * x * (3 - 2 * x);
const widthAt = (s) =>
  s < G.sM ? G.wT + (G.wM - G.wT) * smooth(Math.pow(s / G.sM, 0.8)) : G.wM + (G.wE - G.wM) * smooth((s - G.sM) / (1 - G.sM));

/** Centre line of one hand: a circular bowl, then the tangent spine through (128,128) and beyond. */
function centreline() {
  const c = [128, 128 - G.cyo];
  const D = G.cyo;
  const al = Math.PI / 2;
  let tT = ((al + Math.acos(G.r / D)) * 180) / Math.PI;
  while (tT > G.th0) tT -= 360;
  const pts = [];
  const n = 60;
  for (let i = 0; i <= n; i++) {
    const th = ((G.th0 + (tT - G.th0) * (i / n)) * Math.PI) / 180;
    pts.push([c[0] + G.r * Math.cos(th), c[1] + G.r * Math.sin(th)]);
  }
  const T = pts[pts.length - 1];
  const m = 24;
  for (let i = 1; i <= m; i++) {
    const t = (i / m) * (1 + G.ext);
    pts.push([T[0] + (128 - T[0]) * t, T[1] + (128 - T[1]) * t]);
  }
  return pts;
}

/** Outline of a variable-width stroke with round caps. */
function outline(c) {
  const len = [0];
  for (let i = 1; i < c.length; i++) len.push(len[i - 1] + Math.hypot(c[i][0] - c[i - 1][0], c[i][1] - c[i - 1][1]));
  const total = len[len.length - 1];
  const L = [];
  const R = [];
  for (let i = 0; i < c.length; i++) {
    const a = c[Math.max(0, i - 1)];
    const b = c[Math.min(c.length - 1, i + 1)];
    const tx = b[0] - a[0];
    const ty = b[1] - a[1];
    const l = Math.hypot(tx, ty);
    const nx = -ty / l;
    const ny = tx / l;
    const w = widthAt(len[i] / total) / 2;
    L.push([c[i][0] + nx * w, c[i][1] + ny * w]);
    R.push([c[i][0] - nx * w, c[i][1] - ny * w]);
  }
  // Semicircular cap from `from` to `to` around `ctr`, bulging away from `inner`
  // (the neighbouring centre-line point), so it never folds back over the stroke.
  const cap = (ctr, from, to, inner, n = 8) => {
    const r = Math.hypot(from[0] - ctr[0], from[1] - ctr[1]);
    const a0 = Math.atan2(from[1] - ctr[1], from[0] - ctr[0]);
    const a1 = Math.atan2(to[1] - ctr[1], to[0] - ctr[0]);
    let da = a1 - a0;
    while (da > Math.PI) da -= 2 * Math.PI;
    while (da < -Math.PI) da += 2 * Math.PI;
    const mid = (d) => [ctr[0] + r * Math.cos(a0 + d / 2), ctr[1] + r * Math.sin(a0 + d / 2)];
    const alt = da > 0 ? da - 2 * Math.PI : da + 2 * Math.PI;
    const dist = (p) => Math.hypot(p[0] - inner[0], p[1] - inner[1]);
    if (dist(mid(alt)) > dist(mid(da))) da = alt;
    const pts = [];
    for (let k = 1; k < n; k++) pts.push([ctr[0] + r * Math.cos(a0 + (da * k) / n), ctr[1] + r * Math.sin(a0 + (da * k) / n)]);
    return pts;
  };
  const last = c.length - 1;
  const all = [...L, ...cap(c[last], L[last], R[last], c[last - 2]), ...[...R].reverse(), ...cap(c[0], R[0], L[0], c[2])];
  return all.filter((_, i) => i % 2 === 0);
}

// Raw geometry, then normalise: ink centred on (128,128), 212 units tall.
const rawLine = centreline();
const rawA = outline(rawLine);
const rot = ([x, y]) => [256 - x, 256 - y];
const rawB = rawA.map(rot);
const rawPts = [...rawA, ...rawB, [G.spark[0] - G.spark[2], G.spark[1] - G.spark[2]], [G.spark[0] + G.spark[2], G.spark[1] + G.spark[2]]];
const bx0 = Math.min(...rawPts.map((p) => p[0]));
const bx1 = Math.max(...rawPts.map((p) => p[0]));
const by0 = Math.min(...rawPts.map((p) => p[1]));
const by1 = Math.max(...rawPts.map((p) => p[1]));
const K = 212 / (by1 - by0);
const OX = (bx0 + bx1) / 2;
const OY = (by0 + by1) / 2;
const norm = ([x, y]) => [128 + (x - OX) * K, 128 + (y - OY) * K];
const ptsA = rawA.map(norm);
const ptsB = rawB.map(norm);
const lineA = rawLine.map(norm);
const lineB = rawLine.map(rot).map(norm);
const [sx, sy] = norm(G.spark);
export const SPARK = [f(sx), f(sy), f(G.spark[2] * K)];
/** Farthest ink from the centre (128,128), for safe-zone checks. */
export const MAX_R = Math.max(
  ...[...ptsA, ...ptsB].map(([x, y]) => Math.hypot(x - 128, y - 128)),
  Math.hypot(sx - 128, sy - 128) + G.spark[2] * K,
);
export const INK = {
  x0: f(128 + (bx0 - OX) * K),
  x1: f(128 + (bx1 - OX) * K),
  y0: f(128 + (by0 - OY) * K),
  y1: f(128 + (by1 - OY) * K),
};

/** Closed Catmull-Rom through the outline points, as cubic Bezier segments. */
function cubics(pts) {
  const n = pts.length;
  const segs = [];
  for (let i = 0; i < n; i++) {
    const p0 = pts[(i - 1 + n) % n];
    const p1 = pts[i];
    const p2 = pts[(i + 1) % n];
    const p3 = pts[(i + 2) % n];
    segs.push([
      p1[0] + (p2[0] - p0[0]) / 6,
      p1[1] + (p2[1] - p0[1]) / 6,
      p2[0] - (p3[0] - p1[0]) / 6,
      p2[1] - (p3[1] - p1[1]) / 6,
      p2[0],
      p2[1],
    ].map(f));
  }
  return { start: pts[0].map(f), segs };
}
const toD = ({ start, segs }) => `M${start[0]} ${start[1]}` + segs.map((s) => `C${s[0]} ${s[1]} ${s[2]} ${s[3]} ${s[4]} ${s[5]}`).join('') + 'Z';
const polyD = (pts) => 'M' + pts.map((p) => `${f(p[0])} ${f(p[1])}`).join(' L');
const circleD = (x, y, r) => `M${f(x - r)} ${f(y)}A${f(r)} ${f(r)} 0 1 0 ${f(x + r)} ${f(y)}A${f(r)} ${f(r)} 0 1 0 ${f(x - r)} ${f(y)}Z`;

const cubA = cubics(ptsA);
const cubB = cubics(ptsB);
export const hookSelf = toD(cubA); // upper hand: "you", your own strength
export const hookCircle = toD(cubB); // lower hand: your circle
export const sparkD = circleD(...SPARK);
export const mergedD = `${hookSelf} ${hookCircle} ${sparkD}`; // single-colour use (nonzero fill)
const strokeA = polyD(lineA); // centre lines, for draw-on masks
const strokeB = polyD(lineB);
const MASK_W = f(G.wM * K + 6);

// ------------------------------------------------------------- SVG pieces --
const svg = (w, h, body, title = 'Shakti', extra = '') =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" role="img" aria-label="${title}"${extra}>\n<title>${title}</title>\n${body}\n</svg>\n`;
const strip = (s) => s.replace(/<\?xml[^>]*>|<\/?svg[^>]*>|<title>[^<]*<\/title>/g, '');

let uid = 0;
/** Colour symbol: the circle hand is translucent so the clasp reads like glass. */
function symbolColour({ self, selfTo, circle, circleTo, spark, alpha = 0.9 }) {
  const id = `s${uid++}`;
  return (
    `<defs><linearGradient id="${id}a" x1="128" y1="${INK.y0}" x2="128" y2="140" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${self}"/><stop offset="1" stop-color="${selfTo}"/></linearGradient>` +
    `<linearGradient id="${id}b" x1="128" y1="${INK.y1}" x2="128" y2="116" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${circle}"/><stop offset="1" stop-color="${circleTo}"/></linearGradient></defs>\n` +
    `<g id="symbol"><path id="hand-self" d="${hookSelf}" fill="url(#${id}a)"/>\n<path id="hand-circle" d="${hookCircle}" fill="url(#${id}b)" fill-opacity="${alpha}"/>\n<path id="spark" d="${sparkD}" fill="${spark}"/></g>`
  );
}
const symbolMono = (ink) => `<path d="${mergedD}" fill="${ink}"/>`;

const SYM = {
  colour: () => symbolColour({ self: C.jamunLight, selfTo: C.jamun, circle: C.peacock, circleTo: '#13A6BA', spark: C.peacock }),
  onDark: () => symbolColour({ self: C.lilacPale, selfTo: C.lilac, circle: C.peacockSoft, circleTo: '#8FE3EF', spark: C.peacockSoft, alpha: 0.88 }),
  black: () => symbolMono(C.black),
  white: () => symbolMono(C.white),
  ink: () => symbolMono(C.ink),
};

// Wordmark and set text (pre-outlined Google Sans Flex).
const textPath = (id, x, baseline, size, fill, attrs = '') =>
  `<path${attrs} transform="translate(${f(x)} ${f(baseline)}) scale(${f(size / 1000)})" d="${TEXT[id].d}" fill="${fill}"/>`;
const textWidth = (id, size) => (TEXT[id].ink.x1 * size) / 1000;
const WM = TEXT.wordmark;
const WM_ASC = -WM.ink.y0; // ascender height of "shakti" (h, k), em units

/** Horizontal lockup: symbol, then wordmark whose ascender matches 62% of the symbol's ink height. */
function horizontal(sym, ink, bg) {
  const symH = 120; // rendered ink height
  const s = symH / (INK.y1 - INK.y0);
  const symW = (INK.x1 - INK.x0) * s;
  const pad = 28;
  const size = (symH * 0.54 * 1000) / WM_ASC;
  const gap = symH * 0.2;
  const wordW = textWidth('wordmark', size);
  const W = Math.round(pad + symW + gap + wordW + pad);
  const H = Math.round(symH + pad * 2);
  // Optical centre: the middle of the x-height sits slightly below the symbol centre.
  const baseline = pad + symH / 2 + (size * WM.xHeight) / 1000 / 2 + symH * 0.06;
  const body =
    (bg ? `<rect width="${W}" height="${H}" rx="28" fill="${bg}"/>\n` : '') +
    `<g transform="translate(${f(pad - INK.x0 * s)} ${f(pad - INK.y0 * s)}) scale(${f(s)})">${sym}</g>\n` +
    textPath('wordmark', pad + symW + gap - (WM.ink.x0 * size) / 1000, baseline, size, ink, ' id="wordmark"');
  return { W, H, body };
}
/** Stacked lockup: symbol above a centred wordmark. */
function stacked(sym, ink, bg) {
  const symH = 160;
  const s = symH / (INK.y1 - INK.y0);
  const symW = (INK.x1 - INK.x0) * s;
  const size = (symH * 0.36 * 1000) / WM_ASC;
  const wordW = textWidth('wordmark', size) - (WM.ink.x0 * size) / 1000;
  const pad = 36;
  const W = Math.round(Math.max(symW, wordW) + pad * 2);
  const gap = symH * 0.2;
  const H = Math.round(pad + symH + gap + (size * WM_ASC) / 1000 + (size * 10) / 1000 + pad);
  const body =
    (bg ? `<rect width="${W}" height="${H}" rx="32" fill="${bg}"/>\n` : '') +
    `<g transform="translate(${f(W / 2 - 128 * s)} ${f(pad - INK.y0 * s)}) scale(${f(s)})">${sym}</g>\n` +
    textPath('wordmark', W / 2 - wordW / 2 - (WM.ink.x0 * size) / 1000, pad + symH + gap + (size * WM_ASC) / 1000, size, ink, ' id="wordmark"');
  return { W, H, body };
}

// ------------------------------------------------------- liquid-glass icon --
/**
 * The app icon on a 1024 canvas. Layers: jamun field with peacock and lilac
 * light, a soft cast shadow, two translucent glass hands (the clasp shows
 * through), inner shadow, a top rim light on each hand, the spark with a glow,
 * and a broad specular sweep across the tile.
 * `rx` 0 gives a full-bleed square (Play Store, adaptive previews).
 */
function glassIcon({ rx = 230, size = 1024, symbolScale = 0.62, withTile = true } = {}) {
  const s = (size * symbolScale) / (INK.y1 - INK.y0);
  const tx = size / 2 - 128 * s;
  const ty = size / 2 - 128 * s;
  const id = `g${uid++}`;
  const tile = withTile
    ? `<rect width="${size}" height="${size}" rx="${rx}" fill="url(#${id}bg)"/>
<rect width="${size}" height="${size}" rx="${rx}" fill="url(#${id}glowP)"/>
<rect width="${size}" height="${size}" rx="${rx}" fill="url(#${id}glowL)"/>`
    : '';
  const tileTop = withTile
    ? `<g clip-path="url(#${id}clip)"><rect width="${size}" height="${size}" fill="url(#${id}spec)"/></g>
<rect x="3" y="3" width="${size - 6}" height="${size - 6}" rx="${rx - 3}" fill="none" stroke="url(#${id}rim)" stroke-width="6"/>`
    : '';
  return `<defs>
<linearGradient id="${id}bg" x1="0" y1="0" x2="${size}" y2="${size}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.jamunLight}"/><stop offset="0.55" stop-color="${C.jamun}"/><stop offset="1" stop-color="${C.jamunNight}"/></linearGradient>
<radialGradient id="${id}glowP" cx="${size * 0.82}" cy="${size * 0.9}" r="${size * 0.62}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.peacockSoft}" stop-opacity="0.55"/><stop offset="1" stop-color="${C.peacockSoft}" stop-opacity="0"/></radialGradient>
<radialGradient id="${id}glowL" cx="${size * 0.18}" cy="${size * 0.12}" r="${size * 0.55}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.lilac}" stop-opacity="0.45"/><stop offset="1" stop-color="${C.lilac}" stop-opacity="0"/></radialGradient>
<radialGradient id="${id}spec" cx="${size * 0.28}" cy="${size * 0.02}" r="${size * 0.7}" fx="${size * 0.28}" fy="${size * 0.02}" gradientUnits="userSpaceOnUse" gradientTransform="translate(0 ${-size * 0.0}) scale(1 0.62)"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.34"/><stop offset="0.55" stop-color="#FFFFFF" stop-opacity="0.1"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>
<linearGradient id="${id}rim" x1="0" y1="0" x2="0" y2="${size}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.42"/><stop offset="0.4" stop-color="#FFFFFF" stop-opacity="0.06"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0.14"/></linearGradient>
<clipPath id="${id}clip"><rect width="${size}" height="${size}" rx="${rx}"/></clipPath>
<linearGradient id="${id}self" x1="128" y1="${INK.y0}" x2="128" y2="170" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.98"/><stop offset="1" stop-color="${C.lilacPale}" stop-opacity="0.9"/></linearGradient>
<linearGradient id="${id}circ" x1="128" y1="${INK.y1}" x2="128" y2="96" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.peacockMist}" stop-opacity="0.9"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0.55"/></linearGradient>
<filter id="${id}cast" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur in="SourceAlpha" stdDeviation="7"/><feOffset dy="9" result="b"/><feFlood flood-color="${C.jamunNight}" flood-opacity="0.55"/><feComposite in2="b" operator="in"/></filter>
<filter id="${id}inner" x="-10%" y="-10%" width="120%" height="120%"><feOffset in="SourceAlpha" dy="-5"/><feGaussianBlur stdDeviation="4" result="o"/><feComposite in="SourceAlpha" in2="o" operator="arithmetic" k2="1" k3="-1" result="cut"/><feFlood flood-color="${C.jamunDeep}" flood-opacity="0.38"/><feComposite in2="cut" operator="in" result="sh"/><feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="sh"/></feMerge></filter>
<filter id="${id}glow" x="-200%" y="-200%" width="500%" height="500%"><feGaussianBlur stdDeviation="7"/></filter>
<mask id="${id}rimA" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256"><path d="${hookSelf}" fill="#FFFFFF"/><path d="${hookSelf}" fill="#000000" transform="translate(0 3.2)"/></mask>
<mask id="${id}rimB" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256"><path d="${hookCircle}" fill="#FFFFFF"/><path d="${hookCircle}" fill="#000000" transform="translate(0 3.2)"/></mask>
</defs>
${tile}
<g transform="translate(${f(tx)} ${f(ty)}) scale(${f(s)})">
<path d="${mergedD}" filter="url(#${id}cast)"/>
<g filter="url(#${id}inner)"><path id="hand-self" d="${hookSelf}" fill="url(#${id}self)"/></g>
<g filter="url(#${id}inner)"><path id="hand-circle" d="${hookCircle}" fill="url(#${id}circ)"/></g>
<rect width="256" height="256" fill="#FFFFFF" fill-opacity="0.95" mask="url(#${id}rimA)"/>
<rect width="256" height="256" fill="#FFFFFF" fill-opacity="0.7" mask="url(#${id}rimB)"/>
<circle cx="${SPARK[0]}" cy="${SPARK[1]}" r="${SPARK[2] * 1.5}" fill="${C.peacockSoft}" fill-opacity="0.85" filter="url(#${id}glow)"/>
<path id="spark" d="${sparkD}" fill="#FFFFFF"/>
</g>
${tileTop}`;
}

/** Flat tile (favicons, small sizes): jamun field, white symbol. */
function flatTile(size = 256, rx = 56, symbolScale = 0.66) {
  const s = (size * symbolScale) / (INK.y1 - INK.y0);
  const id = `t${uid++}`;
  return `<defs><linearGradient id="${id}" x1="0" y1="0" x2="${size}" y2="${size}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.jamunLight}"/><stop offset="1" stop-color="${C.jamunDeep}"/></linearGradient></defs>
<rect width="${size}" height="${size}" rx="${rx}" fill="url(#${id})"/>
<g transform="translate(${f(size / 2 - 128 * s)} ${f(size / 2 - 128 * s)}) scale(${f(s)})"><path d="${hookCircle}" fill="#FFFFFF" fill-opacity="0.78"/><path d="${hookSelf}" fill="#FFFFFF"/><path d="${sparkD}" fill="#FFFFFF"/></g>`;
}

// ---------------------------------------------------------------- concepts --
const conceptLotus = (ink, accent) => `<path d="M128 34C150 66 170 98 164 138C159 170 144 190 128 204C112 190 97 170 92 138C86 98 106 66 128 34Z M128 112C136 126 144 138 142 156C140 170 134 178 128 184C122 178 116 170 114 156C112 138 120 126 128 112Z" fill="${accent}" fill-rule="evenodd"/>
<path d="M112 214C76 212 42 186 30 140C62 140 88 158 104 184Z M144 214C180 212 214 186 226 140C194 140 168 158 152 184Z" fill="${ink}"/>`;
const arc = (r, a0, a1) => {
  const p = (a) => [128 + r * Math.cos((a * Math.PI) / 180), 128 + r * Math.sin((a * Math.PI) / 180)].map(f);
  const [x0, y0] = p(a0);
  const [x1, y1] = p(a1);
  return `M${x0} ${y0}A${r} ${r} 0 ${a1 - a0 > 180 ? 1 : 0} 1 ${x1} ${y1}`;
};
const conceptPulse = (ink, accent) => `<circle cx="128" cy="128" r="22" fill="${accent}"/>
<path d="${arc(56, -50, 50)} ${arc(56, 130, 230)}" fill="none" stroke="${ink}" stroke-width="16" stroke-linecap="round"/>
<path d="${arc(88, -42, 42)} ${arc(88, 138, 222)}" fill="none" stroke="${ink}" stroke-width="16" stroke-linecap="round" stroke-opacity="0.72"/>
<path d="${arc(118, -34, 34)} ${arc(118, 146, 214)}" fill="none" stroke="${ink}" stroke-width="14" stroke-linecap="round" stroke-opacity="0.45"/>`;
const conceptConstellation = (ink, accent) => {
  const n = [-162, -110, -70, -18, 54, 126].map((a) => [128 + 96 * Math.cos((a * Math.PI) / 180), 128 + 96 * Math.sin((a * Math.PI) / 180)].map(f));
  const lines = n.map((p, i) => (i < n.length - 1 ? `M${p[0]} ${p[1]}L${n[i + 1][0]} ${n[i + 1][1]}` : '')).join('') + n.map((p) => `M${p[0]} ${p[1]}L128 128`).join('');
  return `<path d="${lines}" stroke="${ink}" stroke-width="7" stroke-linecap="round" stroke-opacity="0.55" fill="none"/>
${n.map((p) => `<circle cx="${p[0]}" cy="${p[1]}" r="15" fill="${ink}"/>`).join('')}
<path d="M128 92L137 119L164 128L137 137L128 164L119 137L92 128L119 119Z" fill="${accent}"/>`;
};
const CONCEPTS = [
  { key: 'a-sakhi-s', name: 'A. Sakhi S (chosen)', colour: SYM.colour, mono: (ink) => symbolMono(ink), white: () => `<path d="${hookCircle}" fill="#FFFFFF" fill-opacity="0.78"/><path d="${hookSelf}" fill="#FFFFFF"/><path d="${sparkD}" fill="#FFFFFF"/>` },
  { key: 'b-lotus-flame', name: 'B. Lotus flame', colour: () => conceptLotus(C.jamun, C.peacock), mono: (ink) => conceptLotus(ink, ink), white: () => conceptLotus('#FFFFFF', '#FFFFFF') },
  { key: 'c-pulse', name: 'C. Signal pulse', colour: () => conceptPulse(C.jamun, C.peacock), mono: (ink) => conceptPulse(ink, ink), white: () => conceptPulse('#FFFFFF', '#FFFFFF') },
  { key: 'd-constellation', name: 'D. Guardian constellation', colour: () => conceptConstellation(C.jamun, C.peacock), mono: (ink) => conceptConstellation(ink, ink), white: () => conceptConstellation('#FFFFFF', '#FFFFFF') },
];

// ----------------------------------------------------------------- write --
const out = (rel, data) => {
  const p = join(root, rel);
  mkdirSync(dirname(p), { recursive: true });
  writeFileSync(p, data);
  return p;
};
const png = async (svgText, w, rel, h = w) => {
  const sw = Number(/width="([\d.]+)"/.exec(svgText)[1]);
  const density = Math.min(2400, (72 * 2 * w) / sw);
  mkdirSync(dirname(join(root, rel)), { recursive: true });
  return sharp(Buffer.from(svgText), { density }).resize(w, h).png({ compressionLevel: 9 }).toFile(join(root, rel));
};
const V3 = 'brand/v3';
const files = {};

// Concepts.
for (const c of CONCEPTS) files[`${V3}/concepts/${c.key}.svg`] = svg(256, 256, c.colour(), c.name);
{
  const cw = 300;
  const cells = CONCEPTS.map((c, i) => {
    const x = 20 + i * cw;
    return `<g transform="translate(${x} 0)">
<text x="${cw / 2 - 10}" y="44" font-family="Segoe UI, Arial, sans-serif" font-size="20" font-weight="600" fill="${C.ink}" text-anchor="middle">${c.name}</text>
<g transform="translate(${cw / 2 - 10 - 100} 64) scale(${200 / 256})">${c.colour()}</g>
<rect x="${cw / 2 - 10 - 64}" y="284" width="128" height="128" rx="30" fill="${C.jamun}"/>
<g transform="translate(${cw / 2 - 10 - 48} 300) scale(${96 / 256})">${c.white()}</g>
<rect x="${cw / 2 - 10 - 64}" y="428" width="128" height="72" rx="16" fill="${C.night}"/>
<g transform="translate(${cw / 2 - 10 - 44} 452) scale(${24 / 256})">${c.white()}</g>
<g transform="translate(${cw / 2 - 10 - 12} 456) scale(${16 / 256})">${c.white()}</g>
<g transform="translate(${cw / 2 - 10 + 16} 452) scale(${24 / 256})">${c.mono('#FFFFFF')}</g>
<g transform="translate(${cw / 2 - 10 - 44} 520) scale(${24 / 256})">${c.mono(C.ink)}</g>
<g transform="translate(${cw / 2 - 10 - 12} 524) scale(${16 / 256})">${c.mono(C.ink)}</g>
<g transform="translate(${cw / 2 - 10 + 16} 520) scale(${24 / 256})">${c.mono(C.jamun)}</g>
</g>`;
  }).join('\n');
  files[`${V3}/concepts.svg`] = svg(1220, 570, `<rect width="1220" height="570" fill="${C.paper}"/>\n${cells}`, 'Shakti v3 logo concepts');
}

// Symbols.
files[`${V3}/symbol-colour.svg`] = svg(256, 256, SYM.colour(), 'Shakti');
files[`${V3}/symbol-on-dark.svg`] = svg(256, 256, SYM.onDark(), 'Shakti');
files[`${V3}/symbol-mono-black.svg`] = svg(256, 256, SYM.black(), 'Shakti');
files[`${V3}/symbol-mono-white.svg`] = svg(256, 256, SYM.white(), 'Shakti');

// Lockups.
const lock = (fn, sym, ink, bg) => {
  const { W, H, body } = fn(sym, ink, bg);
  return svg(W, H, body, 'Shakti');
};
files[`${V3}/lockup-horizontal-light.svg`] = lock(horizontal, SYM.colour(), C.ink);
files[`${V3}/lockup-horizontal-dark.svg`] = lock(horizontal, SYM.onDark(), C.white);
files[`${V3}/lockup-horizontal-mono-black.svg`] = lock(horizontal, SYM.black(), C.black);
files[`${V3}/lockup-horizontal-mono-white.svg`] = lock(horizontal, SYM.white(), C.white);
files[`${V3}/lockup-stacked-light.svg`] = lock(stacked, SYM.colour(), C.ink);
files[`${V3}/lockup-stacked-dark.svg`] = lock(stacked, SYM.onDark(), C.white);
files[`${V3}/wordmark-ink.svg`] = (() => {
  const size = 100;
  const w = Math.ceil(textWidth('wordmark', size) + 8);
  return svg(w, 100, textPath('wordmark', 4 - (WM.ink.x0 * size) / 1000, 82, size, C.ink), 'Shakti');
})();

// App icons.
files[`${V3}/app-icon-glass.svg`] = svg(1024, 1024, glassIcon(), 'Shakti app icon');
files[`${V3}/app-icon-glass-fullbleed.svg`] = svg(1024, 1024, glassIcon({ rx: 0 }), 'Shakti app icon');
files[`${V3}/app-icon-flat.svg`] = svg(256, 256, flatTile(), 'Shakti app icon');

// Adaptive icon layers (108 dp canvas; symbol ink inside the 66 dp safe circle).
// Scale from the farthest ink point (outline or spark edge) so the whole symbol
// sits inside the 66 dp safe circle (radius 33) with a 1 dp margin.
const AD_SCALE = 32 / MAX_R;
if (MAX_R * AD_SCALE > 33) throw new Error("adaptive icon symbol leaves the safe zone");
const adGroup = (body) => `<g transform="translate(${f(54 - 128 * AD_SCALE)} ${f(54 - 128 * AD_SCALE)}) scale(${f(AD_SCALE)})">${body}</g>`;
const adBg = `<defs><linearGradient id="bg" x1="0" y1="0" x2="108" y2="108" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.jamunLight}"/><stop offset="0.55" stop-color="${C.jamun}"/><stop offset="1" stop-color="${C.jamunNight}"/></linearGradient>
<radialGradient id="gp" cx="88" cy="96" r="66" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.peacockSoft}" stop-opacity="0.55"/><stop offset="1" stop-color="${C.peacockSoft}" stop-opacity="0"/></radialGradient>
<radialGradient id="gl" cx="20" cy="14" r="60" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.lilac}" stop-opacity="0.45"/><stop offset="1" stop-color="${C.lilac}" stop-opacity="0"/></radialGradient></defs>
<rect width="108" height="108" fill="url(#bg)"/><rect width="108" height="108" fill="url(#gp)"/><rect width="108" height="108" fill="url(#gl)"/>`;
const adFg = adGroup(`<path d="${hookCircle}" fill="#FFFFFF" fill-opacity="0.78"/><path d="${hookSelf}" fill="#FFFFFF"/><path d="${sparkD}" fill="#FFFFFF"/>`);
files[`${V3}/adaptive/background.svg`] = svg(108, 108, adBg, 'Shakti icon background');
files[`${V3}/adaptive/foreground.svg`] = svg(108, 108, adFg, 'Shakti icon foreground');
files[`${V3}/adaptive/monochrome.svg`] = svg(108, 108, adGroup(symbolMono(C.black)), 'Shakti themed icon');

// Favicon SVG: flat tile (no filters; crisp at 16 px).
files[`${V3}/favicon/icon.svg`] = svg(256, 256, flatTile(256, 60, 0.7), 'Shakti');

// Social and store graphics.
function socialArt(W, H, { iconSize, iconX, iconY, textX, wmSize, tagSize, descSize, chips }) {
  const tagL1 = TEXT.taglineL1;
  const baseWM = iconY + iconSize * 0.36;
  const tagTop = baseWM + wmSize * 0.5;
  const l1 = tagTop + (tagSize * 716) / 1000;
  const l2 = l1 + tagSize * 1.08;
  const d1 = l2 + descSize * 2.1;
  let chipRow = '';
  if (textX + textWidth("descriptor", descSize) > W - 40) throw new Error(`descriptor overflows ${W}`);
  if (chips) {
    let cx = textX;
    const cy = H - 70;
    for (const id of chips) {
      const tw = textWidth(id, 22);
      chipRow += `<rect x="${f(cx)}" y="${cy - 30}" width="${f(tw + 40)}" height="44" rx="22" fill="#FFFFFF" fill-opacity="0.07" stroke="#FFFFFF" stroke-opacity="0.16"/>` + textPath(id, cx + 20, cy, 22, '#CCC5E3');
      cx += tw + 52;
    }
    if (cx - 12 > W - 48) throw new Error(`chip row overflows: ends at ${f(cx - 12)} of ${W}`);
  }
  void tagL1;
  return `<defs><radialGradient id="sa" cx="${iconX + iconSize / 2}" cy="${iconY + iconSize / 2}" r="${iconSize * 1.25}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.jamun}" stop-opacity="0.55"/><stop offset="1" stop-color="${C.jamun}" stop-opacity="0"/></radialGradient>
<radialGradient id="sb" cx="${W * 0.92}" cy="${H * 1.05}" r="${W * 0.5}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.peacock}" stop-opacity="0.38"/><stop offset="1" stop-color="${C.peacock}" stop-opacity="0"/></radialGradient>
<linearGradient id="sg" x1="0" y1="0" x2="0" y2="${H}" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="${C.deep}"/><stop offset="1" stop-color="${C.night}"/></linearGradient></defs>
<rect width="${W}" height="${H}" fill="url(#sg)"/><rect width="${W}" height="${H}" fill="url(#sa)"/><rect width="${W}" height="${H}" fill="url(#sb)"/>
<g transform="translate(${iconX} ${iconY}) scale(${f(iconSize / 1024)})">${glassIcon()}</g>
${textPath('wordmark', textX - (WM.ink.x0 * wmSize) / 1000, baseWM, wmSize, '#F5F2FD')}
${textPath('taglineL1', textX, l1, tagSize, '#F5F2FD')}
${textPath('taglineL2', textX, l2, tagSize, C.lilac)}
${textPath('descriptor', textX, d1, descSize, '#CCC5E3')}
${chipRow}`;
}
files[`${V3}/social/og-1200x630.svg`] = svg(
  1200,
  630,
  socialArt(1200, 630, { iconSize: 300, iconX: 96, iconY: 120, textX: 470, wmSize: 92, tagSize: 66, descSize: 21, chips: ['chipOffline', 'chipCircle', 'chipOpen'] }),
  'Shakti. Your strength. Your circle.',
);
files[`${V3}/store/feature-graphic-1024x500.svg`] = svg(
  1024,
  500,
  socialArt(1024, 500, { iconSize: 260, iconX: 88, iconY: 106, textX: 410, wmSize: 80, tagSize: 56, descSize: 18 }),
  'Shakti. Your strength. Your circle.',
);

// Animation-ready logo: named groups, CSS draw-on + glass shimmer. Final state is
// the static default, so reduced motion (or no CSS) shows the finished logo.
{
  const { W, H } = horizontal(SYM.onDark(), C.white);
  const symH = 120;
  const s = symH / (INK.y1 - INK.y0);
  const pad = 28;
  const g = `translate(${f(pad - INK.x0 * s)} ${f(pad - INK.y0 * s)}) scale(${f(s)})`;
  const size = (symH * 0.54 * 1000) / WM_ASC;
  const symW = (INK.x1 - INK.x0) * s;
  const gap = symH * 0.2;
  const baseline = pad + symH / 2 + (size * WM.xHeight) / 1000 / 2 + symH * 0.06;
  const wx = pad + symW + gap - (WM.ink.x0 * size) / 1000;
  const anim = `<style>
  /* Shakti v3 logo reveal. Edit timings with the custom properties. */
  svg { --t: 1; --self: ${C.lilacPale}; --self-to: ${C.lilac}; --circle: ${C.peacockSoft}; --circle-to: #8FE3EF; --spark: ${C.peacockSoft}; --ink: #F5F2FD; }
  #draw-self, #draw-circle { stroke-dasharray: 1; stroke-dashoffset: 0; }
  #draw-self { animation: draw calc(0.9s * var(--t)) cubic-bezier(.65,0,.35,1) 0.1s backwards; }
  #draw-circle { animation: draw calc(0.9s * var(--t)) cubic-bezier(.65,0,.35,1) 0.35s backwards; }
  #spark { transform-box: fill-box; transform-origin: center; animation: pop calc(0.5s * var(--t)) cubic-bezier(.34,1.56,.64,1) 1.05s backwards; }
  #pulse { transform-box: fill-box; transform-origin: center; opacity: 0; animation: pulse calc(1.2s * var(--t)) ease-out 1.3s; }
  #sheen-band { transform: translateX(-180px); animation: sheen calc(1.1s * var(--t)) ease-in-out 1.45s; }
  #wordmark-reveal { transform-box: fill-box; transform-origin: left center; animation: wipe calc(0.8s * var(--t)) cubic-bezier(.22,1,.36,1) 1.0s backwards; }
  #wordmark { animation: rise calc(0.8s * var(--t)) cubic-bezier(.22,1,.36,1) 1.0s backwards; }
  @keyframes draw { from { stroke-dashoffset: 1; } to { stroke-dashoffset: 0; } }
  @keyframes pop { from { transform: scale(0); } to { transform: scale(1); } }
  @keyframes pulse { 0% { opacity: .7; transform: scale(1); } 100% { opacity: 0; transform: scale(4.2); } }
  @keyframes sheen { from { transform: translateX(-180px); } to { transform: translateX(420px); } }
  @keyframes wipe { from { transform: scaleX(0); } to { transform: scaleX(1); } }
  @keyframes rise { from { opacity: 0; transform: translateY(6px); } to { opacity: 1; transform: none; } }
  @media (prefers-reduced-motion: reduce) { * { animation: none !important; } }
</style>`;
  const body = `${anim}
<defs>
<linearGradient id="aSelf" x1="128" y1="${INK.y0}" x2="128" y2="140" gradientUnits="userSpaceOnUse"><stop offset="0" style="stop-color: var(--self)" stop-color="${C.lilacPale}"/><stop offset="1" style="stop-color: var(--self-to)" stop-color="${C.lilac}"/></linearGradient>
<linearGradient id="aCircle" x1="128" y1="${INK.y1}" x2="128" y2="116" gradientUnits="userSpaceOnUse"><stop offset="0" style="stop-color: var(--circle)" stop-color="${C.peacockSoft}"/><stop offset="1" style="stop-color: var(--circle-to)" stop-color="#8FE3EF"/></linearGradient>
<linearGradient id="aSheen" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0"/><stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0.75"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></linearGradient>
<mask id="mSelf" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256"><path id="draw-self" d="${strokeA}" pathLength="1" fill="none" stroke="#FFFFFF" stroke-width="${MASK_W}" stroke-linecap="round" stroke-linejoin="round"/></mask>
<mask id="mCircle" maskUnits="userSpaceOnUse" x="0" y="0" width="256" height="256"><path id="draw-circle" d="${strokeB}" pathLength="1" fill="none" stroke="#FFFFFF" stroke-width="${MASK_W}" stroke-linecap="round" stroke-linejoin="round"/></mask>
<clipPath id="cSymbol"><path d="${hookSelf}"/><path d="${hookCircle}"/><path d="${sparkD}"/></clipPath>
<mask id="mWord" maskUnits="userSpaceOnUse" x="0" y="0" width="${W}" height="${H}"><rect id="wordmark-reveal" x="${f(wx - 10)}" y="0" width="${f(W - wx + 10)}" height="${H}" fill="#FFFFFF"/></mask>
</defs>
<g id="shakti-symbol" transform="${g}">
  <g id="hand-self" mask="url(#mSelf)"><path d="${hookSelf}" fill="url(#aSelf)"/></g>
  <g id="hand-circle" mask="url(#mCircle)"><path d="${hookCircle}" fill="url(#aCircle)" fill-opacity="0.88"/></g>
  <circle id="pulse" cx="${SPARK[0]}" cy="${SPARK[1]}" r="${SPARK[2]}" fill="none" stroke="${C.peacockSoft}" stroke-width="3"/>
  <path id="spark" d="${sparkD}" style="fill: var(--spark)" fill="${C.peacockSoft}"/>
  <g id="glass-sheen" clip-path="url(#cSymbol)"><g transform="rotate(18 128 128)"><rect id="sheen-band" x="-40" y="-40" width="90" height="336" fill="url(#aSheen)" opacity="0.9"/></g></g>
</g>
<g mask="url(#mWord)"><g id="wordmark">${textPath('wordmark', wx, baseline, size, '#F5F2FD', ' style="fill: var(--ink)"')}</g></g>`;
  files[`${V3}/logo-animated.svg`] = svg(W, H, body, 'Shakti');
}

for (const [rel, text] of Object.entries(files)) out(rel, text);

// ------------------------------------------------------------ PNG exports --
await png(files[`${V3}/concepts.svg`], 2440, `${V3}/concepts.png`, 1140);
await png(files[`${V3}/symbol-colour.svg`], 512, `${V3}/png/symbol-colour-512.png`);
await png(files[`${V3}/symbol-on-dark.svg`], 512, `${V3}/png/symbol-on-dark-512.png`);
await png(files[`${V3}/symbol-mono-white.svg`], 512, `${V3}/png/symbol-mono-white-512.png`);
await png(files[`${V3}/symbol-mono-black.svg`], 512, `${V3}/png/symbol-mono-black-512.png`);
for (const k of ['horizontal-light', 'horizontal-dark', 'stacked-light', 'stacked-dark']) {
  const t = files[`${V3}/lockup-${k}.svg`];
  const w = Number(/width="(\d+)"/.exec(t)[1]);
  const h = Number(/height="(\d+)"/.exec(t)[1]);
  await png(t, w * 3, `${V3}/png/lockup-${k}.png`, h * 3);
}
await png(files[`${V3}/app-icon-glass.svg`], 1024, `${V3}/app-icon-1024.png`);
await png(files[`${V3}/app-icon-glass-fullbleed.svg`], 1024, `${V3}/app-icon-1024-fullbleed.png`);
await png(files[`${V3}/app-icon-glass-fullbleed.svg`], 512, `${V3}/store/play-icon-512.png`);
// Play requires a 24-bit PNG (no alpha) for the feature graphic.
await sharp(Buffer.from(files[`${V3}/store/feature-graphic-1024x500.svg`]), { density: 144 }).resize(1024, 500).removeAlpha().png({ compressionLevel: 9 }).toFile(join(root, `${V3}/store/feature-graphic-1024x500.png`));
await png(files[`${V3}/social/og-1200x630.svg`], 1200, `${V3}/social/og-1200x630.png`, 630);
const fav = files[`${V3}/favicon/icon.svg`];
for (const sz of [16, 32, 48, 192, 512]) await png(fav, sz, `${V3}/favicon/favicon-${sz}.png`);
await png(files[`${V3}/app-icon-glass.svg`], 180, `${V3}/favicon/apple-touch-icon-180.png`);
// Maskable web icon: full-bleed glass with the symbol inside the 80% safe zone.
await png(svg(1024, 1024, glassIcon({ rx: 0, symbolScale: 0.5 })), 512, `${V3}/favicon/maskable-512.png`);

// favicon.ico with PNG payloads (16, 32, 48).
async function ico(svgText) {
  const sizes = [16, 32, 48];
  const bufs = await Promise.all(sizes.map((s) => sharp(Buffer.from(svgText), { density: (72 * 4 * s) / 256 }).resize(s, s).png().toBuffer()));
  const header = Buffer.alloc(6 + 16 * sizes.length);
  header.writeUInt16LE(0, 0);
  header.writeUInt16LE(1, 2);
  header.writeUInt16LE(sizes.length, 4);
  let offset = header.length;
  sizes.forEach((s, i) => {
    const e = 6 + 16 * i;
    header.writeUInt8(s, e);
    header.writeUInt8(s, e + 1);
    header.writeUInt16LE(1, e + 4);
    header.writeUInt16LE(32, e + 6);
    header.writeUInt32LE(bufs[i].length, e + 8);
    header.writeUInt32LE(offset, e + 12);
    offset += bufs[i].length;
  });
  return Buffer.concat([header, ...bufs]);
}
const icoBuf = await ico(fav);
out(`${V3}/favicon/favicon.ico`, icoBuf);

// --------------------------------------------------------- integrations --
// Website.
out('web/app/icon.svg', fav);
out('web/app/favicon.ico', icoBuf);
await png(files[`${V3}/app-icon-glass.svg`], 180, 'web/app/apple-icon.png');
await png(files[`${V3}/social/og-1200x630.svg`], 1200, 'web/app/opengraph-image.png', 630);
await png(files[`${V3}/social/og-1200x630.svg`], 1200, 'web/public/brand/shakti-opengraph.png', 630);
out('web/public/brand/shakti-horizontal-light.svg', files[`${V3}/lockup-horizontal-light.svg`]);
out('web/public/brand/shakti-horizontal-dark.svg', files[`${V3}/lockup-horizontal-dark.svg`]);
out('web/public/brand/shakti-symbol-white.svg', files[`${V3}/symbol-mono-white.svg`]);
out('web/public/brand/shakti-symbol-colour.svg', files[`${V3}/symbol-colour.svg`]);
out('web/public/brand/shakti-symbol-on-dark.svg', files[`${V3}/symbol-on-dark.svg`]);
out('web/public/brand/shakti-logo-animated.svg', files[`${V3}/logo-animated.svg`]);

// Android: legacy launcher PNGs (rounded glass tile), adaptive vector layers,
// notification icon.
const res = 'app/android/app/src/main/res';
const DENSITIES = { mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 };
const legacy = svg(1024, 1024, `<g transform="translate(38 38) scale(${f(948 / 1024)})">${glassIcon({ rx: 210 })}</g>`);
for (const [d, size] of Object.entries(DENSITIES)) await png(legacy, size, `${res}/mipmap-${d}/ic_launcher.png`);

const vec = (w, vw, body, extra = '') =>
  `<?xml version="1.0" encoding="utf-8"?>\n<!-- Generated by brand/tools/build_logo_v3.mjs. Shakti v3 "Sakhi S". -->\n<vector xmlns:android="http://schemas.android.com/apk/res/android"${extra}\n    android:width="${w}dp" android:height="${w}dp"\n    android:viewportWidth="${vw}" android:viewportHeight="${vw}">\n${body}\n</vector>\n`;
const vgroup = (scale, t, inner) =>
  `  <group android:scaleX="${f(scale)}" android:scaleY="${f(scale)}" android:translateX="${f(t)}" android:translateY="${f(t)}">\n${inner}\n  </group>`;
const vpath = (d, color, alpha = 1) => `    <path android:pathData="${d}" android:fillColor="${color}"${alpha < 1 ? ` android:fillAlpha="${alpha}"` : ''}/>`;
out(
  `${res}/drawable/ic_launcher_foreground.xml`,
  vec(108, 108, vgroup(AD_SCALE, 54 - 128 * AD_SCALE, [vpath(hookCircle, '#FFFFFFFF', 0.78), vpath(hookSelf, '#FFFFFFFF'), vpath(sparkD, '#FFFFFFFF')].join('\n'))),
);
out(`${res}/drawable/ic_launcher_monochrome.xml`, vec(108, 108, vgroup(AD_SCALE, 54 - 128 * AD_SCALE, vpath(mergedD, '#FFFFFFFF'))));
const grad = (type, attrs, stops) =>
  `    <aapt:attr name="android:fillColor">\n      <gradient android:type="${type}" ${attrs}>\n${stops.map(([o, c]) => `        <item android:offset="${o}" android:color="${c}"/>`).join('\n')}\n      </gradient>\n    </aapt:attr>`;
out(
  `${res}/drawable/ic_launcher_background.xml`,
  vec(
    108,
    108,
    [
      `  <path android:pathData="M0 0 H108 V108 H0 Z">\n${grad('linear', 'android:startX="0" android:startY="0" android:endX="108" android:endY="108"', [[0, `#FF${C.jamunLight.slice(1)}`], [0.55, `#FF${C.jamun.slice(1)}`], [1, `#FF${C.jamunNight.slice(1)}`]])}\n  </path>`,
      `  <path android:pathData="M0 0 H108 V108 H0 Z">\n${grad('radial', 'android:centerX="88" android:centerY="96" android:gradientRadius="66"', [[0, `#8C${C.peacockSoft.slice(1)}`], [1, `#00${C.peacockSoft.slice(1)}`]])}\n  </path>`,
      `  <path android:pathData="M0 0 H108 V108 H0 Z">\n${grad('radial', 'android:centerX="20" android:centerY="14" android:gradientRadius="60"', [[0, `#73${C.lilac.slice(1)}`], [1, `#00${C.lilac.slice(1)}`]])}\n  </path>`,
    ].join('\n'),
    '\n    xmlns:aapt="http://schemas.android.com/aapt"',
  ),
);
const NOTIF = 11.5 / MAX_R; // inside the 24 dp viewport with a 0.5 dp margin
if (MAX_R * NOTIF > 12) throw new Error("notification icon exceeds its viewport");
out(`${res}/drawable/ic_stat_shakti.xml`, vec(24, 24, vgroup(NOTIF, 12 - 128 * NOTIF, vpath(mergedD, '#FFFFFFFF')), '\n    android:tint="#FFFFFFFF"'));

// Flutter path data for ShaktiMark.
const dartList = (cub) => {
  const flat = [...cub.start, ...cub.segs.flat()];
  const lines = [];
  for (let i = 0; i < flat.length; i += 12) lines.push('  ' + flat.slice(i, i + 12).map((n) => n.toFixed(2)).join(', ') + ',');
  return lines.join('\n');
};
out(
  'app/lib/core/widgets/shakti_mark_paths.dart',
  `// GENERATED by brand/tools/build_logo_v3.mjs. Do not edit by hand.
//
// Shakti v3 "Sakhi S" symbol on the 256-unit brand grid. Each list holds a
// start point (x, y) followed by cubic segments (c1x, c1y, c2x, c2y, x, y).

/// Upper hand: the user's own strength.
const List<double> kShaktiHandSelf = [
${dartList(cubA)}
];

/// Lower hand: her trusted circle.
const List<double> kShaktiHandCircle = [
${dartList(cubB)}
];

/// The spark: centre x, centre y, radius.
const List<double> kShaktiSpark = [${SPARK.map((n) => n.toFixed(2)).join(', ')}];

/// Ink bounds of the symbol: left, top, right, bottom.
const List<double> kShaktiInk = [${[INK.x0, INK.y0, INK.x1, INK.y1].map((n) => n.toFixed(2)).join(', ')}];
`,
);

// Geometry for other consumers (website LogoMark, video tooling).
out(
  `${V3}/src/geometry.json`,
  JSON.stringify(
    { grid: 256, ink: INK, spark: SPARK, handSelf: hookSelf, handCircle: hookCircle, sparkPath: sparkD, merged: mergedD, centreSelf: strokeA, centreCircle: strokeB, params: G },
    null,
    1,
  ) + '\n',
);

// Contact sheet.
{
  const hl = files[`${V3}/lockup-horizontal-light.svg`];
  const hd = files[`${V3}/lockup-horizontal-dark.svg`];
  const sl = files[`${V3}/lockup-stacked-light.svg`];
  const sd = files[`${V3}/lockup-stacked-dark.svg`];
  const dims = (t) => [Number(/width="(\d+)"/.exec(t)[1]), Number(/height="(\d+)"/.exec(t)[1])];
  const [hw, hh] = dims(hl);
  const [sw, sh] = dims(sl);
  const sheet = svg(
    1400,
    900,
    `<rect width="1400" height="900" fill="${C.paper}"/><rect x="700" width="700" height="900" fill="${C.night}"/>
<g transform="translate(40 40)">${strip(hl)}</g>
<g transform="translate(740 40)">${strip(hd)}</g>
<g transform="translate(${40 + hw + 30} 30) scale(0.62)">${strip(sl)}</g>
<g transform="translate(${740 + hw + 30} 30) scale(0.62)">${strip(sd)}</g>
<g transform="translate(40 260) scale(0.3125)">${glassIcon()}</g>
<g transform="translate(380 260) scale(0.25)">${glassIcon({ rx: 0 })}</g>
<g transform="translate(380 540)"><rect width="128" height="128" rx="64" fill="url(#none)"/></g>
<g transform="translate(740 260) scale(${f(200 / 108)})">${adBg.replace(/id="(\w+)"/g, 'id="c$1"').replace(/url\(#(\w+)\)/g, 'url(#c$1)')}${adFg}</g>
<g transform="translate(980 280) scale(0.6)">${SYM.onDark()}</g>
<g transform="translate(40 620) scale(0.5)">${SYM.colour()}</g>
<g transform="translate(200 640)">${[64, 48, 32, 24, 16].map((z, i) => `<g transform="translate(${i * 80} 0) scale(${f(z / 256)})">${flatTile()}</g>`).join('')}</g>
<g transform="translate(200 740)">${[48, 32, 24, 16].map((z, i) => `<g transform="translate(${i * 70} 0) scale(${f(z / 256)})">${SYM.ink()}</g>`).join('')}</g>
<g transform="translate(760 620)">${[48, 32, 24, 16].map((z, i) => `<g transform="translate(${i * 70} 0) scale(${f(z / 256)})">${SYM.white()}</g>`).join('')}</g>
<g transform="translate(760 720)"><rect width="${f(hw * 0.0 + 600)}" height="1" fill="#3D355F"/></g>
<g transform="translate(760 760)">${textPath('tagline', 0, 40, 40, '#F5F2FD')}</g>
<g transform="translate(760 820)">${textPath('descriptor', 0, 30, 22, '#CCC5E3')}</g>`,
    'Shakti v3 contact sheet',
  );
  void sw;
  void sh;
  void hh;
  await png(sheet, 2800, `${V3}/contact-sheet.png`, 1800);
}

console.log(`Shakti v3: wrote ${Object.keys(files).length} SVG masters, PNG exports, Android, Flutter and web integrations.`);
console.log('Ink bounds', INK, 'spark', SPARK, 'scale', f(K), 'adaptive radius dp', f(MAX_R * AD_SCALE), 'notif radius dp', f(MAX_R * NOTIF));
