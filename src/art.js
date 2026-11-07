import { C } from './palette.js';
import { mulberry32, TAU } from './util.js';

export function px(g, x, y, w = 1, h = 1, color = C.white) {
  g.fillStyle = color;
  g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
}

export function pixelCircle(g, cx, cy, r, color) {
  g.fillStyle = color;
  cx = Math.round(cx);
  cy = Math.round(cy);
  for (let y = -r; y <= r; y++) {
    const w = Math.floor(Math.sqrt(r * r - y * y));
    g.fillRect(cx - w, cy + y, w * 2 + 1, 1);
  }
}

export function pixelEllipse(g, cx, cy, rx, ry, color) {
  g.fillStyle = color;
  cx = Math.round(cx);
  cy = Math.round(cy);
  for (let y = -ry; y <= ry; y++) {
    const w = Math.floor(rx * Math.sqrt(Math.max(0, 1 - (y * y) / (ry * ry))));
    g.fillRect(cx - w, cy + y, w * 2 + 1, 1);
  }
}

export function line(g, x0, y0, x1, y1, color, thick = 1) {
  g.fillStyle = color;
  x0 = Math.round(x0);
  y0 = Math.round(y0);
  x1 = Math.round(x1);
  y1 = Math.round(y1);
  const dx = Math.abs(x1 - x0);
  const dy = -Math.abs(y1 - y0);
  const sx = x0 < x1 ? 1 : -1;
  const sy = y0 < y1 ? 1 : -1;
  let err = dx + dy;
  for (let guard = 0; guard < 500; guard++) {
    g.fillRect(x0, y0, thick, thick);
    if (x0 === x1 && y0 === y1) break;
    const e2 = 2 * err;
    if (e2 >= dy) {
      err += dy;
      x0 += sx;
    }
    if (e2 <= dx) {
      err += dx;
      y0 += sy;
    }
  }
}

export function dither(g, x, y, w, h, color, seed = 1, density = 0.35) {
  const rng = mulberry32(seed);
  g.fillStyle = color;
  for (let yy = 0; yy < h; yy++) {
    for (let xx = 0; xx < w; xx++) {
      if (rng() < density) g.fillRect(x + xx, y + yy, 1, 1);
    }
  }
}

function makeSprite(rows, colors) {
  const w = Math.max(...rows.map((r) => r.length));
  const h = rows.length;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const g = canvas.getContext('2d');
  for (let y = 0; y < h; y++) {
    const row = rows[y];
    for (let x = 0; x < row.length; x++) {
      const color = colors[row[x]];
      if (color) {
        g.fillStyle = color;
        g.fillRect(x, y, 1, 1);
      }
    }
  }
  // A pure-white silhouette for hit flashes.
  const white = document.createElement('canvas');
  white.width = w;
  white.height = h;
  const wg = white.getContext('2d');
  wg.drawImage(canvas, 0, 0);
  wg.globalCompositeOperation = 'source-in';
  wg.fillStyle = '#ffffff';
  wg.fillRect(0, 0, w, h);
  canvas.white = white;
  return canvas;
}

const DOG_COLORS = {
  o: C.ink,
  h: C.stone4,
  s: C.stone3,
  d: C.stone1,
  f: C.cream,
  F: C.cream2,
  e: C.ink,
  n: C.ink,
  t: C.red,
  c: C.blue2,
  C: C.blue1,
  b: C.brown1,
  g: C.gold,
};

const DOG_BASE = [
  '....hhhhhhhh....',
  '..hhsssssssshh..',
  '.hsddddddddddsh.',
  '.hssssssssssssh.',
  'oFffffffffffffFo',
  '.fFffffffffffFf.',
  '.fFffeffffeffFf.',
  '.fFffffffffffFf.',
  '.fFfffnnnnfffFf.',
  '..ffffttttffff..',
  '..ocCCCCCCCCco..',
  '.ocCCCCCCCCCCco.',
  'ocCCCCCCCCCCCCco',
  '..oc........co..',
  '..obb......bbo..',
  '..obb......bbo..',
];

const DOG_RUN = [...DOG_BASE];
DOG_RUN[14] = '.obb........bbo.';
DOG_RUN[15] = '.obb........bbo.';

export const SPRITES = {
  dogIdle: makeSprite(DOG_BASE, DOG_COLORS),
  dogRun: makeSprite(DOG_RUN, DOG_COLORS),
};

const SPIDER_BASE = {
  o: C.ink,
  p: C.purple3,
  P: C.purple4,
  R: C.eye,
  L: C.purple1,
};

const SPIDER_A = [
  '..o......o..',
  '.o.o....o.o.',
  'o...o..o...o',
  '.o..oooo..o.',
  '..opPppPpo..',
  '.opPpRRpPpo.',
  '..opPppPpo..',
  '.o..oooo..o.',
  'o...o..o...o',
  '.o.o....o.o.',
];

const SPIDER_B = [
  '...o....o...',
  '..o.o..o.o..',
  '.o...oo...o.',
  '..oooooooo..',
  '..opPppPpo..',
  '.opPpRRpPpo.',
  '..opPppPpo..',
  '.o..oooo..o.',
  '..o.o..o.o..',
  '...o....o...',
];

const SPIDER_PALETTES = {
  crawler: { ...SPIDER_BASE, p: C.purple3, P: C.purple4 },
  runner: { ...SPIDER_BASE, p: C.teal2, P: C.teal, R: C.ember },
  armored: { ...SPIDER_BASE, p: C.stone2, P: C.stone4, R: C.eye },
  boss: { ...SPIDER_BASE, p: '#6b2f43', P: '#a34d5b', R: C.ember },
};

export const SPIDER_SPRITES = {};
for (const [type, palette] of Object.entries(SPIDER_PALETTES)) {
  SPIDER_SPRITES[type] = [makeSprite(SPIDER_A, palette), makeSprite(SPIDER_B, palette)];
}

const RABBIT_COLORS = { o: C.ink, F: C.cream3, f: C.cream, e: C.ink, n: C.red };
const RABBIT = makeSprite(
  [
    '..o...o..',
    '.oFo.oFo.',
    '.oFo.oFo.',
    '.oFoooFo.',
    'oFffffffo',
    'oFfefefFo',
    'oFffffffo',
    '.offfffo.',
  ],
  RABBIT_COLORS,
);

export function blit(g, sprite, x, y, flip = false) {
  const dx = Math.round(x);
  const dy = Math.round(y);
  if (flip) {
    g.save();
    g.translate(dx + sprite.width, dy);
    g.scale(-1, 1);
    g.drawImage(sprite, 0, 0);
    g.restore();
  } else {
    g.drawImage(sprite, dx, dy);
  }
}

/* ------------------------------------------------------------------ */
/* Props                                                              */
/* ------------------------------------------------------------------ */

export function drawTree(g, x, y, scale = 1, variant = 1, opts = {}) {
  const rng = mulberry32(variant * 977 + 13);
  const s = scale;
  const golden = opts.golden;
  g.save();
  g.translate(Math.round(x), Math.round(y));

  g.globalAlpha = 0.28;
  pixelEllipse(g, 0, 0, 14 * s, 5 * s, C.black);
  g.globalAlpha = 1;

  // Trunk
  const tw = Math.max(3, Math.round(5 * s));
  px(g, -Math.floor(tw / 2), -18 * s, tw, 18 * s, C.brown0);
  px(g, -Math.floor(tw / 2) + 1, -17 * s, Math.max(1, tw - 2), 17 * s, C.brown1);
  px(g, -Math.floor(tw / 2) + 2, -16 * s, 1, 15 * s, C.brown2);
  line(g, -tw, -2 * s, -tw - 3 * s, 0, C.brown0);
  line(g, tw, -2 * s, tw + 3 * s, 0, C.brown0);

  const blobs = [
    { dx: -9, dy: -27, r: 10 },
    { dx: 9, dy: -28, r: 11 },
    { dx: 0, dy: -36, r: 12 },
    { dx: -1, dy: -24, r: 12 },
  ];
  const base = golden ? '#4c5a2c' : C.green2;
  const mid = golden ? '#68702e' : C.green3;
  const hi = golden ? '#8f8a3c' : C.green4;
  const hi2 = golden ? '#b5a44c' : C.green5;

  for (const b of blobs) {
    pixelCircle(g, b.dx * s, b.dy * s, Math.round((b.r + 1.2) * s), C.green0);
  }
  for (const b of blobs) {
    pixelCircle(g, b.dx * s, b.dy * s, Math.round(b.r * s), base);
  }
  for (const b of blobs) {
    pixelCircle(
      g,
      (b.dx - 2) * s,
      (b.dy - 2) * s,
      Math.round(b.r * 0.78 * s),
      mid,
    );
  }
  for (const b of blobs.slice(0, 3)) {
    pixelCircle(
      g,
      (b.dx - 4) * s,
      (b.dy - 5) * s,
      Math.round(b.r * 0.42 * s),
      hi,
    );
  }
  // Leafy specks and underside dither.
  for (let i = 0; i < 16 * s; i++) {
    const bx = (rng() * 2 - 1) * 16 * s;
    const by = -24 * s + rng() * 20 * s;
    px(g, bx, by, 1, 1, rng() < 0.5 ? hi2 : C.green1);
  }
  for (let i = 0; i < 12; i++) {
    px(g, (rng() * 2 - 1) * 15 * s, (-14 + rng() * 4) * s, 1, 1, C.green1);
  }
  // Hanging vine
  if (variant % 3 === 0) {
    line(g, 8 * s, -18 * s, 9 * s, -10 * s, C.green1);
    px(g, 9 * s, -10 * s, 2, 1, C.green4);
  }
  if (opts.mushrooms) {
    px(g, -7, -1, 1, 2, C.cream2);
    px(g, -8, -2, 3, 1, C.teal2);
    px(g, -7, -3, 1, 1, C.tealGlow);
  }
  g.restore();
}

export function drawPine(g, x, y, scale = 1, variant = 1) {
  g.save();
  g.translate(Math.round(x), Math.round(y));
  const s = scale;
  g.globalAlpha = 0.25;
  pixelEllipse(g, 0, 0, 11 * s, 4 * s, C.black);
  g.globalAlpha = 1;
  px(g, -1, -8 * s, 3, 8 * s, C.brown1);
  for (let tier = 0; tier < 4; tier++) {
    const ty = -34 * s + tier * 7 * s;
    const half = Math.round((4 + tier * 3.4) * s);
    for (let row = 0; row < 8 * s; row++) {
      const w = Math.round(((row + 1) / (8 * s)) * half);
      px(g, -w, ty + row, w * 2 + 1, 1, C.green1);
    }
    for (let row = 1; row < 8 * s; row++) {
      const w = Math.round(((row + 1) / (8 * s)) * (half - 1));
      px(g, -w + 1, ty + row, w * 2 - 1, 1, tier % 2 ? C.green2 : C.green3);
    }
    for (let i = 0; i < 4; i++) {
      px(g, -half * 0.5 + i * 2 * s, ty + 2 + i, 1, 1, C.green4);
    }
  }
  px(g, 0, -36 * s, 1, 2, C.green2);
  g.restore();
}

export function drawRock(g, x, y, scale = 1, variant = 1) {
  const rng = mulberry32(variant * 51 + 7);
  g.save();
  g.translate(Math.round(x), Math.round(y));
  const s = scale;
  g.globalAlpha = 0.25;
  pixelEllipse(g, 0, 0, 9 * s, 3 * s, C.black);
  g.globalAlpha = 1;
  const rows = [3, 6, 8, 9, 9, 8, 6, 3];
  const h = rows.length;
  for (let i = 0; i < h; i++) {
    const w = Math.round(rows[i] * s);
    px(g, -w, -h * s + i * s, w * 2, s, C.stone0);
  }
  for (let i = 1; i < h; i++) {
    const w = Math.round((rows[i] - 1) * s);
    px(g, -w, -h * s + i * s, w * 2, s, C.stone2);
  }
  for (let i = 1; i < h - 2; i++) {
    const w = Math.round((rows[i] - 3) * s);
    px(g, -w - 2, -h * s + i * s, w, s, C.stone3);
  }
  for (let i = 0; i < 5; i++) {
    px(g, (rng() * 10 - 5) * s, (-4 + rng() * 4) * s, 1, 1, C.moss);
  }
  px(g, -3 * s, -h * s + 2, 2, 1, C.stone4);
  g.restore();
}

export function drawBush(g, x, y, berries = true, variant = 1) {
  const rng = mulberry32(variant * 23 + 3);
  g.save();
  g.translate(Math.round(x), Math.round(y));
  g.globalAlpha = 0.2;
  pixelEllipse(g, 0, 0, 10, 3, C.black);
  g.globalAlpha = 1;
  const blobs = [
    { dx: -6, dy: -7, r: 6 },
    { dx: 5, dy: -8, r: 7 },
    { dx: 0, dy: -11, r: 6 },
  ];
  for (const b of blobs) pixelCircle(g, b.dx, b.dy, b.r + 1, C.green0);
  for (const b of blobs) pixelCircle(g, b.dx, b.dy, b.r, C.green2);
  for (const b of blobs) pixelCircle(g, b.dx - 1, b.dy - 1, b.r - 2, C.green3);
  for (let i = 0; i < 6; i++) {
    px(g, -10 + rng() * 20, -12 + rng() * 6, 1, 1, C.green5);
  }
  if (berries) {
    for (let i = 0; i < 5; i++) {
      const bx = -7 + rng() * 15;
      const by = -10 + rng() * 7;
      px(g, bx, by, 2, 2, C.red2);
      px(g, bx, by, 1, 1, C.red);
    }
  }
  g.restore();
}

export function drawHerb(g, x, y, t = 0) {
  g.save();
  g.translate(Math.round(x), Math.round(y));
  const pulse = 0.5 + 0.5 * Math.sin(t * 3 + x * 0.1);
  g.globalAlpha = 0.18 + pulse * 0.16;
  pixelCircle(g, 0, -7, 8, C.tealGlow);
  g.globalAlpha = 1;
  line(g, 0, 0, 0, -8, C.teal2);
  line(g, 0, -3, -4, -6, C.teal2);
  line(g, 0, -4, 4, -7, C.teal2);
  px(g, -1, -10, 3, 3, C.teal);
  px(g, 0, -10, 1, 1, C.tealGlow);
  px(g, -5, -7, 2, 2, C.teal2);
  px(g, 4, -8, 2, 2, C.teal2);
  px(g, -1, -11, 1, 1, C.white);
  g.restore();
}

export function drawTent(g, x, y, t = 0, sleeping = true) {
  g.save();
  g.translate(Math.round(x), Math.round(y));
  g.globalAlpha = 0.32;
  pixelEllipse(g, 0, 0, 32, 6, C.black);
  g.globalAlpha = 1;

  // Guy ropes and pegs
  line(g, -26, -7, -38, 3, C.cream3);
  line(g, 26, -7, 39, 3, C.cream3);
  px(g, -39, 3, 3, 2, C.brown1);
  px(g, 37, 3, 3, 2, C.brown1);

  // Main A-frame: a warm canvas triangle with lit and shaded faces.
  const height = 46;
  const half = 29;
  for (let row = 0; row < height; row++) {
    const w = Math.max(1, Math.round(((row + 1) / height) * half));
    const yy = -height + row;
    px(g, -w, yy, w * 2, 1, C.cream2);
    px(g, -w, yy, Math.max(1, Math.round(w * 0.6)), 1, C.cream);
    px(g, w - Math.max(1, Math.round(w * 0.3)), yy, Math.max(1, Math.round(w * 0.3)), 1, C.cream3);
    px(g, -w, yy, 1, 1, C.brown1);
    px(g, w - 1, yy, 1, 1, C.brown1);
  }
  // Bottom hem
  for (let row = height - 3; row < height; row++) {
    const w = Math.max(1, Math.round(((row + 1) / height) * half));
    px(g, -w + 1, -height + row, w * 2 - 2, 1, C.green3);
    px(g, -w + 1, -height + row, w * 2 - 2, 1, row === height - 3 ? C.green4 : C.green3);
  }
  // Decorative bands and stitching.
  for (let row = 9; row < 12; row++) {
    const w = Math.max(1, Math.round(((row + 1) / height) * half));
    px(g, -w + 2, -height + row, w * 2 - 4, 1, C.green3);
  }
  for (let i = 0; i < 6; i++) {
    const row = 16 + (i % 2) * 3;
    const w = Math.round(((row + 1) / height) * half);
    px(g, -w + 3 + i * 4, -height + row, 1, 1, C.cream3);
  }
  // A tiny mountain sigil stitched near the peak.
  px(g, -3, -34, 7, 1, C.green3);
  px(g, -2, -33, 2, 1, C.green4);
  px(g, 1, -33, 2, 1, C.green4);
  px(g, 0, -35, 1, 1, C.green4);

  // Entrance tunnel with warm interior.
  for (let row = 20; row < height; row++) {
    const w = Math.max(1, Math.round(((row - 20) / (height - 20)) * 8) + 1);
    px(g, -w, -height + row, w * 2, 1, C.ink2);
  }
  for (let row = 34; row < height; row++) {
    const w = Math.max(1, Math.round(((row - 34) / (height - 34)) * 5) + 1);
    px(g, -w, -height + row, w * 2, 1, C.brown0);
  }
  px(g, -2, -9, 4, 2, C.gold3);
  px(g, -1, -9, 2, 1, C.gold);
  // Open flap folded to one side.
  for (let row = 22; row < height; row++) {
    const w = Math.round(((row - 22) / (height - 22)) * 3) + 1;
    px(g, -8 - w, -height + row, 2, 1, C.cream3);
  }
  line(g, -8, -22, -4, -17, C.brown1);

  if (sleeping) {
    // Sir Rowan's helmet and blanket by the entrance.
    px(g, -4, -14, 8, 4, C.stone2);
    px(g, -3, -15, 7, 2, C.stone3);
    px(g, -3, -13, 7, 1, C.ink);
    px(g, 1, -13, 1, 1, C.stone4);
    px(g, -5, -10, 10, 2, C.cream3);
    px(g, -4, -10, 8, 1, C.red2);
    // Zzz drifting up from the sleeping knight.
    const zf = Math.floor(t * 1.2) % 3;
    const zz = -22 - zf * 4;
    px(g, -13, zz, 4, 1, C.cream2);
    px(g, -11, zz + 1, 2, 1, C.cream2);
    px(g, -13, zz + 2, 4, 1, C.cream2);
    px(g, -6, -26 - ((zf + 1) % 3) * 4, 3, 1, C.cream2);
  }

  // Pole + pennant
  px(g, 0, -height - 1, 1, 5, C.brown1);
  px(g, 1, -height - 1, 6, 4, C.red2);
  px(g, 1, -height - 1, 4, 1, C.red);
  px(g, 2, -height, 2, 1, C.cream3);

  // Lantern
  px(g, 24, -27, 1, 7, C.brown0);
  px(g, 21, -21, 7, 6, C.ink);
  px(g, 22, -20, 5, 4, C.gold3);
  px(g, 23, -20, 3, 3, C.gold);
  px(g, 24, -19, 1, 2, C.ember);
  g.globalAlpha = 0.25;
  pixelCircle(g, 24, -18, 8, C.gold);
  g.globalAlpha = 1;
  g.restore();
}

export function drawCampfire(g, x, y, t, level = 0) {
  g.save();
  g.translate(Math.round(x), Math.round(y));
  // Stone ring
  const stones = [
    [-11, 1],
    [-7, 4],
    [-1, 5],
    [5, 4],
    [10, 1],
    [7, -2],
    [1, -3],
    [-6, -2],
  ];
  for (const [sx, sy] of stones) {
    px(g, sx - 2, sy - 1, 4, 3, C.stone0);
    px(g, sx - 1, sy - 2, 3, 3, C.stone2);
    px(g, sx, sy - 2, 1, 1, C.stone3);
  }
  // Logs
  line(g, -6, 1, 5, -2, C.brown0, 2);
  line(g, -5, -2, 6, 1, C.brown1, 2);
  line(g, -3, 0, -1, 0, C.brown2, 1);
  px(g, -1, -1, 2, 2, C.ink);
  drawFlame(g, 0, 0, t, level);
  g.restore();
}

export function drawFlame(g, x, y, t, level = 0) {
  const h = 10 + level * 2;
  g.save();
  g.translate(Math.round(x), Math.round(y));
  const flick = Math.sin(t * 13) * 1.5 + Math.sin(t * 21.7) * 0.8;
  // Outer flame
  for (let i = 0; i < h; i++) {
    const prog = i / h;
    const w = Math.max(0, Math.round((1 - prog) * (5 + level) + Math.sin(t * 9 + i) * 0.8));
    if (w <= 0) continue;
    px(g, -w + flick * 0.4, -i - 2, w * 2, 1, i > h * 0.55 ? C.orange : C.orange2);
  }
  // Mid flame
  for (let i = 0; i < h - 3; i++) {
    const prog = i / (h - 3);
    const w = Math.max(0, Math.round((1 - prog) * 3.2));
    if (w <= 0) continue;
    px(g, -w, -i - 3, w * 2, 1, C.gold);
  }
  // Hot core
  px(g, -1, -4, 2, 3, C.ember);
  // A couple of rising sparks
  const sparkPhase = (t * 0.8) % 1;
  px(g, 2, -Math.round(h * 0.5) - sparkPhase * 10, 1, 1, C.ember);
  px(g, -2, -Math.round(h * 0.7) - ((sparkPhase + 0.5) % 1) * 8, 1, 1, C.gold);
  g.restore();
}

export function drawPad(g, pad, t, near = false) {
  g.save();
  g.translate(Math.round(pad.x), Math.round(pad.y));
  const pulse = 0.5 + 0.5 * Math.sin(t * 2.2 + pad.x);
  const empty = !pad.tower;

  // Ground shadow
  g.globalAlpha = 0.45;
  pixelEllipse(g, 0, 2, 16, 6, C.black);
  g.globalAlpha = 1;

  // Trodden dirt clearing
  pixelEllipse(g, 0, 1, 15, 6, C.dirt0);
  pixelEllipse(g, 0, 0, 15, 6, C.stone0);
  pixelEllipse(g, 0, 0, 14, 5, C.stone1);
  pixelEllipse(g, 0, 0, 12, 4, C.dirt1);
  pixelEllipse(g, 0, -1, 10, 3, C.dirt2);

  // Chipped stones dotted around the ring
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * TAU + 0.16;
    const sx = Math.round(Math.cos(a) * 12.5) - 1;
    const sy = Math.round(Math.sin(a) * 4.5);
    const w = i % 3 === 0 ? 3 : 2;
    px(g, sx, sy, w, 1, C.stone2);
    px(g, sx, sy, w - 1, 1, C.stone3);
    if (i % 2 === 0) px(g, sx, sy + 1, w, 1, C.stone0);
  }

  if (empty) {
    // Carved rune ring (outline only, so it reads as a circle not a blob)
    g.globalAlpha = 0.3 + pulse * 0.25;
    for (let y = -3; y <= 3; y++) {
      const w = Math.floor(8 * Math.sqrt(Math.max(0, 1 - (y * y) / 9)));
      px(g, -w, y, 1, 1, C.gold3);
      px(g, w, y, 1, 1, C.gold3);
    }
    g.globalAlpha = 0.45 + pulse * 0.35;
    for (let i = 0; i < 8; i++) {
      const a = t * 0.3 + (i / 8) * TAU;
      px(g, Math.round(Math.cos(a) * 8), Math.round(Math.sin(a) * 3), 1, 1, C.gold2);
    }
    g.globalAlpha = 1;

    // Wooden build sign with a hammer
    // post
    px(g, 6, -15, 3, 16, C.brown0);
    px(g, 6, -15, 2, 15, C.brown2);
    px(g, 7, -14, 1, 13, C.brown3);
    px(g, 4, 0, 7, 2, C.brown0);
    // board
    px(g, -4, -23, 15, 9, C.brown0);
    px(g, -3, -23, 13, 1, C.brown3);
    px(g, -3, -22, 13, 7, C.brown1);
    px(g, -2, -21, 11, 5, C.dirt3);
    px(g, -2, -21, 11, 1, C.dirt5);
    px(g, -2, -17, 11, 1, C.dirt0);
    // gold trim
    px(g, -2, -21, 11, 1, C.gold3);
    px(g, -2, -17, 11, 1, C.gold3);
    px(g, -2, -21, 1, 5, C.gold3);
    px(g, 8, -21, 1, 5, C.gold3);
    // hammer painted on the board
    px(g, 0, -21, 6, 2, C.gold);
    px(g, 0, -21, 6, 1, C.ember);
    px(g, 2, -19, 1, 3, C.gold2);
  }

  if (near) {
    g.globalAlpha = 0.5 + pulse * 0.35;
    pixelEllipse(g, 0, 0, 16, 7, C.gold);
    g.globalAlpha = 1;
  }
  g.restore();
}

/* ------------------------------------------------------------------ */
/* Towers                                                             */
/* ------------------------------------------------------------------ */

export function drawTower(g, tower, t) {
  const x = tower.x;
  const y = tower.y;
  g.save();
  g.translate(Math.round(x), Math.round(y));
  g.globalAlpha = 0.3;
  pixelEllipse(g, 0, 2, 11, 4, C.black);
  g.globalAlpha = 1;

  if (tower.type === 'arrow') {
    const h = 22 + tower.level * 3;
    px(g, -2, -h, 4, h, C.brown0);
    px(g, -1, -h + 1, 2, h - 1, C.brown2);
    px(g, -1, -h + 1, 1, h - 1, C.brown3);
    line(g, -2, -h + 6, 2, -h + 2, C.brown1);
    // Platform
    px(g, -8, -h - 3, 16, 3, C.brown0);
    px(g, -7, -h - 4, 14, 3, C.brown2);
    px(g, -7, -h - 4, 14, 1, C.brown3);
    for (let i = 0; i < 3; i++) px(g, -8, -h - 4 + i * 2, 1, 2, C.brown1);
    // Ballista
    px(g, -5, -h - 8, 10, 5, C.brown0);
    px(g, -4, -h - 8, 8, 4, C.brown2);
    px(g, -2, -h - 9, 4, 2, C.brown3);
    px(g, -6, -h - 6, 12, 1, C.brown1);
    px(g, 0, -h - 9, 1, 6, C.stone3);
    // Bolt
    px(g, -2, -h - 7, 9, 1, C.cream2);
    px(g, 6, -h - 8, 2, 3, C.stone3);
    for (let i = 0; i < tower.level; i++) {
      px(g, -4 + i * 4, -h - 1, 2, 2, C.gold);
    }
    // Pennant
    px(g, 5, -h - 13, 1, 6, C.brown0);
    const flap = Math.sin(t * 4) > 0 ? 0 : 1;
    px(g, 6, -h - 13 + flap, 5, 2, C.red2);
    px(g, 6, -h - 13 + flap, 3, 1, C.red);
    if (tower.flash > 0) {
      px(g, 4, -h - 6, 3, 1, C.ember);
      px(g, 6, -h - 7, 1, 3, C.ember);
    }
  } else if (tower.type === 'bramble') {
    const s = 1 + tower.level * 0.08;
    g.scale(s, s);
    const rng = mulberry32(31);
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * TAU;
      const r = 6 + rng() * 5;
      line(g, 0, 0, Math.cos(a) * r, Math.sin(a) * r * 0.5 - 3, C.green1);
    }
    pixelEllipse(g, 0, -1, 10, 5, C.green0);
    pixelEllipse(g, 0, -2, 8, 4, C.green2);
    pixelEllipse(g, -2, -3, 5, 3, C.green3);
    for (let i = 0; i < 8; i++) {
      const a = rng() * TAU;
      const r = 5 + rng() * 5;
      const tx = Math.cos(a) * r;
      const ty = Math.sin(a) * r * 0.5 - 4;
      line(g, tx, ty, tx + Math.cos(a) * 4, ty - 2 - rng() * 2, C.stone3);
      px(g, tx + Math.cos(a) * 4, ty - 2, 1, 1, C.cream3);
    }
    const pulse = 0.4 + 0.3 * Math.sin(t * 2.4);
    g.globalAlpha = pulse;
    for (let i = 0; i < 3; i++) {
      const a = t * 0.6 + (i / 3) * TAU;
      px(g, Math.cos(a) * 9, Math.sin(a) * 4 - 4, 2, 2, C.purple4);
    }
    g.globalAlpha = 1;
    for (let i = 0; i < tower.level; i++) {
      px(g, -4 + i * 4, 0, 2, 1, C.gold);
    }
  } else if (tower.type === 'brazier') {
    const h = 13 + tower.level * 2;
    // Legs
    line(g, -5, 0, -2, -h + 2, C.stone1, 2);
    line(g, 5, 0, 2, -h + 2, C.stone1, 2);
    line(g, 0, 1, 0, -h + 2, C.stone1);
    px(g, -7, -h, 14, 4, C.stone0);
    px(g, -6, -h - 1, 12, 4, C.stone2);
    px(g, -6, -h - 1, 12, 1, C.stone3);
    px(g, -4, -h - 2, 8, 1, C.ink);
    // Coals
    px(g, -4, -h - 1, 8, 1, C.orange2);
    px(g, -2, -h - 1, 4, 1, C.gold);
    drawFlame(g, 0, -h - 1, t + tower.x * 0.1, tower.level + 1);
    for (let i = 0; i < tower.level; i++) {
      px(g, -4 + i * 4, 5, 2, 2, C.gold);
    }
  }
  g.restore();

  if (tower.hp < tower.maxHp) {
    const w = 16;
    const pct = Math.max(0, tower.hp / tower.maxHp);
    px(g, x - w / 2 - 1, y - 46, w + 2, 4, C.ink);
    px(g, x - w / 2, y - 45, Math.round(w * pct), 2, pct > 0.4 ? C.green4 : C.red);
  }
}

/* ------------------------------------------------------------------ */
/* Characters                                                         */
/* ------------------------------------------------------------------ */

export function drawDog(g, dog, t) {
  const bob = dog.moving ? (Math.floor(t * 10) % 2 ? -1 : 0) : Math.sin(t * 2.2) > 0 ? 0 : -1;
  g.save();
  g.translate(Math.round(dog.x), Math.round(dog.y));
  g.globalAlpha = 0.3;
  pixelEllipse(g, 0, 1, 7, 2, C.black);
  g.globalAlpha = 1;

  if (dog.ko > 0) {
    g.globalAlpha = 0.8;
    g.translate(0, 2);
    g.rotate(Math.PI / 2);
    blit(g, SPRITES.dogIdle, -8, -16);
    g.globalAlpha = 1;
    g.restore();
    // little dizzy stars
    for (let i = 0; i < 3; i++) {
      const a = t * 3 + (i / 3) * TAU;
      px(g, dog.x + Math.cos(a) * 8, dog.y - 18 + Math.sin(a) * 2, 2, 2, C.gold);
    }
    return;
  }

  g.translate(0, bob);
  const blink = dog.hurtFlash > 0.35;
  if (dog.dash > 0) {
    for (let i = 1; i <= 3; i++) {
      g.globalAlpha = 0.22 * (4 - i) * 0.5;
      blit(g, SPRITES.dogIdle, -dog.facing * i * 5 - 8, -16, dog.facing < 0);
      g.globalAlpha = 1;
    }
  }
  const frame = dog.moving ? SPRITES.dogRun : SPRITES.dogIdle;
  blit(g, frame, -8, -16, dog.facing < 0);
  if (blink) {
    g.globalAlpha = 0.7;
    blit(g, frame.white, -8, -16, dog.facing < 0);
    g.globalAlpha = 1;
  }
  // Upgrade accents: a gold pauldron and a tiny glowing blade.
  if (dog.weaponLevel > 0) {
    px(g, dog.facing < 0 ? -8 : 6, -7, 2, 2, C.gold);
    px(g, dog.facing < 0 ? -9 : 7, -11, 1, 4, dog.weaponLevel > 1 ? C.tealGlow : C.stone4);
    px(g, dog.facing < 0 ? -8 : 6, -12, 1, 1, C.gold2);
  }
  if (dog.levelArmor > 0) {
    px(g, dog.facing < 0 ? -7 : 5, -5, 3, 1, C.stone3);
  }
  if (dog.invuln > 0 && Math.floor(t * 14) % 2 === 0) {
    g.globalAlpha = 0.45;
    blit(g, frame.white, -8, -16, dog.facing < 0);
    g.globalAlpha = 1;
  }
  g.restore();
}

export function drawSpider(g, e, t) {
  const scale = e.type === 'boss' ? 2 : 1;
  const bob = Math.floor(t * 8 + e.seed) % 2;
  const frames = SPIDER_SPRITES[e.type] || SPIDER_SPRITES.crawler;
  const sprite = frames[bob];
  g.save();
  g.translate(Math.round(e.x), Math.round(e.y));
  g.globalAlpha = 0.3;
  pixelEllipse(g, 0, 1, 7 * scale, 2.5 * scale, C.black);
  g.globalAlpha = 1;
  if (e.stun > 0) g.globalAlpha = 0.8;
  const flip = e.vx < -2;
  if (scale === 2) {
    g.scale(2, 2);
    blit(g, sprite, -6, -10, flip);
  } else {
    blit(g, sprite, -6, -10, flip);
  }
  g.globalAlpha = 1;
  if (e.flash > 0.05) {
    g.globalAlpha = 0.75;
    if (scale === 2) {
      g.save();
      g.scale(2, 2);
      blit(g, sprite.white, -6, -10, flip);
      g.restore();
    } else {
      blit(g, sprite.white, -6, -10, flip);
    }
    g.globalAlpha = 1;
  }
  if (e.slowTimer > 0) {
    px(g, -5 * scale, -9 * scale, 2, 1, C.blue4);
    px(g, 3 * scale, -6 * scale, 1, 1, C.blue4);
  }
  if (e.burnTimer > 0) {
    px(g, -2 * scale, -10 * scale, 1, 1, C.ember);
    px(g, 3 * scale, -11 * scale, 1, 1, C.orange);
  }
  if (e.stun > 0) {
    for (let i = 0; i < 3; i++) {
      const a = t * 8 + (i / 3) * TAU;
      px(g, Math.cos(a) * 8 * scale, -13 * scale + Math.sin(a) * 2, 1, 1, C.gold);
    }
  }
  if (e.type === 'boss') {
    // Bone crown
    px(g, -9, -24, 3, 2, C.cream2);
    px(g, 0, -26, 3, 2, C.cream2);
    px(g, 8, -24, 3, 2, C.cream2);
    px(g, -10, -22, 20, 2, C.cream3);
  }
  g.restore();

  // Health bar
  if (e.hp < e.maxHp || e.type === 'armored' || e.type === 'boss') {
    const w = e.type === 'boss' ? 40 : 16;
    const pct = Math.max(0, e.hp / e.maxHp);
    const yy = e.y - (e.type === 'boss' ? 34 : 17);
    px(g, e.x - w / 2 - 1, yy, w + 2, 4, C.ink);
    px(g, e.x - w / 2, yy + 1, Math.round(w * pct), 2, e.type === 'boss' ? C.red : C.eye);
  }
}

export function drawRabbit(g, r, t) {
  const hop = Math.abs(Math.sin(t * 3 + r.seed)) > 0.65;
  g.save();
  g.translate(Math.round(r.x), Math.round(r.y) - (hop ? 2 : 0));
  g.globalAlpha = 0.22;
  pixelEllipse(g, 0, 2, 5, 2, C.black);
  g.globalAlpha = 1;
  blit(g, RABBIT, -4, -8, r.vx < 0);
  if (r.hurtFlash > 0) {
    g.globalAlpha = 0.7;
    blit(g, RABBIT.white, -4, -8, r.vx < 0);
    g.globalAlpha = 1;
  }
  g.restore();
}

export function drawPickup(g, p, t) {
  const bob = Math.sin(t * 4 + p.x) * 1.5;
  g.save();
  g.translate(Math.round(p.x), Math.round(p.y + bob));
  g.globalAlpha = 0.25;
  pixelEllipse(g, 0, 5, 4, 2, C.black);
  g.globalAlpha = 1;
  if (p.kind === 'meat') {
    px(g, -2, -4, 4, 4, C.brown1);
    px(g, -1, -3, 2, 2, C.brown2);
    px(g, 2, 0, 3, 2, C.cream2);
    px(g, 4, 1, 2, 1, C.cream);
    px(g, -2, -4, 1, 1, C.cream3);
  } else if (p.kind === 'berry') {
    px(g, -2, -2, 2, 2, C.red);
    px(g, 1, -1, 2, 2, C.red2);
    px(g, 0, -4, 3, 2, C.green4);
  } else if (p.kind === 'herb') {
    px(g, 0, -4, 1, 5, C.teal2);
    px(g, -2, -3, 2, 1, C.teal);
    px(g, 1, -4, 2, 1, C.tealGlow);
  } else if (p.kind === 'stone') {
    px(g, -3, -2, 6, 4, C.stone0);
    px(g, -2, -3, 4, 3, C.stone2);
    px(g, -1, -3, 2, 1, C.stone3);
  }
  g.restore();
}

/* ------------------------------------------------------------------ */
/* Icons & UI bits                                                    */
/* ------------------------------------------------------------------ */

const ICONS = {
  wood: {
    p: C.brown0,
    b: C.brown2,
    B: C.brown3,
    rows: ['.......', '..ppp..', '.pbbbB.', 'pbBBbbp', 'pbBBbbp', '.pbbbB.', '..ppp..'],
  },
  stone: {
    p: C.stone0,
    b: C.stone2,
    B: C.stone3,
    rows: ['.......', '..ppp..', '.pbBBp.', 'pbBBbbp', 'pbbbbbp', '.pbbbp.', '..ppp..'],
  },
  berries: {
    p: C.ink,
    r: C.red,
    R: C.red2,
    g: C.green4,
    G: C.green5,
    rows: ['...g...', '..gGg..', '...g...', '..ppp..', '.prRrp.', 'prRrRrp', '.ppppp.'],
  },
  herbs: {
    p: C.teal2,
    t: C.teal,
    T: C.tealGlow,
    s: C.green4,
    rows: ['...T...', '..tTt..', '.stTts.', '..sts..', '...s...', '...s...', '..sss..'],
  },
  meat: {
    p: C.ink,
    b: C.brown1,
    B: C.brown3,
    w: C.cream2,
    W: C.cream,
    rows: ['.......', '..ppp..', '.pbBbp.', 'pbWBBbp', '.pbBbp.', '..ppp..', '.......'],
  },
  heart: {
    p: C.ink,
    r: C.red,
    R: C.red,
    rows: ['.......', '.pp.pp.', 'prrprrp', 'prrrrrp', '.prrrp.', '..prp..', '...p...'],
  },
  heartEmpty: {
    p: C.ink3,
    r: C.red3,
    R: C.red3,
    rows: ['.......', '.pp.pp.', 'prrprrp', 'prrrrrp', '.prrrp.', '..prp..', '...p...'],
  },
  sword: {
    p: C.ink,
    w: C.stone4,
    W: C.white,
    g: C.gold,
    rows: ['.....p.', '....pwp', '...pwp.', '..pwp..', '.pwp...', 'pgwp...', 'pp.....'],
  },
  shield: {
    p: C.ink,
    s: C.stone2,
    S: C.stone3,
    g: C.gold,
    rows: ['.ppppp.', 'psSSSsp', 'psSgSsp', 'psSSSsp', '.psSsp.', '..psp..', '...p...'],
  },
  fire: {
    p: C.orange2,
    o: C.orange,
    g: C.gold,
    e: C.ember,
    rows: ['...p...', '..pop..', '.pogop.', '.pogep.', 'ppogopp', '.pooop.', '..ppp..'],
  },
  sun: {
    g: C.gold,
    e: C.ember,
    rows: ['...g...', '.g.e.g.', '..eee..', 'geeeegg', '..eee..', '.g.e.g.', '...g...'],
  },
  moon: {
    c: C.cream2,
    C: C.cream,
    k: C.cream3,
    rows: ['..CCC..', '.CCCCC.', 'CCCCCCC', 'CCkCCCC', 'CCCCCCC', '.CCCCC.', '..CCC..'],
  },
  clock: {
    p: C.cream3,
    c: C.cream,
    k: C.ink,
    rows: ['..ppp..', '.pcccp.', 'pcckccp', 'pcckccp', 'pcckkcp', '.pcccp.', '..ppp..'],
  },
  skull: {
    p: C.ink,
    b: C.cream2,
    k: C.ink,
    rows: ['..ppp..', '.pbbbp.', 'pbkbkbp', 'pbbbbbp', '.pbpbp.', '..p.p..', '.......'],
  },
  paw: {
    p: C.cream2,
    rows: ['.......', '.p.p.p.', '..p.p..', '.ppppp.', 'ppppppp', 'ppppppp', '.ppppp.'],
  },
  bag: {
    p: C.ink,
    b: C.brown2,
    B: C.brown3,
    g: C.gold,
    rows: ['..ppp..', '.p.g.p.', 'pbbbbbp', 'pbBBbbp', 'pbBBbbp', 'pbbbbbp', '.ppppp.'],
  },
};

const ICON_CACHE = {};

function iconSprite(name) {
  if (ICON_CACHE[name]) return ICON_CACHE[name];
  const def = ICONS[name];
  if (!def) return null;
  const canvas = document.createElement('canvas');
  canvas.width = 7;
  canvas.height = 7;
  const g = canvas.getContext('2d');
  for (let y = 0; y < 7; y++) {
    const row = def.rows[y] || '';
    for (let x = 0; x < row.length; x++) {
      const color = def[row[x]];
      if (color) {
        g.fillStyle = color;
        g.fillRect(x, y, 1, 1);
      }
    }
  }
  ICON_CACHE[name] = canvas;
  return canvas;
}

export function drawIcon(g, name, x, y, scale = 1) {
  const sprite = iconSprite(name);
  if (!sprite) return;
  if (scale === 1) g.drawImage(sprite, Math.round(x), Math.round(y));
  else g.drawImage(sprite, Math.round(x), Math.round(y), 7 * scale, 7 * scale);
}

export function drawResource(g, kind, x, y, amount, opts = {}) {
  drawIcon(g, kind, x, y, 1);
  const color = opts.color || C.cream;
  // Numbers are drawn by the UI module to keep font imports one-way.
  return 7;
}

export function drawArrow(g, x, y, angle) {
  g.save();
  g.translate(Math.round(x), Math.round(y));
  g.rotate(angle);
  px(g, -4, 0, 6, 1, C.cream2);
  px(g, 2, -1, 2, 3, C.stone3);
  px(g, -5, -1, 2, 1, C.red2);
  px(g, -5, 1, 2, 1, C.red2);
  g.restore();
}

export function drawFireball(g, x, y, t) {
  g.save();
  g.translate(Math.round(x), Math.round(y));
  const p = Math.sin(t * 20) * 0.5 + 1;
  g.globalAlpha = 0.35;
  pixelCircle(g, 0, 0, 5 * p, C.orange);
  g.globalAlpha = 1;
  pixelCircle(g, 0, 0, 3, C.orange2);
  pixelCircle(g, 0, 0, 2, C.gold);
  px(g, -1, -1, 2, 2, C.ember);
  g.restore();
}

export function drawHealingGlow(g, x, y, t) {
  g.save();
  g.globalAlpha = 0.25 + 0.1 * Math.sin(t * 5);
  pixelCircle(g, x, y, 6, C.tealGlow);
  g.globalAlpha = 1;
  px(g, x - 1, y - 4, 2, 8, C.teal);
  px(g, x - 4, y - 1, 8, 2, C.teal);
  g.restore();
}

export { RABBIT, RABBIT_COLORS };
