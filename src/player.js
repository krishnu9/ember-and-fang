import { C } from './palette.js';
import { clamp, dist, moveCircle, angleDiff, TAU } from './util.js';
import { drawDog } from './art.js';
import { spawnParticles, spawnRing, spawnSlash, spawnText, spawnDust } from './particles.js';
import { damageEnemy } from './enemies.js';

export class Dog {
  constructor(x, y) {
    this.x = x;
    this.y = y;
    this.r = 5.5;
    this.maxHp = 95;
    this.hp = this.maxHp;
    this.speed = 84;
    this.facing = 1;
    this.moving = false;
    this.aim = 0;
    this.biteCd = 0;
    this.dashCd = 0;
    this.dash = 0;
    this.dashDX = 0;
    this.dashDY = 0;
    this.dashHits = new Set();
    this.barkCd = 0;
    this.invuln = 0;
    this.hurtFlash = 0;
    this.ko = 0;
    this.koMax = 8;
    this.healCd = 0;
    this.footTimer = 0;
    this.weaponLevel = 0;
    this.armorLevel = 0;
    this.biteTimer = 0;
    this.dashTrail = 0;
  }

  get alive() {
    return this.ko <= 0;
  }

  effectiveMaxHp(game) {
    return this.maxHp + game.upgrades.armor * 18;
  }

  aimAngle(game) {
    if (game.input.mouse.inside) {
      return Math.atan2(game.input.mouse.y - (this.y - 8), game.input.mouse.x - this.x);
    }
    return this.facing > 0 ? 0 : Math.PI;
  }

  update(game, dt) {
    const input = game.input;
    this.weaponLevel = game.upgrades.weapon;
    this.armorLevel = game.upgrades.armor;

    this.biteCd = Math.max(0, this.biteCd - dt);
    this.dashCd = Math.max(0, this.dashCd - dt);
    this.barkCd = Math.max(0, this.barkCd - dt);
    this.invuln = Math.max(0, this.invuln - dt);
    this.hurtFlash = Math.max(0, this.hurtFlash - dt);
    this.healCd = Math.max(0, this.healCd - dt);
    this.dash = Math.max(0, this.dash - dt);
    this.biteTimer = Math.max(0, this.biteTimer - dt);

    if (this.ko > 0) {
      this.ko -= dt;
      if (this.ko <= 0) {
        this.ko = 0;
        this.hp = Math.ceil(this.effectiveMaxHp(game) * 0.55);
        this.x = game.world.tent.x + 12;
        this.y = game.world.tent.y + 18;
        this.invuln = 2.4;
        game.toast('SIR PIP LIMPS BACK TO THE FIRE!', C.gold, 3);
        game.sound.sfx('upgrade');
        spawnRing(game, this.x, this.y, C.gold, 26, 60, 0.5);
      }
      return;
    }

    if (game.phase === 'day' && this.hp < this.effectiveMaxHp(game)) {
      this.hp = Math.min(this.effectiveMaxHp(game), this.hp + dt * 0.9);
    }

    const menuOpen = !!game.menu;
    const axis = menuOpen ? { x: 0, y: 0 } : input.axis();
    this.aim = this.aimAngle(game);
    if (Math.abs(Math.cos(this.aim)) > 0.15) this.facing = Math.cos(this.aim) < 0 ? -1 : 1;

    if (this.dash > 0) {
      moveCircle(
        this,
        this.dashDX * 330 * dt,
        this.dashDY * 330 * dt,
        game.world.colliders,
        game.world.bounds,
      );
      this.moving = true;
      this.dashTrail -= dt;
      if (this.dashTrail <= 0) {
        this.dashTrail = 0.025;
        spawnParticles(game, this.x, this.y - 4, 1, {
          colors: [C.blue3, C.blue4, C.cream],
          speed: 8,
          gravity: 0,
          life: 0.3,
          size: 1,
        });
      }
      for (const e of game.enemies) {
        if (e.dead || this.dashHits.has(e.uid)) continue;
        if (dist(this.x, this.y, e.x, e.y) < 15 + (e.type === 'boss' ? 10 : 0)) {
          this.dashHits.add(e.uid);
          damageEnemy(game, e, 17 + this.weaponLevel * 3, {
            knock: 40,
            color: C.blue4,
            crit: false,
          });
          spawnParticles(game, e.x, e.y - 5, 5, {
            colors: [C.blue4, C.cream, C.web],
            speed: 50,
            gravity: 90,
            life: 0.4,
          });
        }
      }
    } else {
      const speed = this.speed;
      if (axis.x || axis.y) {
        moveCircle(
          this,
          axis.x * speed * dt,
          axis.y * speed * dt,
          game.world.colliders,
          game.world.bounds,
        );
        this.moving = true;
        this.footTimer -= dt;
        if (this.footTimer <= 0) {
          this.footTimer = 0.19;
          spawnDust(game, this.x, this.y, 1, C.dirt4);
        }
      } else {
        this.moving = false;
      }
    }

    if (menuOpen) {
      this.moving = false;
      return;
    }

    // Bite
    if ((input.mouse.clicked || input.pressed('KeyJ', 'KeyK')) && this.biteCd <= 0) {
      this.tryBite(game);
    }

    // Dash
    if ((input.pressed('Space', 'ShiftLeft', 'ShiftRight')) && this.dashCd <= 0) {
      this.tryDash(game, axis);
    }

    // Bark
    if (input.pressed('KeyQ') && this.barkCd <= 0) {
      this.tryBark(game);
    }

    // Eat a berry
    if (input.pressed('KeyR') && this.healCd <= 0) {
      this.eatBerry(game);
    }
  }

  tryBite(game) {
    this.biteCd = 0.34;
    this.biteTimer = 0.16;
    const angle = this.aim;
    const reach = 24 + (this.type === 'boss' ? 0 : 0);
    let hitAny = false;
    for (const e of game.enemies) {
      if (e.dead) continue;
      const d = dist(this.x, this.y - 6, e.x, e.y - 4);
      if (d > reach + e.r) continue;
      const toE = Math.atan2(e.y - 4 - (this.y - 6), e.x - this.x);
      if (Math.abs(angleDiff(angle, toE)) > 1.15) continue;
      hitAny = true;
      const crit = Math.random() < 0.14;
      const dmg = (9 + this.weaponLevel * 4) * (crit ? 2 : 1);
      damageEnemy(game, e, dmg, {
        knock: 26,
        crit,
        color: crit ? C.gold : C.cream,
        angle,
      });
      spawnParticles(game, e.x, e.y - 6, crit ? 7 : 4, {
        colors: crit ? [C.gold, C.ember, C.cream] : [C.web, C.purple4, C.cream2],
        speed: 55,
        gravity: 130,
        life: 0.35,
        angle: angle,
        spread: 1.6,
      });
      if (crit) {
        spawnText(game, 'CRIT!', e.x, e.y - 20, C.gold, { scale: 1 });
        game.sound.sfx('crit');
      }
    }
    // Hunt small critters for food.
    for (const c of game.world.critters) {
      if (!c.alive) continue;
      const d = dist(this.x, this.y - 6, c.x, c.y - 4);
      if (d > reach + c.r) continue;
      const toC = Math.atan2(c.y - 4 - (this.y - 6), c.x - this.x);
      if (Math.abs(angleDiff(angle, toC)) > 1.15) continue;
      hitAny = true;
      c.hp -= 1;
      c.hurtFlash = 0.2;
      spawnParticles(game, c.x, c.y - 4, 4, {
        colors: [C.cream, C.cream3, C.red],
        speed: 40,
        gravity: 110,
        life: 0.35,
      });
      if (c.hp <= 0) {
        c.alive = false;
        c.respawn = 22;
        game.pickups.push({ kind: 'meat', x: c.x, y: c.y, life: 26 });
        spawnText(game, 'MEAT!', c.x, c.y - 12, C.cream, { scale: 1 });
        game.sound.sfx('pickup');
      }
    }

    spawnSlash(game, this.x, this.y - 8, angle, C.cream);
    game.sound.sfx(hitAny ? 'biteHit' : 'bite');
    if (hitAny) game.shake = Math.max(game.shake, 1.6);
  }

  tryDash(game, axis) {
    this.dashCd = 3.4;
    this.dash = 0.16;
    this.dashHits.clear();
    this.invuln = Math.max(this.invuln, 0.38);
    this.dashTrail = 0;
    let dx = axis.x;
    let dy = axis.y;
    if (!dx && !dy) {
      dx = Math.cos(this.aim);
      dy = Math.sin(this.aim);
    }
    const len = Math.hypot(dx, dy) || 1;
    this.dashDX = dx / len;
    this.dashDY = dy / len;
    game.stats.dashes++;
    spawnRing(game, this.x, this.y, C.blue4, 16, 50, 0.3);
    game.sound.sfx('dash');
    game.shake = Math.max(game.shake, 1.2);
  }

  tryBark(game) {
    this.barkCd = 10.5;
    const radius = 60;
    const dmg = 13 + this.weaponLevel * 3;
    for (const e of game.enemies) {
      if (e.dead) continue;
      const d = dist(this.x, this.y - 6, e.x, e.y);
      if (d > radius) continue;
      const angle = Math.atan2(e.y - (this.y - 6), e.x - this.x);
      damageEnemy(game, e, dmg, { knock: 95, stun: 0.95, color: C.gold, angle });
      spawnParticles(game, e.x, e.y - 5, 5, {
        colors: [C.gold, C.ember, C.cream],
        speed: 70,
        gravity: 100,
        life: 0.5,
      });
    }
    spawnRing(game, this.x, this.y - 6, C.gold, 62, 170, 0.45);
    spawnRing(game, this.x, this.y - 6, C.cream, 40, 120, 0.35);
    spawnText(game, 'BORK!', this.x, this.y - 26, C.gold, { scale: 1 });
    spawnParticles(game, this.x, this.y - 6, 14, {
      colors: [C.gold, C.ember, C.cream],
      speed: 90,
      gravity: 40,
      life: 0.5,
      size: 2,
    });
    game.shake = Math.max(game.shake, 5);
    game.sound.sfx('bark');
  }

  eatBerry(game) {
    if (game.resources.berries <= 0) {
      game.toast('NO BERRIES LEFT', C.red, 1.2);
      game.sound.sfx('error');
      return;
    }
    if (this.hp >= this.effectiveMaxHp(game)) {
      game.toast('ALREADY AT FULL HEALTH', C.cream3, 1.2);
      return;
    }
    this.healCd = 0.5;
    game.resources.berries -= 1;
    const heal = 20;
    this.hp = Math.min(this.effectiveMaxHp(game), this.hp + heal);
    spawnText(game, `+${heal}`, this.x, this.y - 20, C.tealGlow, { scale: 1 });
    spawnParticles(game, this.x, this.y - 6, 8, {
      colors: [C.tealGlow, C.teal, C.green5],
      speed: 35,
      gravity: -15,
      life: 0.6,
      size: 1,
    });
    game.sound.sfx('pickup');
  }

  hurt(game, amount, sourceX = null, sourceY = null) {
    if (this.invuln > 0 || this.ko > 0) return;
    const reduction = this.armorLevel * 1.6;
    const dmg = Math.max(1, Math.round(amount - reduction));
    this.hp -= dmg;
    this.hurtFlash = 0.55;
    this.invuln = 0.6;
    game.shake = Math.max(game.shake, 3);
    spawnText(game, `-${dmg}`, this.x, this.y - 22, C.eye, { scale: 1 });
    spawnParticles(game, this.x, this.y - 6, 7, {
      colors: [C.red, C.red2, C.cream],
      speed: 60,
      gravity: 120,
      life: 0.4,
    });
    game.sound.sfx('hurt');
    if (sourceX !== null) {
      const ang = Math.atan2(this.y - sourceY, this.x - sourceX);
      this.x += Math.cos(ang) * 4;
      this.y += Math.sin(ang) * 4;
    }
    if (this.hp <= 0) {
      this.hp = 0;
      this.ko = this.koMax;
      game.toast('SIR PIP IS DOWN! THE CAMP IS EXPOSED...', C.eye, 3.5);
      game.shake = Math.max(game.shake, 8);
      spawnParticles(game, this.x, this.y - 6, 18, {
        colors: [C.red, C.red2, C.web],
        speed: 80,
        gravity: 140,
        life: 0.8,
        size: 2,
      });
      game.sound.sfx('boss');
    }
  }

  render(g, time) {
    drawDog(g, this, time);
  }
}
