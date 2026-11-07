import { C } from './palette.js';
import { dist } from './util.js';
import { damageEnemy, ENEMY_TYPES } from './enemies.js';
import { drawArrow, drawFireball } from './art.js';
import { spawnParticles, spawnRing } from './particles.js';

export const TOWER_DEFS = {
  arrow: {
    name: 'ARROW TOWER',
    short: 'ARROW',
    desc: 'Steady bolts at the lead spider.',
    cost: { wood: 12, stone: 4 },
    levels: [
      { range: 92, dmg: 9, rate: 1.15, hp: 70 },
      { range: 104, dmg: 14, rate: 1.35, hp: 105 },
      { range: 118, dmg: 20, rate: 1.55, hp: 145 },
    ],
    upgrades: [
      { wood: 14, stone: 8 },
      { wood: 22, stone: 16 },
    ],
  },
  bramble: {
    name: 'BRAMBLE PATCH',
    short: 'BRAMBLE',
    desc: 'Thorny snare. Slows and shreds nearby.',
    cost: { wood: 8, herbs: 2 },
    levels: [
      { range: 42, dmg: 3, rate: 1.4, hp: 95, slow: 0.58 },
      { range: 52, dmg: 4, rate: 1.7, hp: 130, slow: 0.46 },
      { range: 64, dmg: 6, rate: 2.0, hp: 170, slow: 0.34 },
    ],
    upgrades: [
      { wood: 10, herbs: 2 },
      { wood: 16, herbs: 3 },
    ],
  },
  brazier: {
    name: 'EMBER BRAZIER',
    short: 'BRAZIER',
    desc: 'Lobs fire. Splash and lingering burn.',
    cost: { wood: 6, stone: 10, herbs: 1 },
    levels: [
      { range: 88, dmg: 10, rate: 0.62, hp: 80, splash: 22, burn: 3, burnTime: 2.2 },
      { range: 100, dmg: 15, rate: 0.72, hp: 110, splash: 27, burn: 4.5, burnTime: 2.8 },
      { range: 114, dmg: 22, rate: 0.82, hp: 150, splash: 33, burn: 6.5, burnTime: 3.4 },
    ],
    upgrades: [
      { stone: 12, herbs: 2 },
      { stone: 20, herbs: 3, wood: 8 },
    ],
  },
};

export function canAfford(resources, cost) {
  return Object.entries(cost).every(([k, v]) => (resources[k] || 0) >= v);
}

export function pay(resources, cost) {
  for (const [k, v] of Object.entries(cost)) resources[k] -= v;
}

export function costString(cost) {
  const names = { wood: 'W', stone: 'S', herbs: 'H', berries: 'B' };
  return Object.entries(cost)
    .map(([k, v]) => `${v}${names[k] || k[0].toUpperCase()}`)
    .join(' ');
}

export function createTower(game, type, pad) {
  const def = TOWER_DEFS[type];
  if (!def) return null;
  const stats = def.levels[0];
  const tower = {
    type,
    level: 1,
    x: pad.x,
    y: pad.y,
    hp: stats.hp,
    maxHp: stats.hp,
    cooldown: 0.2,
    flash: 0,
    r: 9,
    spent: { ...def.cost },
  };
  pad.tower = tower;
  game.sound.sfx('build');
  spawnRing(game, pad.x, pad.y, C.gold, 24, 80, 0.4);
  spawnParticles(game, pad.x, pad.y, 10, {
    colors: [C.cream3, C.dirt4, C.gold],
    speed: 45,
    gravity: 100,
    life: 0.5,
    type: 'dust',
  });
  return tower;
}

export function upgradeTower(game, pad) {
  const tower = pad.tower;
  if (!tower) return false;
  const def = TOWER_DEFS[tower.type];
  if (tower.level >= def.levels.length) return false;
  const cost = def.upgrades[tower.level - 1];
  if (!canAfford(game.resources, cost)) return false;
  pay(game.resources, cost);
  for (const [k, v] of Object.entries(cost)) {
    tower.spent[k] = (tower.spent[k] || 0) + v;
  }
  tower.level++;
  const stats = def.levels[tower.level - 1];
  tower.maxHp = stats.hp;
  tower.hp = stats.hp;
  spawnRing(game, tower.x, tower.y, C.gold, 30, 100, 0.5);
  spawnParticles(game, tower.x, tower.y - 8, 12, {
    colors: [C.gold, C.ember, C.cream],
    speed: 50,
    gravity: -30,
    life: 0.6,
  });
  game.sound.sfx('upgrade');
  return true;
}

export function sellTower(game, pad) {
  if (!pad.tower) return false;
  let refund = 0;
  for (const [k, v] of Object.entries(pad.tower.spent)) {
    const amount = Math.floor(v * 0.5);
    refund += amount;
    game.resources[k] = (game.resources[k] || 0) + amount;
  }
  spawnParticles(game, pad.x, pad.y, 10, {
    colors: [C.cream3, C.gold, C.dirt3],
    speed: 40,
    gravity: 100,
    life: 0.5,
    type: 'dust',
  });
  pad.tower = null;
  game.sound.sfx('build');
  game.toast(refund > 0 ? 'SALVAGED HALF THE MATERIALS' : 'TOWER DISMANTLED', C.cream3, 2);
  return true;
}

export function getUpgradeCost(tower) {
  if (!tower) return null;
  const def = TOWER_DEFS[tower.type];
  if (tower.level >= def.levels.length) return null;
  return def.upgrades[tower.level - 1];
}

function findTarget(game, tower, range) {
  let best = null;
  let bestScore = Infinity;
  const tent = game.world.tentAttackPoint;
  for (const e of game.enemies) {
    if (e.dead) continue;
    const d = dist(tower.x, tower.y, e.x, e.y);
    if (d > range + e.r) continue;
    const score = dist(e.x, e.y, tent.x, tent.y);
    if (score < bestScore) {
      bestScore = score;
      best = e;
    }
  }
  return best;
}

export function updateTowers(game, dt) {
  for (const pad of game.world.pads) {
    const tower = pad.tower;
    if (!tower) continue;
    tower.flash = Math.max(0, tower.flash - dt);
    const stats = TOWER_DEFS[tower.type].levels[tower.level - 1];
    tower.cooldown -= dt;

    if (tower.type === 'bramble') {
      if (tower.cooldown <= 0) {
        tower.cooldown = stats.rate;
        let didHit = false;
        for (const e of game.enemies) {
          if (e.dead) continue;
          if (dist(tower.x, tower.y, e.x, e.y) > stats.range + e.r) continue;
          e.slowTimer = Math.max(e.slowTimer, 0.4);
          e.slowMul = stats.slow;
          damageEnemy(game, e, stats.dmg * game.towerDamageMul(), {
            ignoreArmor: true,
            silent: true,
          });
          didHit = true;
        }
        if (didHit) {
          spawnParticles(game, tower.x, tower.y - 4, 2, {
            colors: [C.purple4, C.purple3, C.green4],
            speed: 22,
            gravity: -10,
            life: 0.4,
            size: 1,
          });
        }
      }
      continue;
    }

    if (tower.cooldown <= 0) {
      const target = findTarget(game, tower, stats.range);
      if (target) {
        tower.cooldown = 1 / stats.rate;
        tower.flash = 0.15;
        const angle = Math.atan2(target.y - 6 - (tower.y - 20), target.x - tower.x);
        if (tower.type === 'arrow') {
          game.projectiles.push({
            kind: 'arrow',
            x: tower.x,
            y: tower.y - 22,
            target,
            speed: 300,
            damage: stats.dmg * game.towerDamageMul(),
            angle,
            life: 2.5,
            dead: false,
          });
          game.sound.sfx('arrow');
        } else if (tower.type === 'brazier') {
          game.projectiles.push({
            kind: 'fire',
            x: tower.x,
            y: tower.y - 18,
            target,
            speed: 150,
            damage: stats.dmg * game.towerDamageMul(),
            splash: stats.splash,
            burn: stats.burn,
            burnTime: stats.burnTime,
            angle,
            life: 3,
            dead: false,
          });
          game.sound.sfx('fire');
        }
      }
    }
  }
}

export function updateProjectiles(game, dt) {
  const keep = [];
  for (const p of game.projectiles) {
    if (p.dead) continue;
    p.life -= dt;
    if (p.life <= 0) continue;

    let tx = p.target ? p.target.x : p.x + Math.cos(p.angle) * 20;
    let ty = p.target ? p.target.y - 5 : p.y + Math.sin(p.angle) * 20;
    if (p.target && p.target.dead) {
      p.target = null;
      tx = p.x + Math.cos(p.angle) * 40;
      ty = p.y + Math.sin(p.angle) * 40;
    }
    const desired = Math.atan2(ty - p.y, tx - p.x);
    let diff = desired - p.angle;
    while (diff > Math.PI) diff -= Math.PI * 2;
    while (diff < -Math.PI) diff += Math.PI * 2;
    p.angle += diff * Math.min(1, dt * (p.kind === 'arrow' ? 20 : 7));
    p.x += Math.cos(p.angle) * p.speed * dt;
    p.y += Math.sin(p.angle) * p.speed * dt;

    if (p.kind === 'fire' && Math.random() < dt * 30) {
      spawnParticles(game, p.x, p.y, 1, {
        colors: [C.orange, C.gold, C.ember],
        speed: 10,
        gravity: -20,
        life: 0.25,
        size: 1,
      });
    }

    let hit = false;
    if (p.target && dist(p.x, p.y, p.target.x, p.target.y - 4) < 8 + p.target.r) {
      hit = true;
    } else if (!p.target && p.life < 2.2) {
      // Lost target; expire when it has flown its arc.
      hit = p.life < 2.1;
    }

    if (hit) {
      if (p.kind === 'arrow') {
        if (p.target && !p.target.dead) {
          damageEnemy(game, p.target, p.damage, {
            knock: 8,
            angle: p.angle,
            color: C.cream,
            silent: true,
          });
        }
        spawnParticles(game, p.x, p.y, 4, {
          colors: [C.cream, C.web, C.brown2],
          speed: 45,
          gravity: 120,
          life: 0.3,
          size: 1,
        });
      } else {
        for (const e of game.enemies) {
          if (e.dead) continue;
          if (dist(p.x, p.y, e.x, e.y) > p.splash + e.r) continue;
          damageEnemy(game, e, p.damage, {
            knock: 28,
            angle: p.angle,
            color: C.orange,
            silent: true,
          });
          e.burnTimer = Math.max(e.burnTimer, p.burnTime);
          e.burnDps = Math.max(e.burnDps, p.burn);
        }
        spawnRing(game, p.x, p.y, C.orange, p.splash, 90, 0.35);
        spawnParticles(game, p.x, p.y, 12, {
          colors: [C.orange, C.gold, C.ember, C.red],
          speed: 70,
          gravity: 60,
          life: 0.5,
          size: 2,
        });
        game.sound.sfx('explode');
        game.shake = Math.max(game.shake, 2.5);
      }
      p.dead = true;
      continue;
    }
    keep.push(p);
  }
  game.projectiles = keep;
}

export function drawProjectiles(g, game) {
  for (const p of game.projectiles) {
    if (p.kind === 'arrow') drawArrow(g, p.x, p.y, p.angle);
    else drawFireball(g, p.x, p.y, game.time);
  }
}
