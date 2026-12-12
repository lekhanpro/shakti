// Frames raw app captures on a plum gradient with captions, and builds the hero.
//
//   node docs/assets/screenshots/frame.mjs <raw-dir>
//
// <raw-dir> holds the PNGs written by app/test/_preview/screenshots_test.dart.
// Needs sharp: set SHARP_PATH to its folder, or install web/ dependencies.
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '../../..');
const require = createRequire(import.meta.url);
const sharp = require(process.env.SHARP_PATH ?? join(root, 'web/node_modules/sharp'));

const raw = process.argv[2];
if (!raw) throw new Error('Usage: node frame.mjs <raw-dir>');
const out = join(here, 'v3');
mkdirSync(out, { recursive: true });
const font = join(root, 'app/assets/fonts/GoogleSansFlex-Variable.ttf');

// name, caption, sub-caption. Captions describe the screen; they promise nothing.
export const shots = [
  ['home-light', 'One tap. Five seconds to cancel.', 'The SOS orb and the glass dock'],
  ['home-dark', 'Calm in the dark, too', 'Light, dark or follow the system'],
  ['sos-countdown-dark', 'A countdown you control', 'Swipe or tap Cancel and nothing is sent'],
  ['sos-countdown-light', 'Started by mistake? Cancel it', 'The countdown length is yours to set'],
  ['sos-active-light', 'Reaching your people', 'SMS handed to Android. Delivery is unconfirmed.'],
  ['sos-active-dark', 'Every channel, on its own', 'A failed upload never holds up the SMS'],
  ['map-light', 'Your places, close by', 'Walking route and one-tap Share ETA'],
  ['map-dark', 'Police, care, a place to pause', 'Nearby places from OpenStreetMap'],
  ['check-on-me', 'Check on me', 'A missed check-in can start the SOS countdown'],
  ['danger-consent', 'Danger listener, consent first', 'On the phone only. Nothing is recorded.'],
  ['danger-test', 'Test it before you rely on it', 'Test detections never start an SOS'],
  ['safe-home', 'Safe Home, behind your PIN', 'A private, encrypted journal, hidden by default'],
  ['ride-safe', 'Ride safe', 'Send the plate before you get in'],
  ['tools-light', 'Every tool, one tap away', 'Walk, ride, check in, fake call and more'],
  ['tools-dark', 'Tools, in the dock', 'Nothing important is more than two taps deep'],
  ['settings-light', 'Your safety, your way', 'Triggers, contacts, places and privacy'],
  ['settings-dark', 'Settings, in dark mode', 'Choose how Shakti responds'],
];

const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

/** White caption text rendered with the app's own font. */
const text = (s, size, weight, width, color = '#FFFFFF', align = 'center') =>
  sharp({
    text: {
      text: `<span foreground="${color}" font_weight="${weight}" size="${size * 1024}">${esc(s)}</span>`,
      font: 'Google Sans Flex',
      fontfile: font,
      rgba: true,
      width,
      align,
      dpi: 72,
    },
  })
    .png()
    .toBuffer({ resolveWithObject: true });

const gradient = (w, h) =>
  Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="0.35" y2="1">
      <stop offset="0" stop-color="#7445DB"/>
      <stop offset="0.45" stop-color="#5E22C7"/>
      <stop offset="1" stop-color="#24105A"/>
    </linearGradient>
    <radialGradient id="r" cx="0.85" cy="0.08" r="0.6">
      <stop offset="0" stop-color="#13A6BA" stop-opacity="0.35"/>
      <stop offset="1" stop-color="#13A6BA" stop-opacity="0"/>
    </radialGradient>
  </defs>
  <rect width="100%" height="100%" fill="url(#g)"/>
  <rect width="100%" height="100%" fill="url(#r)"/>
</svg>`);

/** A capture with rounded corners, a thin rim and a soft shadow. */
async function phone(file, width) {
  const meta = await sharp(file).metadata();
  const height = Math.round((meta.height / meta.width) * width);
  const radius = Math.round(width * 0.075);
  const mask = Buffer.from(
    `<svg width="${width}" height="${height}"><rect width="${width}" height="${height}" rx="${radius}" fill="#fff"/></svg>`,
  );
  const screen = await sharp(file)
    .resize(width, height)
    .composite([{ input: mask, blend: 'dest-in' }])
    .png()
    .toBuffer();
  const pad = 10;
  const rim = Buffer.from(
    `<svg width="${width + pad * 2}" height="${height + pad * 2}">
      <rect x="1" y="1" width="${width + pad * 2 - 2}" height="${height + pad * 2 - 2}" rx="${radius + pad}" fill="#140A33" stroke="#FFFFFF" stroke-opacity="0.22" stroke-width="2"/>
    </svg>`,
  );
  const body = await sharp(rim)
    .composite([{ input: screen, left: pad, top: pad }])
    .png()
    .toBuffer();
  const w = width + pad * 2;
  const h = height + pad * 2;
  const blur = 28;
  const shadow = await sharp(
    Buffer.from(
      `<svg width="${w + blur * 4}" height="${h + blur * 4}"><rect x="${blur * 2}" y="${blur * 2 + 14}" width="${w}" height="${h}" rx="${radius + pad}" fill="#0B0420" fill-opacity="0.55"/></svg>`,
    ),
  )
    .blur(blur)
    .png()
    .toBuffer();
  return { body, shadow, w, h, blur };
}

async function placePhone(composites, file, width, left, top) {
  const p = await phone(file, width);
  composites.push({ input: p.shadow, left: left - p.blur * 2, top: top - p.blur * 2 });
  composites.push({ input: p.body, left, top });
  return p;
}

const save = async (img, path) => {
  await img.png({ palette: true, quality: 90, effort: 10, dither: 0.6 }).toFile(path);
  return statSync(path).size;
};

async function framed([name, title, sub]) {
  const W = 720;
  const H = 1400;
  const composites = [];
  const t = await text(title, 40, 'bold', W - 80);
  const s = await text(sub, 25, 'normal', W - 100, '#E6DCFF');
  composites.push({ input: t.data, left: Math.round((W - t.info.width) / 2), top: 70 });
  composites.push({ input: s.data, left: Math.round((W - s.info.width) / 2), top: 70 + t.info.height + 16 });
  const phoneW = 500;
  await placePhone(composites, join(raw, `${name}.png`), phoneW, Math.round((W - phoneW - 20) / 2), 220);
  const img = sharp(gradient(W, H)).composite(composites);
  return save(img, join(out, `${name}.png`));
}

async function hero() {
  const W = 1600;
  const H = 900;
  const composites = [];
  const lockup = await sharp(readFileSync(join(root, 'brand/v3/lockup-horizontal-dark.svg')), { density: 300 })
    .resize({ width: 470 })
    .png()
    .toBuffer();
  composites.push({ input: lockup, left: 90, top: 250 });
  const tag = await text('Your strength. Your circle.', 44, 'bold', 600, '#FFFFFF', 'left');
  composites.push({ input: tag.data, left: 100, top: 500 });
  const d = await text(
    'A free, open-source Android app that sends your SOS by text message to the people you trust, no internet needed.',
    25,
    'normal',
    560,
    '#E6DCFF',
    'left',
  );
  composites.push({ input: d.data, left: 100, top: 590 });
  const phones = [
    ['sos-active-light', 1300, 140, 270],
    ['home-dark', 1000, 80, 290],
    ['map-light', 720, 140, 270],
  ];
  for (const [name, left, top, width] of phones) {
    await placePhone(composites, join(raw, `${name}.png`), width, left, top);
  }
  const img = sharp(gradient(W, H)).composite(composites);
  return save(img, join(root, 'docs/assets/shakti-v3-hero.png'));
}

let total = 0;
for (const s of shots) {
  const size = await framed(s);
  total += size;
  console.log(`${s[0]}.png ${(size / 1024).toFixed(0)} KB`);
}
const h = await hero();
total += h;
console.log(`hero ${(h / 1024).toFixed(0)} KB, total ${(total / 1024 / 1024).toFixed(2)} MB`);
