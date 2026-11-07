export const TAU = Math.PI * 2;

export const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
export const lerp = (a, b, t) => a + (b - a) * t;
export const invLerp = (a, b, v) => clamp((v - a) / (b - a), 0, 1);
export const approach = (v, target, delta) =>
  v < target ? Math.min(v + delta, target) : Math.max(v - delta, target);

export const dist = (ax, ay, bx, by) => Math.hypot(bx - ax, by - ay);
export const dist2 = (ax, ay, bx, by) => {
  const dx = bx - ax;
  const dy = by - ay;
  return dx * dx + dy * dy;
};

export function angleDiff(a, b) {
  let d = (b - a) % TAU;
  if (d > Math.PI) d -= TAU;
  if (d < -Math.PI) d += TAU;
  return d;
}

export function mulberry32(seed) {
  let a = seed >>> 0;
  return function rng() {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function pick(rng, arr) {
  return arr[Math.floor(rng() * arr.length)];
}

export function randRange(rng, a, b) {
  return a + rng() * (b - a);
}

export const easeOutCubic = (t) => 1 - Math.pow(1 - t, 3);
export const easeInCubic = (t) => t * t * t;
export const easeOutBack = (t) => {
  const c1 = 1.70158;
  const c3 = c1 + 1;
  return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2);
};

/** True when a circle overlaps an axis-aligned rectangle. */
export function circleRect(cx, cy, r, rx, ry, rw, rh) {
  const nx = clamp(cx, rx, rx + rw);
  const ny = clamp(cy, ry, ry + rh);
  return dist2(cx, cy, nx, ny) < r * r;
}

/** Resolve a circle against a list of colliders, axis-by-axis. */
export function moveCircle(entity, dx, dy, colliders, bounds) {
  const r = entity.r || 6;
  let x = entity.x;
  let y = entity.y;

  x += dx;
  if (bounds) x = clamp(x, bounds.x + r, bounds.x + bounds.w - r);
  for (const c of colliders) {
    if (c.kind === 'rect') {
      if (circleRect(x, y, r, c.x, c.y, c.w, c.h)) {
        x -= dx;
        break;
      }
    } else if (dist2(x, y, c.x, c.y) < (r + c.r) * (r + c.r)) {
      x -= dx;
      break;
    }
  }

  y += dy;
  if (bounds) y = clamp(y, bounds.y + r, bounds.y + bounds.h - r);
  for (const c of colliders) {
    if (c.kind === 'rect') {
      if (circleRect(x, y, r, c.x, c.y, c.w, c.h)) {
        y -= dy;
        break;
      }
    } else if (dist2(x, y, c.x, c.y) < (r + c.r) * (r + c.r)) {
      y -= dy;
      break;
    }
  }

  entity.x = x;
  entity.y = y;
}

export function pointInRect(px, py, r) {
  return px >= r.x && px <= r.x + r.w && py >= r.y && py <= r.y + r.h;
}

export function shortNum(n) {
  if (n >= 1000) return `${(n / 1000).toFixed(n >= 10000 ? 0 : 1)}K`;
  return String(Math.round(n));
}
