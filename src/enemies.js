import { C } from './palette.js';
import { dist, clamp } from './util.js';
import { spawnParticles, spawnText, spawnRing } from './particles.js';
import { drawSpider } from './art.js';

let nextUid = 1;

export const ENEMY_TYPES = {
  crawler: {
    name: 'Crawler',
    hp: 30,
    speed: 25,
    dmg: 7,
    r: 6,
    armor: 0,
    bounty: 1,
  },
  runner: {
    name: 'Skitterer',
    hp: 18,
    speed: 44,
    dmg: 5,
    r: 5,
    armor: 0,
    bounty: 1,
  },
  armored: {
    name: 'Carapace',
    hp: 92,
    speed: 16,
    dmg: 10,
    r: 8,
    armor: 3,
    bounty: 2,
  },
  boss: {
    name: 'The Widow',
    hp: 460,
    speed: 13,
    dmg: 20,
    r: 12,
    armor: 4,
    bounty: 8,
  },
};

export function createEnemy(game, type, laneIndex, x, y) {
  const cfg = ENEMY_TYPES[type];
  const night = Math.max(1, game.day);
  const hpMul = Math.pow(1.16, night - 1) * (type === 'boss' ? Math.pow(1.1, night - 1) : 1);
  const speedMul = Math.min(1.25, 1 + (night - 1) * 0.02);
  const lane = game.world.lanes[laneIndex] || game.world.lanes[0];
  const start = lane[0];
  return {
    uid: nextUid++,
    type,
    x: x ?? start.x,
    y: y ?? start.y,
    r: cfg.r,
    laneIndex,
    wpIndex: 1,
    hp: cfg.hp * hpMul,
    maxHp: cfg.hp * hpMul,
    speed: cfg.speed * speedMul,
    dmg: cfg.dmg * (1 + (night - 1) * 0.05),
    armor: cfg.armor,
    bounty: cfg.bounty,
    vx: 0,
    vy: 0,
    knockX: 0,
    knockY: 0,
    flash: 0,
    stun: 0,
    slowTimer: 0,
    slowMul: 1,
    burnTimer: 0,
    burnDps: 0,
    attackCd: 0.6 + Math.random() * 0.5,
    localCd: 0,
    dead: false,
    seed: Math.random() * 10,
    atTent: false,
    specialCd: type === 'boss' ? 6 : 0,
    spawnGrace: 0.25,
  };
}

export function spawnEnemy(game, type, gateIndex) {
  const gate = game.world.gates[gateIndex % game.world.gates.length];
  const lane = game.world.lanes[gate.lane];
  const jitter = (Math.random() - 0.5) * 10;
  const x = lane[0].x + (lane[0].x < 20 ? 6 : lane[0].x > 460 ? -6 : jitter);
  const y = lane[0].y + (lane[0].y < 20 ? 6 : lane[0].y > 250 ? -6 : jitter);
  const e = createEnemy(game, type, gate.lane, x, y);
  game.enemies.push(e);
  spawnParticles(game, x, y, 7, {
    colors: [C.green3, C.brown2, C.dirt3],
    speed: 30,
    gravity: -20,
    life: 0.6,
    type: 'dust',
  });
  if (type === 'boss') {
    game.toast('THE WIDOW EMERGES FROM THE DEEP WOODS', C.eye, 4);
    game.sound.sfx('boss');
    game.shake = Math.max(game.shake, 6);
  }
  return e;
}

function slashAt(game, x, y, angle, color) {
  spawnParticles(game, x, y, 2, {
    colors: [color],
    speed: 20,
    angle,
    spread: 0.4,
    gravity: 0,
    life: 0.15,
    size: 1,
  });
}

function attackDog(game, e, dog) {
  dog.hurt(game, e.dmg, e.x, e.y);
  spawnParticles(game, dog.x, dog.y - 6, 5, {
    colors: [C.red, C.cream, C.web],
    speed: 50,
    gravity: 100,
    life: 0.35,
  });
  e.attackCd = 1.05;
  game.shake = Math.max(game.shake, 2.2);
}

function attackTower(game, e, tower) {
  tower.hp -= e.dmg;
  tower.flash = 0.18;
  e.attackCd = 1.1;
  spawnParticles(game, tower.x + (Math.random() - 0.5) * 10, tower.y - 8, 6, {
    colors: [C.brown2, C.stone2, C.cream3],
    speed: 45,
    gravity: 120,
    life: 0.4,
  });
  game.shake = Math.max(game.shake, 2);
  game.sound.sfx('biteHit');
  if (tower.hp <= 0) {
    const pad = game.world.pads.find((p) => p.tower === tower);
    if (pad) pad.tower = null;
    spawnParticles(game, tower.x, tower.y - 8, 20, {
      colors: [C.brown2, C.brown3, C.stone2, C.orange],
      speed: 80,
      gravity: 140,
      life: 0.8,
      size: 2,
    });
    spawnRing(game, tower.x, tower.y, C.orange, 26, 90, 0.5);
    game.toast('A DEFENSE HAS FALLEN!', C.eye, 2.5);
    game.sound.sfx('explode');
    game.shake = Math.max(game.shake, 5);
  }
}

function attackTent(game, e) {
  const tent = game.world.tent;
  game.damageTent(e.dmg * 0.9);
  e.attackCd = 1.15;
  spawnParticles(game, tent.x + (Math.random() - 0.5) * 26, tent.y - 12, 6, {
    colors: [C.cream3, C.brown2, C.red2],
    speed: 45,
    gravity: 110,
    life: 0.45,
  });
  game.sound.sfx('biteHit');
  game.shake = Math.max(game.shake, 2.4);
}

function nearestTower(game, e) {
  let best = null;
  let bestD = Infinity;
  for (const pad of game.world.pads) {
    if (!pad.tower) continue;
    const d = dist(e.x, e.y, pad.tower.x, pad.tower.y);
    if (d < 18 + e.r && d < bestD) {
      best = pad.tower;
      bestD = d;
    }
  }
  return best;
}

export function updateEnemies(game, dt) {
  const dog = game.dog;
  const enemies = game.enemies;

  for (const e of enemies) {
    if (e.dead) continue;
    e.flash = Math.max(0, e.flash - dt);
    e.stun = Math.max(0, e.stun - dt);
    const wasSlowed = e.slowTimer > 0;
    e.slowTimer = Math.max(0, e.slowTimer - dt);
    if (wasSlowed && e.slowTimer === 0) e.slowMul = 1;
    e.burnTimer = Math.max(0, e.burnTimer - dt);
    e.attackCd = Math.max(0, e.attackCd - dt);
    e.localCd = Math.max(0, e.localCd - dt);
    e.spawnGrace = Math.max(0, e.spawnGrace - dt);

    if (e.burnTimer > 0) {
      damageEnemy(game, e, e.burnDps * dt, { ignoreArmor: true, silent: true });
      if (e.dead) continue;
      if (Math.random() < dt * 6) {
        spawnParticles(game, e.x, e.y - 4, 1, {
          colors: [C.orange, C.ember],
          speed: 12,
          gravity: -40,
          life: 0.35,
          size: 1,
        });
      }
    }

    if (e.stun > 0) {
      e.vx *= 0.9;
      e.vy *= 0.9;
      continue;
    }

    e.knockX *= Math.pow(0.002, dt);
    e.knockY *= Math.pow(0.002, dt);

    const dogDist = dog.alive ? dist(e.x, e.y, dog.x, dog.y) : Infinity;
    const aggroRange = e.type === 'boss' ? 72 : 58;
    let mode = 'lane';
    let targetX = 0;
    let targetY = 0;
    let tower = null;

    if (dog.alive && dogDist < aggroRange && e.spawnGrace <= 0) {
      mode = 'dog';
      targetX = dog.x;
      targetY = dog.y - 4;
    } else {
      tower = nearestTower(game, e);
      if (tower) {
        mode = 'tower';
        targetX = tower.x;
        targetY = tower.y;
      } else {
        const lane = game.world.lanes[e.laneIndex];
        if (e.wpIndex >= lane.length) {
          mode = 'tent';
          targetX = game.world.tentAttackPoint.x;
          targetY = game.world.tentAttackPoint.y;
        } else {
          const wp = lane[e.wpIndex];
          targetX = wp.x;
          targetY = wp.y;
          if (dist(e.x, e.y, wp.x, wp.y) < 9) {
            e.wpIndex++;
          }
        }
      }
    }

    const dx = targetX - e.x;
    const dy = targetY - e.y;
    const d = Math.hypot(dx, dy) || 1;
    const slow = e.slowTimer > 0 ? e.slowMul : 1;
    const attackRange =
      mode === 'dog' ? e.r + 8 : mode === 'tower' ? e.r + 9 : 18;

    const shouldMove = d > attackRange || mode === 'lane';
    if (shouldMove) {
      const speed = e.speed * slow;
      const nx = (dx / d) * speed;
      const ny = (dy / d) * speed;

      // Soft separation so the swarm reads as individuals.
      let sx = 0;
      let sy = 0;
      for (const o of enemies) {
        if (o === e || o.dead) continue;
        const dd = dist(e.x, e.y, o.x, o.y);
        const min = e.r + o.r;
        if (dd > 0.01 && dd < min) {
          sx += ((e.x - o.x) / dd) * (min - dd) * 0.7;
          sy += ((e.y - o.y) / dd) * (min - dd) * 0.7;
        }
      }
      const vx = nx + sx * 8 + e.knockX;
      const vy = ny + sy * 8 + e.knockY;
      e.x = clamp(e.x + vx * dt, 4, 476);
      e.y = clamp(e.y + vy * dt, 4, 266);
      e.vx = vx;
      e.vy = vy;
      if (!e.atTent && mode !== 'lane') e.atTent = true;
    } else {
      e.vx *= 0.8;
      e.vy *= 0.8;
      if (e.attackCd <= 0) {
        if (mode === 'dog') {
          if (dogDist <= e.r + 12) attackDog(game, e, dog);
        } else if (mode === 'tower' && tower) {
          if (dist(e.x, e.y, tower.x, tower.y) <= e.r + 14) attackTower(game, e, tower);
        } else if (mode === 'tent') {
          if (dist(e.x, e.y, game.world.tentAttackPoint.x, game.world.tentAttackPoint.y) <= 22) {
            attackTent(game, e);
          }
        }
      }
      if (e.type === 'boss') {
        e.specialCd -= dt;
        if (e.specialCd <= 0) {
          e.specialCd = 8;
          game.toast('THE WIDOW CALLS HER BROOD!', C.purple4, 2.2);
          game.sound.sfx('boss');
          for (let i = 0; i < 2; i++) {
            const minion = createEnemy(
              game,
              'crawler',
              e.laneIndex,
              e.x + (Math.random() - 0.5) * 20,
              e.y + (Math.random() - 0.5) * 20,
            );
            minion.spawnGrace = 0.4;
            minion.hp *= 0.8;
            minion.maxHp *= 0.8;
            game.enemies.push(minion);
            spawnParticles(game, minion.x, minion.y, 6, {
              colors: [C.purple3, C.purple4, C.web],
              speed: 40,
              gravity: -30,
              life: 0.5,
            });
          }
        }
      }
    }
  }

  for (let i = enemies.length - 1; i >= 0; i--) {
    if (enemies[i].dead) enemies.splice(i, 1);
  }
}

export function damageEnemy(game, e, amount, opts = {}) {
  if (e.dead) return;
  const armor = opts.ignoreArmor ? 0 : e.armor;
  const dmg = Math.max(1, amount - armor);
  e.hp -= dmg;
  e.flash = 0.14;
  if (opts.stun) e.stun = Math.max(e.stun, opts.stun);
  if (opts.knock) {
    const a = opts.angle ?? Math.atan2(e.y - game.dog.y, e.x - game.dog.x);
    const k = opts.knock / (e.type === 'boss' ? 3.5 : 1);
    e.knockX += Math.cos(a) * k;
    e.knockY += Math.sin(a) * k;
    e.x += Math.cos(a) * 1.5;
    e.y += Math.sin(a) * 1.5;
  }
  if (!opts.silent) {
    if (opts.crit || e.type === 'boss') {
      spawnText(game, `${Math.round(dmg)}${opts.crit ? '!' : ''}`, e.x, e.y - 20, opts.color || C.cream, {
        scale: 1,
      });
    }
    if (Math.random() < 0.45) {
      spawnParticles(game, e.x, e.y - 5, 1, {
        colors: [C.web, C.purple4],
        speed: 20,
        gravity: 90,
        life: 0.3,
        size: 1,
      });
    }
  }
  if (e.hp <= 0) killEnemy(game, e);
}

export function killEnemy(game, e) {
  if (e.dead) return;
  e.dead = true;
  game.stats.kills++;
  game.stats.byType[e.type] = (game.stats.byType[e.type] || 0) + 1;
  spawnParticles(game, e.x, e.y - 4, e.type === 'boss' ? 30 : 9, {
    colors: [C.purple3, C.purple2, C.web, C.cream2],
    speed: e.type === 'boss' ? 110 : 60,
    gravity: 130,
    life: 0.65,
    size: e.type === 'boss' ? 2 : 1,
  });
  spawnRing(game, e.x, e.y, e.type === 'boss' ? C.red : C.purple4, e.type === 'boss' ? 34 : 12, 70, 0.3);
  game.sound.sfx('biteHit');

  if (e.type === 'boss') {
    game.shake = Math.max(game.shake, 10);
    game.toast('THE WIDOW IS SLAIN!', C.gold, 3);
    game.sound.sfx('dawn');
    for (let i = 0; i < 7; i++) {
      const a = Math.random() * Math.PI * 2;
      const r = 8 + Math.random() * 18;
      game.pickups.push({
        kind: i % 3 === 0 ? 'herb' : 'berry',
        x: e.x + Math.cos(a) * r,
        y: e.y + Math.sin(a) * r,
        life: 30,
      });
    }
    game.resources.stone += 6;
    game.resources.wood += 6;
    game.resources.herbs += 2;
  } else if (Math.random() < 0.16) {
    game.pickups.push({
      kind: Math.random() < 0.25 ? 'herb' : 'berry',
      x: e.x,
      y: e.y,
      life: 18,
    });
  }
  if (e.type === 'armored' && Math.random() < 0.5) {
    game.pickups.push({ kind: 'stone', x: e.x + 4, y: e.y, life: 20 });
  }
}
