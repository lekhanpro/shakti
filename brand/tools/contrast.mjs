// WCAG 2.x contrast check for the Shakti palette.
//
//   node brand/tools/contrast.mjs
//
// Reads the shipped values straight from app/lib/core/theme/tokens.dart and
// web/app/globals.css + web/app/landing.css, so the table cannot drift from
// the code. Prints a Markdown table; exits 1 if any pair misses its threshold.
// Glass rows composite the translucent veil over a worst-case backdrop first.
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..');
const read = (p) => readFileSync(join(root, p), 'utf8');

const dart = {};
for (const [, name, hex] of read('app/lib/core/theme/tokens.dart').matchAll(/static const (\w+) = Color\(0xFF([0-9A-Fa-f]{6})\)/g))
  dart[name] = `#${hex.toUpperCase()}`;
const css = {};
for (const file of ['web/app/globals.css', 'web/app/landing.css'])
  for (const [, name, hex] of read(file).matchAll(/--([\w-]+):\s*(#[0-9a-fA-F]{6})\b/g)) css[name] ??= hex.toUpperCase();

const rgb = (hex) => [0, 2, 4].map((i) => parseInt(hex.slice(1 + i, 3 + i), 16));
const toHex = (c) => `#${c.map((v) => Math.round(v).toString(16).padStart(2, '0')).join('').toUpperCase()}`;
/** `fg` at `alpha` over `bg` (sRGB, as Flutter and browsers composite). */
const over = (fg, alpha, bg) => toHex(rgb(fg).map((v, i) => v * alpha + rgb(bg)[i] * (1 - alpha)));
const lum = (hex) => {
  const c = rgb(hex).map((v) => v / 255).map((v) => (v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4));
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
};
const ratio = (a, b) => {
  const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p);
  return (x + 0.05) / (y + 0.05);
};

// Role maps mirror AppTheme._build (app_theme.dart).
const light = {
  bg: dart.lightBg, surface: dart.lightSurface, surfaceHigh: dart.lightSurfaceHigh,
  textHi: dart.lightTextHi, textMid: dart.lightTextMid, textLo: dart.lightTextLo, strongOutline: dart.lightStrongOutline,
  primary: dart.actionDeep, onPrimary: '#FFFFFF', accentContainer: dart.lightAccentContainer,
  safe: dart.lightSafe, onSafe: '#FFFFFF', safeContainer: dart.lightSafeContainer,
  warn: dart.lightWarn, onWarn: '#FFFFFF', warnContainer: dart.lightWarningContainer,
  info: dart.lightInfo, sosText: dart.sosDeep,
};
const dark = {
  bg: dart.bg, surface: dart.surface, surfaceHigh: dart.surfaceHigh,
  textHi: dart.textHi, textMid: dart.textMid, textLo: dart.textLo, strongOutline: dart.textLo,
  primary: dart.lilac, onPrimary: dart.bg, accentContainer: dart.darkAccentContainer,
  safe: dart.darkSafe, onSafe: dart.bg, safeContainer: dart.darkSafeContainer,
  warn: dart.darkWarn, onWarn: dart.bg, warnContainer: dart.darkWarningContainer,
  info: dart.darkInfo, sosText: dart.sosGlow,
};

const rows = [];
const pair = (mode, fn, f, bn, b, min = 4.5) => rows.push([mode, fn, f, bn, b, min]);
for (const [mode, p] of [['app light', light], ['app dark', dark]]) {
  for (const t of ['textHi', 'textMid', 'textLo', 'primary', 'safe', 'warn', 'info', 'sosText'])
    for (const s of ['bg', 'surface', 'surfaceHigh']) pair(mode, t, p[t], s, p[s]);
  pair(mode, 'onPrimary', p.onPrimary, 'primary', p.primary);
  pair(mode, 'onSafe', p.onSafe, 'safe', p.safe);
  pair(mode, 'onWarn', p.onWarn, 'warn', p.warn);
  pair(mode, 'textHi', p.textHi, 'accentContainer', p.accentContainer);
  pair(mode, 'primary', p.primary, 'accentContainer', p.accentContainer);
  pair(mode, 'safe', p.safe, 'safeContainer', p.safeContainer);
  pair(mode, 'warn', p.warn, 'warnContainer', p.warnContainer);
  pair(mode, 'textHi', p.textHi, 'errorContainer (sos 16%)', over(dart.sos, 0.16, p.surface));
  pair(mode, 'sosText', p.sosText, 'danger pill (sos 9%)', over(dart.sos, 0.09, p.surface));
  pair(mode, 'strongOutline (UI)', p.strongOutline, 'bg', p.bg, 3);
}
pair('app both', 'white', '#FFFFFF', 'sos', dart.sos);
pair('app both', 'white', '#FFFFFF', 'sosDeep', dart.sosDeep);

// Liquid glass. Clear controls use a 57% (light) / 76% (dark) surface veil;
// the dock grades to a 94% veil across its label band (protectText). Worst
// cases: the veil over the darkest or most saturated thing that can scroll
// beneath it (primary fill, SOS rose, pure black / pure white content).
// Rule checked here: on FLOATING clear glass (content can pass beneath) text
// uses textHi; muted ink (textMid, textLo) only sits on the 94% band, on
// in-flow clear cards (which scroll with the page, so their backdrop is the
// ground) or on solid surfaces. Known limit: textMid/textLo on a 57% light
// veil over primary/SOS/black content drops below 4.5:1, hence the rule.
const all = ["textHi", "textMid", "textLo"];
const backs = (p) => ({ primary: p.primary, sos: dart.sos, black: "#000000", white: "#FFFFFF" });
const ground = (p) => ({ ground: p.bg, "surface high": p.surfaceHigh });
for (const [mode, p, a, inks, under] of [
  ["glass light 57% floating", light, 0.57, ["textHi"], backs],
  ["glass dark 76% floating", dark, 0.76, ["textHi"], backs],
  ["glass light 57% in-flow", light, 0.57, all, ground],
  ["glass dark 76% in-flow", dark, 0.76, all, ground],
  ["glass light 94% dock band", light, 0.94, all, backs],
  ["glass dark 94% dock band", dark, 0.94, all, backs],
]) {
  for (const [bn, b] of Object.entries(under(p))) {
    const veil = over(p.surface, a, b);
    for (const ink of inks) pair(mode, ink, p[ink], `veil over ${bn}`, veil);
  }
}

// Website (dark only).
const web = {
  night: css['color-night'], deep: css['color-deep'], panel: css['color-panel'],
  ink: css['color-ink'], ink2: css['color-ink-2'], ink3: css['color-ink-3'],
  actionSoft: css['color-action-soft'], safeSoft: css['color-safe-soft'], warnSoft: css['color-warn-soft'], sosSoft: css['color-sos-soft'],
};
for (const f of ['ink', 'ink2', 'ink3', 'actionSoft', 'safeSoft', 'warnSoft', 'sosSoft'])
  for (const b of ['night', 'deep', 'panel']) pair('web', f, web[f], b, web[b]);
pair('web', 'white', '#FFFFFF', 'action-strong', css['color-action-strong']);
pair('web', 'white', '#FFFFFF', 'action (hover)', css['color-action']);
pair('web', 'pearl ink', '#1D0F45', 'pearl top', '#F8F5FF');
pair('web', 'pearl ink', '#1D0F45', 'pearl bottom', '#DCCDFF');
pair('web', 'night', web.night, 'action-soft', web.actionSoft);
pair('web', 'ink', web.ink, 'glass (deep 42% over plum glow)', over(web.deep, 0.42, css['plum']));

let fail = 0;
console.log('| Context | Foreground | Background | Ratio | Needs | Result |\n|---|---|---|---|---|---|');
for (const [m, fn, f, bn, b, min] of rows) {
  if (!f || !b) throw new Error(`Missing value for ${m} ${fn}/${bn}`);
  const r = ratio(f, b);
  const ok = r >= min;
  if (!ok) fail++;
  console.log(`| ${m} | ${fn} \`${f}\` | ${bn} \`${b}\` | ${r.toFixed(2)}:1 | ${min}:1 | ${ok ? 'Pass' : 'FAIL'} |`);
}
console.log(`\n${rows.length - fail}/${rows.length} pairs pass.`);
process.exitCode = fail ? 1 : 0;
