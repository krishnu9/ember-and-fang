import { C } from './palette.js';
import { drawText } from './font.js';
import { TAU } from './util.js';
import { px, pixelCircle } from './art.js';

export function spawnParticles(game, x, y, count, opts = {}) {
  const {
    colors = [C.gold],
    speed = 40,
    speedVar = 30,
    angle = null,
    spread = TAU,
    gravity = 120,
    drag = 0.9,
    life = 0.5,
    lifeVar = 0.3,
    size = 1,
    type = 'spark',
    additive = false,
  } = opts;
  for (let i = 0; i < count; i++) {
    const a = angle === null ? Math.random() * TAU : angle + (Math.random() - 0.5) * spread;
    const sp = speed + (Math.random() - 0.5) * speedVar;
    game.particles.push({
      type,
      x,
      y,
      vx: Math.cos(a) * sp,
      vy: Math.sin(a) * sp,
      gravity,
      drag,
      life: life + Math.random() * lifeVar,
      maxLife: life + lifeVar,
      color: colors[Math.floor(Math.random() * colors.length)],
      size,
      additive,
      seed: Math.random() * 10,
    });
  }
}

export function spawnText(game, text, x, y, color = C.cream, opts = {}) {
  game.floaters.push({
    text,
    x,
    y,
    vy: opts.vy ?? -18,
    life: opts.life ?? 0.8,
    maxLife: opts.life ?? 0.8,
    color,
    scale: opts.scale ?? 1,
    shake: opts.shake ?? 0,
  });
}

export function spawnRing(game, x, y, color = C.gold, radius = 20, speed = 90, life = 0.35) {
  game.particles.push({
    type: 'ring',
    x,
    y,
    vx: 0,
    vy: 0,
    radius: 4,
    maxRadius: radius,
    ringSpeed: speed,
    life,
    maxLife: life,
    color,
  });
}

export function spawnSlash(game, x, y, angle, color = C.white) {
  game.particles.push({
    type: 'slash',
    x,
    y,
    angle,
    life: 0.16,
    maxLife: 0.16,
    color,
  });
}

export function spawnDust(game, x, y, count = 3, color = C.dirt4) {
  spawnParticles(game, x, y, count, {
    colors: [color, C.cream3],
    speed: 18,
    gravity: -10,
    life: 0.35,
    size: 1,
    type: 'dust',
  });
}

export function updateParticles(game, dt) {
  const ps = game.particles;
  for (let i = ps.length - 1; i >= 0; i--) {
    const p = ps[i];
    p.life -= dt;
    if (p.life <= 0) {
      ps.splice(i, 1);
      continue;
    }
    if (p.type === 'ring') {
      p.radius += p.ringSpeed * dt;
      continue;
    }
    if (p.type === 'slash') continue;
    p.x += p.vx * dt;
    p.y += p.vy * dt;
    p.vx *= p.drag;
    p.vy = p.vy * p.drag + p.gravity * dt;
  }

  const fs = game.floaters;
  for (let i = fs.length - 1; i >= 0; i--) {
    const f = fs[i];
    f.life -= dt;
    f.y += f.vy * dt;
    f.vy *= 0.94;
    if (f.life <= 0) fs.splice(i, 1);
  }
}

export function drawParticles(ctx, game) {
  for (const p of game.particles) {
    const a = Math.max(0, p.life / p.maxLife);
    if (p.type === 'ring') {
      ctx.globalAlpha = a * 0.8;
      const steps = Math.max(16, Math.floor(p.radius * 2.5));
      ctx.fillStyle = p.color;
      for (let i = 0; i < steps; i++) {
        const ang = (i / steps) * TAU;
        ctx.fillRect(
          Math.round(p.x + Math.cos(ang) * p.radius),
          Math.round(p.y + Math.sin(ang) * p.radius * 0.85),
          1,
          1,
        );
      }
      ctx.globalAlpha = 1;
      continue;
    }
    if (p.type === 'slash') {
      ctx.globalAlpha = a;
      const radius = 16;
      for (let i = -5; i <= 5; i++) {
        const ang = p.angle + i * 0.13;
        const r = radius + Math.abs(i) * 0.8;
        ctx.fillStyle = p.color;
        ctx.fillRect(
          Math.round(p.x + Math.cos(ang) * r),
          Math.round(p.y + Math.sin(ang) * r),
          i === 0 ? 2 : 1,
          i === 0 ? 2 : 1,
        );
      }
      ctx.globalAlpha = 1;
      continue;
    }
    if (p.type === 'firefly') {
      ctx.globalAlpha = a * 0.25;
      pixelCircle(ctx, p.x, p.y, 3, C.tealGlow);
      ctx.globalAlpha = a * 0.8;
      px(ctx, p.x, p.y, 1, 1, C.ember);
      ctx.globalAlpha = 1;
      continue;
    }
    if (p.type === 'mote') {
      ctx.globalAlpha = a * 0.3;
      pixelCircle(ctx, p.x, p.y, p.size + 1, p.color);
      ctx.globalAlpha = a * 0.9;
      px(ctx, p.x, p.y, p.size, p.size, p.color);
      ctx.globalAlpha = 1;
      continue;
    }
    if (p.type === 'dust') {
      ctx.globalAlpha = a * 0.35;
      pixelCircle(ctx, p.x, p.y, p.size + 1, p.color);
      ctx.globalAlpha = 1;
      continue;
    }
    if (p.type === 'ember') {
      ctx.globalAlpha = a;
      ctx.fillStyle = p.color;
      ctx.fillRect(Math.round(p.x), Math.round(p.y), p.size, p.size);
      ctx.globalAlpha = a * 0.3;
      pixelCircle(ctx, p.x, p.y, 2, C.orange);
      ctx.globalAlpha = 1;
      continue;
    }
    ctx.globalAlpha = a;
    ctx.fillStyle = p.color;
    ctx.fillRect(Math.round(p.x), Math.round(p.y), p.size, p.size);
    ctx.globalAlpha = 1;
  }

  for (const f of game.floaters) {
    const a = Math.min(1, (f.life / f.maxLife) * 2);
    ctx.globalAlpha = a;
    drawText(ctx, f.text, f.x, f.y, f.color, {
      scale: f.scale,
      align: 'center',
      shadow: C.ink,
    });
    ctx.globalAlpha = 1;
  }
}

/** Ambient drifting forest motes/fireflies. */
export function spawnAmbient(game, dt, night) {
  game.ambientTimer -= dt;
  if (game.ambientTimer > 0) return;
  game.ambientTimer = night ? 0.35 + Math.random() * 0.7 : 1.4 + Math.random() * 2;
  const x = 30 + Math.random() * 420;
  const y = 40 + Math.random() * 210;
  const firefly = night || Math.random() < 0.3;
  game.particles.push({
    type: 'firefly',
    x,
    y,
    vx: (Math.random() - 0.5) * 8,
    vy: (Math.random() - 0.5) * 8 - (firefly ? 2 : 0),
    gravity: 0,
    drag: 0.995,
    life: 2.5 + Math.random() * 3,
    maxLife: 5,
    color: firefly ? C.tealGlow : C.cream2,
    size: 1,
    seed: Math.random() * 10,
  });
}
