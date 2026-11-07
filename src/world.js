import { C } from './palette.js';
import { mulberry32, randRange, TAU } from './util.js';
import {
  px,
  pixelCircle,
  pixelEllipse,
  line,
  dither,
  drawTree,
  drawPine,
  drawRock,
  drawBush,
  drawHerb,
  drawTent,
} from './art.js';

export const WORLD = {
  w: 480,
  h: 270,
  bounds: { x: 20, y: 26, w: 440, h: 220 },
  tent: { x: 196, y: 128, hp: 130, maxHp: 130 },
  campfire: { x: 246, y: 152 },
  spawnDog: { x: 256, y: 174 },
  lanes: [
    [
      { x: 240, y: 10 },
      { x: 242, y: 64 },
      { x: 226, y: 98 },
      { x: 206, y: 118 },
      { x: 201, y: 133 },
    ],
    [
      { x: 240, y: 262 },
      { x: 238, y: 214 },
      { x: 226, y: 182 },
      { x: 208, y: 156 },
      { x: 200, y: 139 },
    ],
    [
      { x: 8, y: 150 },
      { x: 84, y: 149 },
      { x: 132, y: 152 },
      { x: 168, y: 146 },
      { x: 188, y: 140 },
    ],
    [
      { x: 472, y: 150 },
      { x: 402, y: 150 },
      { x: 348, y: 144 },
      { x: 306, y: 138 },
      { x: 268, y: 132 },
      { x: 224, y: 134 },
      { x: 202, y: 136 },
    ],
  ],
  gates: [
    { x: 240, y: 10, lane: 0, name: 'north' },
    { x: 240, y: 262, lane: 1, name: 'south' },
    { x: 8, y: 150, lane: 2, name: 'west' },
    { x: 472, y: 150, lane: 3, name: 'east' },
  ],
  pads: [
    { x: 306, y: 152 },
    { x: 288, y: 199 },
    { x: 240, y: 216 },
    { x: 192, y: 199 },
    { x: 174, y: 152 },
    { x: 240, y: 86 },
    { x: 288, y: 105 },
  ],
  tentAttackPoint: { x: 202, y: 138 },
};

function drawClearing(g, rng) {
  const cx = 242;
  const cy = 156;
  const rx = 94;
  const ry = 66;
  for (let y = -ry; y <= ry; y++) {
    const w = Math.floor(rx * Math.sqrt(Math.max(0, 1 - (y * y) / (ry * ry))));
    const edge = Math.abs(y) / ry;
    for (let x = -w; x <= w; x++) {
      const edgeX = Math.abs(x) / Math.max(1, w);
      if (edgeX > 0.82 && rng() < 0.55) continue;
      if (edge > 0.84 && rng() < 0.5) continue;
      const c = rng() < 0.22 ? C.dirt1 : rng() < 0.5 ? C.dirt2 : C.dirt3;
      g.fillStyle = c;
      g.fillRect(cx + x, cy + y, 1, 1);
    }
  }
  // Worn ring around the fire.
  for (let i = 0; i < 90; i++) {
    const a = rng() * TAU;
    const r = 22 + rng() * 34;
    px(g, cx + Math.cos(a) * r * 1.2, cy + Math.sin(a) * r * 0.8, rng() < 0.3 ? 2 : 1, 1, C.dirt1);
  }
  // Pebbles and ash.
  for (let i = 0; i < 46; i++) {
    const a = rng() * TAU;
    const r = rng() * 85;
    px(
      g,
      cx + Math.cos(a) * r,
      cy + Math.sin(a) * r * 0.65,
      1,
      1,
      rng() < 0.4 ? C.stone2 : C.dirt4,
    );
  }
}

function drawPath(g, points, rng) {
  for (let i = 0; i < points.length - 1; i++) {
    const a = points[i];
    const b = points[i + 1];
    const len = Math.hypot(b.x - a.x, b.y - a.y);
    const steps = Math.ceil(len / 3);
    for (let s = 0; s <= steps; s++) {
      const t = s / steps;
      const x = a.x + (b.x - a.x) * t;
      const y = a.y + (b.y - a.y) * t;
      const w = 7 + Math.sin(t * 9 + i) * 2;
      for (let k = 0; k < 5; k++) {
        const ox = (rng() * 2 - 1) * w;
        const oy = (rng() * 2 - 1) * (w * 0.45);
        const c = rng() < 0.3 ? C.dirt2 : rng() < 0.5 ? C.dirt3 : C.dirt4;
        px(g, x + ox, y + oy, rng() < 0.15 ? 2 : 1, 1, c);
      }
    }
  }
}

function drawLogSeat(g, x, y, flip = 1) {
  px(g, x - 9, y - 3, 18, 5, C.brown0);
  px(g, x - 9, y - 3, 18, 1, C.brown3);
  px(g, x - 8, y - 2, 16, 2, C.brown2);
  px(g, x - 9, y + 1, 18, 2, C.brown1);
  px(g, x + flip * 7, y - 2, 3, 3, C.brown3);
  px(g, x + flip * 8, y - 1, 1, 1, C.brown0);
}

function drawCampDetails(g, rng) {
  drawLogSeat(g, 206, 174, 1);
  drawLogSeat(g, 284, 170, -1);
  // Firewood stack by the tent.
  for (let i = 0; i < 3; i++) {
    line(g, 164, 130 - i * 3, 176, 128 - i * 3, C.brown1, 2);
    px(g, 165, 129 - i * 3, 2, 1, C.brown3);
    px(g, 174, 128 - i * 3, 2, 1, C.brown3);
  }
  // Dog bowl with a bone.
  px(g, 228, 150, 8, 4, C.ink2);
  px(g, 229, 149, 6, 3, C.stone2);
  px(g, 230, 149, 4, 1, C.stone3);
  px(g, 230, 151, 3, 1, C.cream);
  px(g, 233, 151, 2, 1, C.cream);
  // A little marker stone.
  px(g, 152, 162, 4, 6, C.stone1);
  px(g, 153, 161, 3, 5, C.stone2);
  px(g, 153, 162, 1, 3, C.stone3);
  // Ferns & flowers around the clearing.
  for (let i = 0; i < 26; i++) {
    const a = rng() * TAU;
    const r = 74 + rng() * 46;
    const x = 242 + Math.cos(a) * r;
    const y = 156 + Math.sin(a) * r * 0.65;
    if (y < 30 || y > 248 || x < 24 || x > 456) continue;
    if (rng() < 0.55) {
      const color = rng() < 0.5 ? C.cream : rng() < 0.5 ? C.gold : C.purple4;
      px(g, x, y, 1, 1, color);
      px(g, x + 1, y + 1, 1, 1, C.green4);
      if (rng() < 0.4) px(g, x + 2, y, 1, 1, color);
    } else {
      line(g, x, y, x - 3, y - 4, C.fern);
      line(g, x, y, x + 3, y - 4, C.fern);
      line(g, x, y, x, y - 5, C.green5);
    }
  }
}

function drawTreesAndEdge(g, rng) {
  const gates = [
    { x: 240, y: 0, axis: 'v' },
    { x: 480, y: 150, axis: 'h' },
    { x: 240, y: 270, axis: 'v' },
    { x: 0, y: 150, axis: 'h' },
  ];

  const blocked = (x, y) =>
    gates.some((gate) => Math.hypot(gate.x - x, gate.y - y) < 44);

  const addTree = (x, y, scale, variant, golden = false) => {
    if (blocked(x, y)) return;
    if (rng() < 0.3) drawPine(g, x, y, scale * 0.9, variant);
    else drawTree(g, x, y, scale, variant, { golden, mushrooms: rng() < 0.15 });
  };

  for (let x = -14; x < 500; x += 26 + rng() * 10) {
    addTree(x, 20 + rng() * 14, 0.85 + rng() * 0.3, Math.floor(rng() * 9), rng() < 0.12);
    addTree(x + 12, 34 + rng() * 10, 0.7 + rng() * 0.25, Math.floor(rng() * 9));
  }
  for (let x = -14; x < 500; x += 28 + rng() * 12) {
    addTree(x, 262 + rng() * 14, 0.9 + rng() * 0.3, Math.floor(rng() * 9), rng() < 0.1);
  }
  for (let y = 26; y < 260; y += 28 + rng() * 10) {
    addTree(-8 + rng() * 12, y, 0.9 + rng() * 0.35, Math.floor(rng() * 9), rng() < 0.08);
    addTree(488 + rng() * 10, y, 0.9 + rng() * 0.35, Math.floor(rng() * 9), rng() < 0.08);
  }
  // Some deeper silhouette trees for density.
  for (let i = 0; i < 20; i++) {
    const side = Math.floor(rng() * 4);
    let x;
    let y;
    if (side === 0) {
      x = rng() * 480;
      y = 10 + rng() * 10;
    } else if (side === 1) {
      x = rng() * 480;
      y = 258 + rng() * 12;
    } else if (side === 2) {
      x = 2 + rng() * 10;
      y = 30 + rng() * 210;
    } else {
      x = 468 + rng() * 10;
      y = 30 + rng() * 210;
    }
    if (blocked(x, y)) continue;
    drawTree(g, x, y, 0.75 + rng() * 0.2, Math.floor(rng() * 9));
  }
}

function drawGateMarks(g) {
  for (const gate of [
    [240, 18],
    [240, 254],
    [18, 150],
    [462, 150],
  ]) {
    const [x, y] = gate;
    for (let i = 0; i < 14; i++) {
      px(g, x - 8 + Math.random() * 16, y - 4 + Math.random() * 8, 1, 1, C.dirt1);
    }
    px(g, x - 12, y - 5, 3, 2, C.stone1);
    px(g, x + 10, y + 3, 3, 2, C.stone1);
  }
}

export function createWorld(seed = 11) {
  const rng = mulberry32(seed);
  const canvas = document.createElement('canvas');
  canvas.width = WORLD.w;
  canvas.height = WORLD.h;
  const g = canvas.getContext('2d');
  g.imageSmoothingEnabled = false;

  // Grass base
  g.fillStyle = C.green1;
  g.fillRect(0, 0, WORLD.w, WORLD.h);

  // Grass texture
  for (let i = 0; i < 2600; i++) {
    const x = rng() * WORLD.w;
    const y = rng() * WORLD.h;
    const r = rng();
    const color = r < 0.5 ? C.green2 : r < 0.8 ? C.green3 : C.green4;
    g.fillStyle = color;
    g.fillRect(x, y, rng() < 0.16 ? 2 : 1, 1);
  }
  for (let i = 0; i < 22; i++) {
    const x = rng() * WORLD.w;
    const y = rng() * WORLD.h;
    const rx = 8 + rng() * 22;
    const ry = 4 + rng() * 10;
    for (let k = 0; k < 24; k++) {
      const a = rng() * TAU;
      const rr = rng();
      px(g, x + Math.cos(a) * rx * rr, y + Math.sin(a) * ry * rr, 1, 1, C.green0);
    }
  }
  // Fallen leaves
  for (let i = 0; i < 60; i++) {
    const x = 20 + rng() * 440;
    const y = 30 + rng() * 210;
    px(g, x, y, rng() < 0.4 ? 2 : 1, 1, rng() < 0.5 ? C.dirt4 : C.gold3);
  }

  drawClearing(g, rng);
  for (const lane of WORLD.lanes) drawPath(g, lane, rng);

  // Small stones and roots in the clearing
  for (let i = 0; i < 18; i++) {
    const a = rng() * TAU;
    const r = 20 + rng() * 80;
    const x = 242 + Math.cos(a) * r;
    const y = 156 + Math.sin(a) * r * 0.65;
    if (rng() < 0.5) {
      px(g, x, y, 2, 1, C.stone2);
      px(g, x, y, 1, 1, C.stone3);
    } else {
      line(g, x, y, x + 3, y + 1, C.brown1);
      line(g, x + 3, y + 1, x + 5, y, C.brown1);
    }
  }

  drawCampDetails(g, rng);
  drawGateMarks(g);
  drawTreesAndEdge(g, rng);

  const nodes = [];
  const addNode = (type, x, y, variant) => {
    const cfg = {
      wood: { charges: 4, amount: 1, r: 5 },
      stone: { charges: 3, amount: 1, r: 8 },
      berries: { charges: 2, amount: 2, r: 6 },
      herbs: { charges: 2, amount: 1, r: 0 },
    }[type];
    nodes.push({
      type,
      x,
      y,
      variant,
      charges: cfg.charges,
      maxCharges: cfg.charges,
      amount: cfg.amount,
      r: cfg.r,
      shake: 0,
      regrow: 0,
    });
  };

  [
    [86, 74],
    [398, 62],
    [430, 208],
    [64, 206],
    [322, 42],
    [112, 240],
  ].forEach(([x, y], i) => addNode('wood', x, y, i));

  [
    [144, 56],
    [368, 112],
    [416, 246],
    [52, 112],
    [128, 184],
  ].forEach(([x, y], i) => addNode('stone', x, y, i + 20));

  [
    [276, 50],
    [142, 196],
    [346, 58],
    [76, 146],
    [322, 196],
  ].forEach(([x, y], i) => addNode('berries', x, y, i + 40));

  [
    [204, 44],
    [444, 166],
    [58, 238],
    [252, 248],
  ].forEach(([x, y], i) => addNode('herbs', x, y, i + 60));

  const pads = WORLD.pads.map((p) => ({ x: p.x, y: p.y, tower: null }));

  const colliders = nodes
    .filter((n) => n.r > 0)
    .map((n) => ({ kind: 'circle', x: n.x, y: n.y - 2, r: n.r }));
  colliders.push({
    kind: 'rect',
    x: WORLD.tent.x - 28,
    y: WORLD.tent.y - 36,
    w: 56,
    h: 34,
  });
  colliders.push({
    kind: 'circle',
    x: WORLD.campfire.x,
    y: WORLD.campfire.y,
    r: 9,
  });

  const critters = [
    { x: 112, y: 118, homeX: 112, homeY: 118, seed: 1.3 },
    { x: 356, y: 178, homeX: 356, homeY: 178, seed: 3.7 },
    { x: 226, y: 64, homeX: 226, homeY: 64, seed: 5.1 },
  ].map((c) => ({
    ...c,
    vx: 0,
    vy: 0,
    alive: true,
    respawn: 0,
    r: 5,
    hp: 2,
    hurtFlash: 0,
    wanderTimer: 0,
    aliveTime: 0,
  }));

  return {
    bg: canvas,
    nodes,
    pads,
    colliders,
    critters,
    tent: { ...WORLD.tent },
    campfire: { ...WORLD.campfire },
    tentAttackPoint: { ...WORLD.tentAttackPoint },
    gates: WORLD.gates.map((g) => ({ ...g })),
    lanes: WORLD.lanes.map((lane) => lane.map((p) => ({ ...p }))),
  };
}

/** Draw a world resource node at its current state. */
export function drawNode(g, node, t, near) {
  const shakeX = node.shake > 0 ? Math.round(Math.sin(node.shake * 70) * 2) : 0;
  const x = node.x + shakeX;
  const depleted = node.charges <= 0;
  if (node.type === 'wood') {
    if (depleted) {
      // Stump
      px(g, x - 4, node.y - 6, 8, 6, C.brown0);
      px(g, x - 3, node.y - 6, 6, 5, C.brown1);
      px(g, x - 3, node.y - 6, 5, 2, C.brown3);
      px(g, x - 1, node.y - 5, 2, 1, C.brown1);
    } else {
      drawTree(g, x, node.y, node.charges >= 3 ? 1 : 0.9, node.variant, {
        mushrooms: node.variant % 2 === 0,
      });
    }
  } else if (node.type === 'stone') {
    if (depleted) {
      px(g, x - 5, node.y - 3, 10, 3, C.stone1);
      px(g, x - 4, node.y - 3, 7, 2, C.stone2);
    } else {
      drawRock(g, x, node.y, node.charges >= 2 ? 1 : 0.75, node.variant);
    }
  } else if (node.type === 'berries') {
    drawBush(g, x, node.y, !depleted, node.variant);
  } else if (node.type === 'herbs') {
    if (depleted) {
      line(g, x, node.y, x, node.y - 3, C.green1);
      line(g, x, node.y, x - 3, node.y - 2, C.green1);
    } else {
      drawHerb(g, x, node.y, t);
    }
  }
  if (near && !depleted) {
    const pulse = 0.5 + 0.5 * Math.sin(t * 6);
    g.globalAlpha = 0.4 + pulse * 0.4;
    pixelCircle(g, x, node.y - 14, 2, C.cream);
    g.globalAlpha = 1;
  }
}

export function drawTentNode(g, tent, t) {
  drawTent(g, tent.x, tent.y, t, true);
}
