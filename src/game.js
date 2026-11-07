import { C } from './palette.js';
import { clamp, dist, TAU, mulberry32 } from './util.js';
import { createWorld, drawNode, drawTentNode, WORLD } from './world.js';
import { Dog } from './player.js';
import { updateEnemies } from './enemies.js';
import {
  TOWER_DEFS,
  canAfford,
  pay,
  createTower,
  upgradeTower,
  sellTower,
  getUpgradeCost,
  updateTowers,
  updateProjectiles,
  drawProjectiles,
} from './towers.js';
import { WaveRunner } from './waves.js';
import {
  updateParticles,
  drawParticles,
  spawnParticles,
  spawnText,
  spawnRing,
  spawnAmbient,
} from './particles.js';
import {
  drawCampfire,
  drawPad,
  drawTower,
  drawRabbit,
  drawPickup,
  drawSpider,
  px,
} from './art.js';
import {
  drawHUD,
  drawMenu,
  menuLayout,
  drawTitle,
  drawEndScreen,
  drawPause,
  drawCursor,
} from './ui.js';

const SAVE_KEY = 'emberfang.best';
const RESOURCE_LABELS = {
  wood: 'WOOD',
  stone: 'STONE',
  berries: 'BERRIES',
  herbs: 'HERBS',
};

export class Game {
  constructor(canvas, input, sound) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.ctx.imageSmoothingEnabled = false;
    this.input = input;
    this.sound = sound;
    this.time = 0;
    this.dayLength = 72;
    this.duskLength = 4.5;
    this.dawnLength = 5;
    this.paused = false;
    this.phase = 'title';
    this.lightCanvas = document.createElement('canvas');
    this.lightCanvas.width = 480;
    this.lightCanvas.height = 270;
    this.lightCtx = this.lightCanvas.getContext('2d');
    this.best = Number(localStorage.getItem(SAVE_KEY) || 0);

    this.setupTitle();
  }

  setupTitle() {
    this.world = createWorld(11);
    this.dog = new Dog(222, 166);
    this.dog.facing = 1;
    this.resources = { wood: 0, stone: 0, berries: 0, herbs: 0 };
    this.upgrades = { weapon: 0, armor: 0, fire: 0, tent: 0 };
    this.enemies = [];
    this.projectiles = [];
    this.pickups = [];
    this.particles = [];
    this.floaters = [];
    this.stats = this.freshStats();
    this.day = 1;
    this.phase = 'title';
    this.phaseTime = 0;
    this.banner = null;
    this.toasts = [];
    this.menu = null;
    this.prompt = null;
    this.gatherProgress = 0;
    this.gatherTarget = null;
    this.nearNode = null;
    this.waveRunner = null;
    this.shake = 0;
    this.ambientTimer = 0;
    this.emberTimer = 0;
    this.cricketTimer = 2;
    this.skipHold = 0;
    this.hints = {};
    this.victoryPending = false;
    this.paused = false;
  }

  freshStats() {
    return {
      kills: 0,
      gathered: 0,
      towersBuilt: 0,
      dashes: 0,
      byType: {},
    };
  }

  startRun() {
    this.sound.init();
    this.world = createWorld(7 + Math.floor(Math.random() * 900));
    this.dog = new Dog(WORLD.spawnDog.x, WORLD.spawnDog.y);
    this.resources = { wood: 8, stone: 4, berries: 3, herbs: 2 };
    this.upgrades = { weapon: 0, armor: 0, fire: 0, tent: 0 };
    this.enemies = [];
    this.projectiles = [];
    this.pickups = [];
    this.particles = [];
    this.floaters = [];
    this.stats = this.freshStats();
    this.day = 1;
    this.phase = 'day';
    this.phaseTime = this.dayLength;
    this.time = 0;
    this.toasts = [];
    this.menu = null;
    this.prompt = null;
    this.gatherProgress = 0;
    this.gatherTarget = null;
    this.nearNode = null;
    this.waveRunner = null;
    this.banner = null;
    this.shake = 0;
    this.skipHold = 0;
    this.hints = {};
    this.victoryPending = false;
    this.paused = false;
    this.sound.setNight(false);
    this.showBanner('DAY 1', 'GATHER AND FORTIFY BEFORE NIGHTFALL', 3.4);
    this.toast('HOLD E BESIDE TREES, ROCKS, BUSHES AND HERBS', C.cream2, 5);
  }

  /* ------------------------------------------------------------------ */
  /* Update                                                             */
  /* ------------------------------------------------------------------ */

  update(dt) {
    this.time += dt;
    const input = this.input;

    this.shake = Math.max(0, this.shake - dt * 22);
    updateParticles(this, dt);
    this.updateToasts(dt);
    if (this.banner) {
      this.banner.life -= dt;
      if (this.banner.life <= 0) this.banner = null;
    }

    if (input.pressed('KeyM')) {
      const muted = this.sound.toggleMute();
      this.toast(muted ? 'SOUND MUTED (M)' : 'SOUND ON (M)', C.cream3, 1.6);
    }

    if (this.phase === 'title') {
      this.updateAmbient(dt);
      this.sound.setNight(false);
      this.dog.moving = false;
      if (input.pressed('Enter') || input.mouse.clicked) this.startRun();
      return;
    }

    if (this.phase === 'win' || this.phase === 'gameover') {
      this.updateAmbient(dt);
      if (input.pressed('Enter') || input.mouse.clicked) this.startRun();
      return;
    }

    if (input.pressed('Escape')) {
      if (this.menu) {
        this.closeMenu();
      } else {
        this.paused = !this.paused;
        this.sound.sfx('ui');
      }
    }

    if (this.paused) {
      if (input.pressed('Enter')) this.startRun();
      return;
    }

    if (this.menu) {
      this.handleMenuInput();
      // Menus do not pause the world: a risky choice at night.
    }

    this.updatePlay(dt);
  }

  updateAmbient(dt) {
    spawnAmbient(this, dt, this.phase === 'night' || this.phase === 'title');
    this.emberTimer -= dt;
    if (this.emberTimer <= 0) {
      this.emberTimer = 0.1 + Math.random() * 0.08;
      const fire = this.world.campfire;
      spawnParticles(this, fire.x + (Math.random() - 0.5) * 5, fire.y - 6, 1, {
        colors: [C.ember, C.gold, C.orange],
        speed: 13,
        speedVar: 10,
        angle: -Math.PI / 2,
        spread: 1.1,
        gravity: -22,
        life: 0.7 + Math.random() * 0.5,
        size: 1,
        type: 'ember',
      });
    }
    if (this.phase === 'day' && Math.random() < dt * 0.7) {
      spawnParticles(this, 40 + Math.random() * 400, 20 + Math.random() * 80, 1, {
        colors: [C.green5, C.gold3, C.fern],
        speed: 8,
        speedVar: 6,
        angle: Math.PI / 2,
        spread: 1.2,
        gravity: 7,
        drag: 0.995,
        life: 3,
        size: 1,
      });
    }
  }

  updatePlay(dt) {
    const input = this.input;
    this.prompt = null;
    this.nearNode = null;

    this.dog.update(this, dt);
    this.updateCritters(dt);
    this.updatePickups(dt);

    if (this.phase === 'night') {
      updateEnemies(this, dt);
    }

    updateTowers(this, dt);
    updateProjectiles(this, dt);

    if (this.phase === 'night' && this.waveRunner) {
      this.waveRunner.update(this, dt);
    }

    this.updateInteraction(dt);
    this.updateAmbient(dt);

    this.sound.setNight(this.phase === 'night' || this.phase === 'dusk');
    if (this.phase === 'night') {
      this.cricketTimer -= dt;
      if (this.cricketTimer <= 0) {
        this.cricketTimer = 1.8 + Math.random() * 4;
        this.sound.sfx('cricket');
      }
    }

    if (this.phase === 'day') {
      if (!this.menu) this.phaseTime -= dt;
      this.skipNightCheck(dt);
      if (this.phaseTime <= 0) this.beginDusk();
    } else if (this.phase === 'dusk') {
      if (!this.menu) this.phaseTime -= dt;
      if (this.phaseTime <= 0) this.beginNight();
    } else if (this.phase === 'dawn') {
      this.phaseTime -= dt;
      if (this.phaseTime <= 0) this.finishDawn();
    }
  }

  skipNightCheck(dt) {
    if (this.menu) {
      this.skipHold = 0;
      return;
    }
    if (this.input.isDown('KeyN')) {
      this.skipHold += dt;
      if (this.skipHold >= 1.25) {
        this.skipHold = 0;
        this.beginDusk();
        return;
      }
      if (!this.prompt) {
        this.prompt = { text: 'CALLING NIGHTFALL...', color: C.orange };
        this.gatherProgress = this.skipHold / 1.25;
      }
    } else {
      this.skipHold = 0;
    }
  }

  updateInteraction(dt) {
    const dog = this.dog;
    if (this.menu || !dog.alive) {
      this.gatherTarget = null;
      this.gatherProgress = 0;
      return;
    }
    if (!(this.phase === 'day' || this.phase === 'dusk' || this.phase === 'night')) return;

    let best = null;
    let bestD = Infinity;

    for (const node of this.world.nodes) {
      if (node.charges <= 0) continue;
      const d = dist(dog.x, dog.y, node.x, node.y - 4);
      const radius = node.type === 'wood' ? 32 : node.type === 'stone' ? 27 : 24;
      if (d < radius && d < bestD) {
        bestD = d;
        best = { kind: 'node', obj: node, d };
      }
    }
    for (const pad of this.world.pads) {
      const d = dist(dog.x, dog.y, pad.x, pad.y);
      if (d < 27 && d < bestD) {
        bestD = d;
        best = { kind: 'pad', obj: pad, d };
      }
    }
    {
      const tent = this.world.tent;
      const d = dist(dog.x, dog.y, tent.x, tent.y + 2);
      if (d < 46 && d < bestD) {
        bestD = d;
        best = { kind: 'tent', obj: tent, d };
      }
    }
    {
      const fire = this.world.campfire;
      const d = dist(dog.x, dog.y, fire.x, fire.y);
      if (d < 28 && d < bestD) {
        bestD = d;
        best = { kind: 'fire', obj: fire, d };
      }
    }

    if (!best) {
      this.gatherTarget = null;
      this.gatherProgress = 0;
      return;
    }

    if (best.kind === 'node') {
      const node = best.obj;
      this.nearNode = node;
      const label = RESOURCE_LABELS[node.type] || node.type.toUpperCase();
      this.prompt = { text: `HOLD E — GATHER ${label}`, color: C.cream };
      if (this.input.isDown('KeyE')) {
        if (this.gatherTarget !== node) {
          this.gatherTarget = node;
          this.gatherProgress = 0;
        }
        this.gatherProgress += dt / (node.type === 'wood' ? 1.0 : 0.8);
        node.shake = Math.min(0.4, node.shake + dt);
        if (this.gatherProgress >= 1) {
          this.harvest(node);
          this.gatherProgress = 0;
          this.gatherTarget = null;
        }
      } else {
        this.gatherTarget = null;
        this.gatherProgress = 0;
      }
      return;
    }

    this.gatherTarget = null;
    this.gatherProgress = 0;

    if (best.kind === 'pad') {
      const pad = best.obj;
      this.prompt = {
        text: pad.tower ? 'E — MANAGE DEFENSE' : 'E — BUILD DEFENSE',
        color: pad.tower ? C.gold : C.cream,
      };
      if (this.input.pressed('KeyE')) {
        this.openPadMenu(pad);
      }
      return;
    }

    if (best.kind === 'tent' || best.kind === 'fire') {
      this.prompt = { text: 'E — CAMP UPGRADES', color: C.cream };
      if (this.input.pressed('KeyE')) {
        this.openCampMenu();
      }
    }
  }

  harvest(node) {
    node.charges -= 1;
    node.shake = 0.35;
    this.resources[node.type] += node.amount;
    this.stats.gathered += node.amount;
    const colors =
      node.type === 'wood'
        ? [C.brown2, C.brown3, C.cream3]
        : node.type === 'stone'
          ? [C.stone2, C.stone3, C.cream2]
          : node.type === 'berries'
            ? [C.red, C.red2, C.green4]
            : [C.teal, C.tealGlow, C.green4];
    spawnParticles(this, node.x, node.y - 12, 8, {
      colors,
      speed: 40,
      gravity: 130,
      life: 0.5,
      size: 1,
    });
    spawnText(
      this,
      `+${node.amount} ${RESOURCE_LABELS[node.type]}`,
      node.x,
      node.y - 24,
      node.type === 'wood' ? C.brown3 : node.type === 'stone' ? C.stone4 : node.type === 'berries' ? C.red : C.tealGlow,
      { scale: 1 },
    );
    this.sound.sfx('gather');
    if (node.charges <= 0) {
      spawnRing(this, node.x, node.y, colors[1], 18, 60, 0.3);
    }
    if (!this.hints.gathered) {
      this.hints.gathered = true;
      this.toast('GOOD. NOW BUILD A DEFENSE ON A GLOWING PAD (E)', C.cream2, 4);
    }
  }

  updateCritters(dt) {
    const dog = this.dog;
    for (const c of this.world.critters) {
      c.hurtFlash = Math.max(0, c.hurtFlash - dt);
      if (!c.alive) {
        c.respawn -= dt;
        if (c.respawn <= 0) {
          c.alive = true;
          c.hp = 2;
          c.x = c.homeX;
          c.y = c.homeY;
          c.vx = 0;
          c.vy = 0;
        }
        continue;
      }
      const d = dog.alive ? dist(c.x, c.y, dog.x, dog.y) : Infinity;
      let vx = c.vx;
      let vy = c.vy;
      if (d < 52 && dog.alive) {
        const a = Math.atan2(c.y - dog.y, c.x - dog.x);
        vx = Math.cos(a) * 58;
        vy = Math.sin(a) * 58;
      } else {
        c.wanderTimer -= dt;
        if (c.wanderTimer <= 0) {
          c.wanderTimer = 1.2 + Math.random() * 2.2;
          const a = Math.random() * TAU;
          const sp = Math.random() < 0.35 ? 0 : 15;
          c.vx = Math.cos(a) * sp;
          c.vy = Math.sin(a) * sp;
        }
        vx = c.vx;
        vy = c.vy;
      }
      const hx = c.homeX - c.x;
      const hy = c.homeY - c.y;
      if (Math.hypot(hx, hy) > 42) {
        vx += hx * 0.7;
        vy += hy * 0.7;
      }
      c.x = clamp(c.x + vx * dt, 30, 450);
      c.y = clamp(c.y + vy * dt, 40, 240);
      c.vx = vx;
      c.vy = vy;
    }
  }

  updatePickups(dt) {
    const dog = this.dog;
    for (let i = this.pickups.length - 1; i >= 0; i--) {
      const p = this.pickups[i];
      p.life -= dt;
      if (p.life <= 0) {
        this.pickups.splice(i, 1);
        continue;
      }
      if (!dog.alive) continue;
      if (dist(dog.x, dog.y - 4, p.x, p.y) < 12) {
        if (p.kind === 'meat') {
          const heal = 20;
          dog.hp = Math.min(dog.effectiveMaxHp(this), dog.hp + heal);
          spawnText(this, `+${heal}`, p.x, p.y - 10, C.cream, { scale: 1 });
        } else if (p.kind === 'berry') {
          this.resources.berries += 1;
          spawnText(this, '+1 BERRY', p.x, p.y - 10, C.red, { scale: 1 });
        } else if (p.kind === 'herb') {
          this.resources.herbs += 1;
          spawnText(this, '+1 HERB', p.x, p.y - 10, C.tealGlow, { scale: 1 });
        } else if (p.kind === 'stone') {
          this.resources.stone += 1;
          spawnText(this, '+1 STONE', p.x, p.y - 10, C.stone4, { scale: 1 });
        }
        spawnParticles(this, p.x, p.y, 5, {
          colors: [C.tealGlow, C.gold, C.cream],
          speed: 30,
          gravity: -20,
          life: 0.4,
        });
        this.sound.sfx('pickup');
        this.pickups.splice(i, 1);
      }
    }
  }

  /* ------------------------------------------------------------------ */
  /* Phases                                                             */
  /* ------------------------------------------------------------------ */

  beginDusk() {
    if (this.phase !== 'day') return;
    this.phase = 'dusk';
    this.phaseTime = this.duskLength;
    this.skipHold = 0;
    this.showBanner('DUSK', 'THE FOREST IS WAKING', 2.8);
    this.sound.sfx('wave');
    this.toast('NIGHTFALL INCOMING — GET READY', C.orange, 3);
    for (const pad of this.world.pads) {
      if (pad.tower) spawnRing(this, pad.x, pad.y, C.purple4, 18, 50, 0.5);
    }
  }

  beginNight() {
    if (this.phase !== 'dusk') return;
    this.phase = 'night';
    this.phaseTime = 0;
    this.waveRunner = new WaveRunner(this.day);
    this.sound.setNight(true);
    this.toast('THE TENT MUST SURVIVE UNTIL SUNRISE', C.cream2, 4);
    this.menu = null;
  }

  nightCleared() {
    if (this.phase !== 'night') return;
    this.phase = 'dawn';
    this.phaseTime = this.dawnLength;
    this.waveRunner = null;
    this.projectiles = [];
    this.enemies = [];
    this.sound.setNight(false);
    this.sound.sfx('dawn');
    this.showBanner('SUNRISE', `NIGHT ${this.day} SURVIVED`, 4);
    const bonusWood = 8 + this.day * 2;
    const bonusStone = 6 + this.day;
    this.resources.wood += bonusWood;
    this.resources.stone += bonusStone;
    this.resources.berries += 2;
    this.resources.herbs += 2;
    this.toast(`SALVAGE: +${bonusWood} WOOD  +${bonusStone} STONE  +2 HERBS`, C.cream, 4.5);
    this.dog.hp = this.dog.effectiveMaxHp(this);
    this.world.tent.hp = Math.min(this.world.tent.maxHp, this.world.tent.hp + 22);
    this.victoryPending = this.day >= 5;
    if (this.victoryPending) {
      this.best = Math.max(this.best, this.day);
      localStorage.setItem(SAVE_KEY, String(this.best));
    }
    spawnParticles(this, this.world.campfire.x, this.world.campfire.y, 24, {
      colors: [C.gold, C.ember, C.cream, C.purple4],
      speed: 80,
      gravity: -20,
      life: 1.2,
      size: 2,
    });
  }

  finishDawn() {
    if (this.victoryPending) {
      this.phase = 'win';
      this.menu = null;
      this.banner = null;
      this.sound.sfx('upgrade');
      this.best = Math.max(this.best, 5);
      localStorage.setItem(SAVE_KEY, String(this.best));
      return;
    }
    this.day += 1;
    this.phase = 'day';
    this.phaseTime = this.dayLength;
    this.skipHold = 0;
    this.menu = null;
    this.waveRunner = null;
    this.pickups = [];
    this.projectiles = [];
    this.enemies = [];
    this.dog.hp = this.dog.effectiveMaxHp(this);
    this.dog.ko = 0;
    this.dog.x = WORLD.spawnDog.x;
    this.dog.y = WORLD.spawnDog.y;
    for (const node of this.world.nodes) {
      node.charges = node.maxCharges;
      node.shake = 0;
    }
    for (const c of this.world.critters) {
      c.alive = true;
      c.hp = 2;
      c.x = c.homeX;
      c.y = c.homeY;
      c.respawn = 0;
    }
    this.showBanner(`DAY ${this.day}`, 'THE FOREST REGROWS. GATHER AND FORTIFY', 3.5);
    this.toast('RESOURCES REGROWN — CHECK YOUR DEFENSES', C.cream2, 4);
    this.sound.sfx('dawn');
  }

  damageTent(amount) {
    const tent = this.world.tent;
    tent.hp -= amount;
    if (tent.hp <= 0) {
      tent.hp = 0;
      this.gameOver();
    }
  }

  gameOver() {
    if (this.phase === 'gameover') return;
    this.phase = 'gameover';
    this.sound.setNight(false);
    this.sound.sfx('lose');
    this.paused = false;
    this.menu = null;
    this.banner = null;
    this.prompt = null;
    this.shake = 14;
    spawnParticles(this, this.world.tent.x, this.world.tent.y - 16, 40, {
      colors: [C.cream3, C.brown2, C.red2, C.orange],
      speed: 90,
      gravity: 130,
      life: 1.4,
      size: 2,
    });
  }

  /* ------------------------------------------------------------------ */
  /* Menus                                                              */
  /* ------------------------------------------------------------------ */

  openPadMenu(pad) {
    this.menu = this.buildPadMenu(pad);
    this.sound.sfx('ui');
  }

  buildPadMenu(pad, keepIndex = 0) {
    const options = [];
    if (!pad.tower) {
      for (const [type, def] of Object.entries(TOWER_DEFS)) {
        options.push({
          label: def.name,
          desc: def.desc,
          cost: def.cost,
          icon: type === 'arrow' ? 'sword' : type === 'bramble' ? 'herbs' : 'fire',
          action: () => {
            if (!canAfford(this.resources, def.cost)) return false;
            pay(this.resources, def.cost);
            createTower(this, type, pad);
            this.stats.towersBuilt++;
            this.toast(`${def.name} BUILT`, C.gold, 2.2);
            this.menu = null;
            return true;
          },
        });
      }
    } else {
      const tower = pad.tower;
      const def = TOWER_DEFS[tower.type];
      const up = getUpgradeCost(tower);
      if (up) {
        options.push({
          label: `UPGRADE ${def.name}`,
          desc: `LEVEL ${tower.level} TO ${tower.level + 1}  ·  FULL REPAIR`,
          cost: up,
          level: `LV ${tower.level}/${def.levels.length}`,
          icon: 'upgrade',
          action: () => {
            if (!canAfford(this.resources, up)) return false;
            const ok = upgradeTower(this, pad);
            if (ok) {
              this.toast(`${def.name} UPGRADED`, C.gold, 2);
              this.refreshMenu();
            }
            return ok;
          },
        });
      }
      if (tower.hp < tower.maxHp) {
        const cost = { wood: 4, stone: 2 };
        options.push({
          label: 'REPAIR DEFENSE',
          desc: 'RESTORE 45 STRUCTURE',
          cost,
          action: () => {
            if (!canAfford(this.resources, cost)) return false;
            pay(this.resources, cost);
            tower.hp = Math.min(tower.maxHp, tower.hp + 45);
            spawnParticles(this, pad.x, pad.y - 8, 8, {
              colors: [C.gold, C.cream3, C.brown3],
              speed: 35,
              gravity: -20,
              life: 0.5,
            });
            this.sound.sfx('upgrade');
            this.refreshMenu();
            return true;
          },
        });
      }
      options.push({
        label: 'SALVAGE DEFENSE',
        desc: 'REFUND HALF THE MATERIALS',
        action: () => {
          sellTower(this, pad);
          this.refreshMenu();
          return true;
        },
      });
    }
    return {
      kind: 'pad',
      title: pad.tower ? 'DEFENSE' : 'BUILD DEFENSE',
      subtitle: pad.tower ? TOWER_DEFS[pad.tower.type].name : 'CHOOSE A DEFENSE',
      options,
      index: Math.min(keepIndex, Math.max(0, options.length - 1)),
      pad,
    };
  }

  openCampMenu() {
    const menu = this.buildCampMenu();
    if (!menu) {
      this.toast('THE CAMP IS FULLY UPGRADED', C.cream3, 2);
      return;
    }
    this.menu = menu;
    this.sound.sfx('ui');
  }

  buildCampMenu(keepIndex = 0) {
    const options = [];
    const tent = this.world.tent;
    const u = this.upgrades;

    if (tent.hp < tent.maxHp) {
      const cost = { wood: 5, herbs: 1 };
      options.push({
        label: 'PATCH THE TENT',
        desc: `RESTORE 50 TENT HP (${Math.ceil(tent.hp)}/${tent.maxHp})`,
        cost,
        icon: 'shield',
        action: () => {
          if (!canAfford(this.resources, cost)) return false;
          pay(this.resources, cost);
          tent.hp = Math.min(tent.maxHp, tent.hp + 50);
          spawnParticles(this, tent.x, tent.y - 16, 10, {
            colors: [C.cream, C.cream3, C.gold],
            speed: 35,
            gravity: -20,
            life: 0.6,
          });
          this.sound.sfx('upgrade');
          this.refreshMenu();
          return true;
        },
      });
    }
    if (u.tent < 2) {
      const cost = { wood: 14 + u.tent * 8, stone: 6 + u.tent * 4 };
      options.push({
        label: 'REINFORCE TENT',
        desc: `+40 MAX TENT HP  ·  FULLY REPAIRS`,
        cost,
        level: `LV ${u.tent + 1}/3`,
        icon: 'shield',
        action: () => {
          if (!canAfford(this.resources, cost)) return false;
          pay(this.resources, cost);
          u.tent++;
          tent.maxHp += 40;
          tent.hp = tent.maxHp;
          spawnRing(this, tent.x, tent.y - 10, C.gold, 34, 70, 0.5);
          this.sound.sfx('upgrade');
          this.refreshMenu();
          return true;
        },
      });
    }
    if (u.weapon < 2) {
      const cost = { stone: 10 + u.weapon * 8, wood: 4 + u.weapon * 4 };
      options.push({
        label: 'SHARPEN THE BLADE',
        desc: 'SIR PIP BITES HARDER (+4 DAMAGE)',
        cost,
        level: `LV ${u.weapon + 1}/3`,
        icon: 'sword',
        action: () => {
          if (!canAfford(this.resources, cost)) return false;
          pay(this.resources, cost);
          u.weapon++;
          spawnText(this, 'BITE UP!', this.dog.x, this.dog.y - 24, C.gold, { scale: 1 });
          this.sound.sfx('upgrade');
          this.refreshMenu();
          return true;
        },
      });
    }
    if (u.armor < 2) {
      const cost = { stone: 8 + u.armor * 8, herbs: 2 };
      options.push({
        label: 'REINFORCE ARMOR',
        desc: '+18 MAX HP  ·  REDUCES DAMAGE TAKEN',
        cost,
        level: `LV ${u.armor + 1}/3`,
        icon: 'shield',
        action: () => {
          if (!canAfford(this.resources, cost)) return false;
          pay(this.resources, cost);
          u.armor++;
          this.dog.hp = Math.min(this.dog.effectiveMaxHp(this), this.dog.hp + 18);
          spawnText(this, 'ARMOR UP!', this.dog.x, this.dog.y - 24, C.stone4, { scale: 1 });
          this.sound.sfx('upgrade');
          this.refreshMenu();
          return true;
        },
      });
    }
    if (u.fire < 2) {
      const cost = { wood: 10 + u.fire * 6, stone: 4 + u.fire * 4 };
      options.push({
        label: 'STOKE THE CAMPFIRE',
        desc: 'MORE LIGHT  ·  +12% DEFENSE DAMAGE',
        cost,
        level: `LV ${u.fire + 1}/3`,
        icon: 'fire',
        action: () => {
          if (!canAfford(this.resources, cost)) return false;
          pay(this.resources, cost);
          u.fire++;
          spawnRing(this, this.world.campfire.x, this.world.campfire.y, C.gold, 30, 80, 0.5);
          this.sound.sfx('upgrade');
          this.refreshMenu();
          return true;
        },
      });
    }

    if (!options.length) return null;
    return {
      kind: 'camp',
      title: 'CAMP UPGRADES',
      subtitle: 'SIR ROWAN SLEEPS',
      options,
      index: Math.min(keepIndex, options.length - 1),
    };
  }

  refreshMenu() {
    if (!this.menu) return;
    const keep = this.menu.index;
    if (this.menu.kind === 'pad') {
      const pad = this.menu.pad;
      this.menu = this.buildPadMenu(pad, keep);
    } else if (this.menu.kind === 'camp') {
      const rebuilt = this.buildCampMenu(keep);
      this.menu = rebuilt;
      if (!rebuilt) this.toast('THE CAMP IS FULLY UPGRADED', C.cream3, 2);
    }
  }

  closeMenu() {
    this.menu = null;
    this.sound.sfx('ui');
  }

  handleMenuInput() {
    const menu = this.menu;
    if (!menu) return;
    const n = menu.options.length;
    const input = this.input;
    if (input.pressed('ArrowUp', 'KeyW')) {
      menu.index = (menu.index - 1 + n) % n;
      this.sound.sfx('ui');
    }
    if (input.pressed('ArrowDown', 'KeyS')) {
      menu.index = (menu.index + 1) % n;
      this.sound.sfx('ui');
    }
    for (let i = 1; i <= 9; i++) {
      if (input.pressed(`Digit${i}`)) {
        if (i <= n) {
          menu.index = i - 1;
          this.executeMenuOption(i - 1);
          return;
        }
      }
    }
    if (input.pressed('Enter')) {
      this.executeMenuOption(menu.index);
      return;
    }
    const layout = menuLayout(this);
    if (layout && input.mouse.inside) {
      const { x, y } = input.mouse;
      for (let i = 0; i < layout.rows.length; i++) {
        const r = layout.rows[i];
        if (x >= r.x && x <= r.x + r.w && y >= r.y && y <= r.y + r.h) {
          menu.index = i;
          if (input.mouse.clicked) {
            this.executeMenuOption(i);
            return;
          }
        }
      }
    }
  }

  executeMenuOption(i) {
    const menu = this.menu;
    if (!menu) return;
    const opt = menu.options[i];
    if (!opt) return;
    if (opt.cost && !canAfford(this.resources, opt.cost)) {
      this.sound.sfx('error');
      this.toast('NOT ENOUGH MATERIALS', C.red, 1.8);
      return;
    }
    if (opt.action) opt.action();
  }

  /* ------------------------------------------------------------------ */
  /* Helpers                                                            */
  /* ------------------------------------------------------------------ */

  showBanner(title, sub, duration = 3) {
    this.banner = { title, sub, life: duration, maxLife: duration };
  }

  toast(text, color = C.cream2, duration = 3) {
    this.toasts.push({ text, color, life: duration, maxLife: duration });
    if (this.toasts.length > 5) this.toasts.shift();
  }

  updateToasts(dt) {
    for (let i = this.toasts.length - 1; i >= 0; i--) {
      this.toasts[i].life -= dt;
      if (this.toasts[i].life <= 0) this.toasts.splice(i, 1);
    }
  }

  nightProgress() {
    if (this.phase === 'dawn') return 1;
    if (this.phase !== 'night' || !this.waveRunner) return 0;
    const wr = this.waveRunner;
    if (wr.done) return 1;
    if (wr.state === 'intermission') {
      return clamp(wr.waveIndex / wr.totalWaves, 0, 1);
    }
    return clamp((wr.waveIndex - 1 + 0.5) / wr.totalWaves, 0, 1);
  }

  towerDamageMul() {
    return 1 + (this.upgrades.fire || 0) * 0.12;
  }

  darkness() {
    switch (this.phase) {
      case 'title':
        return 0.52;
      case 'day':
        return 0;
      case 'dusk':
        return 0.74 * (1 - this.phaseTime / this.duskLength);
      case 'night':
        return 0.8;
      case 'dawn':
        return 0.55 * clamp(this.phaseTime / this.dawnLength, 0, 1);
      case 'gameover':
        return 0.72;
      case 'win':
        return 0.1;
      default:
        return 0;
    }
  }

  /* ------------------------------------------------------------------ */
  /* Render                                                             */
  /* ------------------------------------------------------------------ */

  renderWorld() {
    const ctx = this.ctx;
    const t = this.time;
    const world = this.world;

    ctx.drawImage(world.bg, 0, 0);

    for (const pad of world.pads) {
      const near =
        this.nearNode === null &&
        this.dog &&
        dist(this.dog.x, this.dog.y, pad.x, pad.y) < 27 &&
        !this.menu;
      drawPad(ctx, pad, t, near);
    }

    const list = [];
    for (const node of world.nodes) {
      list.push({
        y: node.y,
        draw: () => drawNode(ctx, node, t, this.nearNode === node),
      });
    }
    list.push({ y: world.tent.y, draw: () => drawTentNode(ctx, world.tent, t) });
    list.push({
      y: world.campfire.y,
      draw: () => drawCampfire(ctx, world.campfire.x, world.campfire.y, t, this.upgrades.fire),
    });
    for (const pad of world.pads) {
      if (pad.tower) list.push({ y: pad.tower.y, draw: () => drawTower(ctx, pad.tower, t) });
    }
    for (const c of world.critters) {
      if (c.alive) list.push({ y: c.y, draw: () => drawRabbit(ctx, c, t) });
    }
    if (this.phase !== 'title') {
      list.push({ y: this.dog.y, draw: () => this.dog.render(ctx, t) });
    }
    for (const e of this.enemies) {
      if (!e.dead) {
        list.push({ y: e.y, draw: () => drawSpiderSafe(ctx, e, t) });
      }
    }
    for (const p of this.pickups) {
      list.push({ y: p.y, draw: () => drawPickup(ctx, p, t) });
    }

    list.sort((a, b) => a.y - b.y);
    for (const item of list) item.draw();
  }

  drawLighting() {
    const ctx = this.ctx;
    const dark = this.darkness();
    if (dark <= 0.01) return;
    const lc = this.lightCanvas;
    const lg = this.lightCtx;
    lg.clearRect(0, 0, 480, 270);
    lg.globalCompositeOperation = 'source-over';
    lg.fillStyle = `rgba(9,10,28,${dark})`;
    lg.fillRect(0, 0, 480, 270);

    lg.globalCompositeOperation = 'destination-out';
    const cut = (x, y, r, intensity = 1) => {
      const grad = lg.createRadialGradient(x, y, 0, x, y, r);
      grad.addColorStop(0, `rgba(0,0,0,${intensity})`);
      grad.addColorStop(0.55, `rgba(0,0,0,${intensity * 0.74})`);
      grad.addColorStop(1, 'rgba(0,0,0,0)');
      lg.fillStyle = grad;
      lg.beginPath();
      lg.arc(x, y, r, 0, TAU);
      lg.fill();
    };

    const fire = this.world.campfire;
    cut(fire.x, fire.y - 4, 92 + this.upgrades.fire * 16, 0.98);
    cut(this.world.tent.x, this.world.tent.y - 14, 42, 0.8);
    if (this.dog) cut(this.dog.x, this.dog.y - 6, this.dog.ko > 0 ? 18 : 44, 0.72);
    for (const pad of this.world.pads) {
      if (!pad.tower) continue;
      if (pad.tower.type === 'brazier') cut(pad.tower.x, pad.tower.y - 16, 46, 0.85);
      else cut(pad.tower.x, pad.tower.y - 8, 20, 0.5);
    }
    for (const node of this.world.nodes) {
      if (node.type === 'herbs' && node.charges > 0) {
        cut(node.x, node.y - 6, 14, 0.45);
      }
    }

    ctx.drawImage(lc, 0, 0);

    // Warm additive glow.
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    const glow = (x, y, r, color) => {
      const grad = ctx.createRadialGradient(x, y, 0, x, y, r);
      grad.addColorStop(0, color);
      grad.addColorStop(1, 'rgba(255,120,40,0)');
      ctx.fillStyle = grad;
      ctx.beginPath();
      ctx.arc(x, y, r, 0, TAU);
      ctx.fill();
    };
    const flicker = 0.85 + Math.sin(this.time * 7) * 0.08 + Math.sin(this.time * 13) * 0.04;
    glow(fire.x, fire.y - 5, (80 + this.upgrades.fire * 12) * flicker, 'rgba(255,140,60,0.16)');
    glow(this.world.tent.x + 24, this.world.tent.y - 15, 26, 'rgba(255,170,80,0.12)');
    for (const pad of this.world.pads) {
      if (pad.tower && pad.tower.type === 'brazier') {
        glow(pad.tower.x, pad.tower.y - 16, 34 * flicker, 'rgba(255,140,60,0.15)');
      }
    }
    ctx.restore();

    // Eyes watching from the treeline.
    if (this.phase === 'night' || this.phase === 'dusk' || this.phase === 'title') {
      const rng = mulberry32(99);
      for (let i = 0; i < 7; i++) {
        const x = 26 + rng() * 428;
        const y = 24 + rng() * 24 + (rng() < 0.5 ? 200 : 0);
        const blink = (Math.sin(this.time * 2 + i * 2.3) + 1) / 2;
        if (blink < 0.25) continue;
        ctx.globalAlpha = 0.5 + blink * 0.4;
        px(ctx, x, y, 2, 1, C.eye);
        px(ctx, x + 4, y, 2, 1, C.eye);
        ctx.globalAlpha = 1;
      }
    }
  }

  render() {
    const ctx = this.ctx;
    const t = this.time;
    ctx.save();
    let sx = 0;
    let sy = 0;
    if (this.shake > 0.2) {
      sx = Math.round((Math.random() - 0.5) * this.shake);
      sy = Math.round((Math.random() - 0.5) * this.shake);
    }
    ctx.translate(sx, sy);
    this.renderWorld();
    ctx.restore();

    this.drawLighting();

    // Projectiles and particles read better above the darkness.
    drawProjectiles(ctx, this);
    drawParticles(ctx, this);

    const inPlay = ['day', 'dusk', 'night', 'dawn'].includes(this.phase);
    if (inPlay) {
      drawHUD(ctx, this);
      if (this.menu) drawMenu(ctx, this);
      if (this.paused) drawPause(ctx, this);
    } else if (this.phase === 'title') {
      drawTitle(ctx, this);
    } else if (this.phase === 'gameover') {
      drawEndScreen(ctx, this, false);
    } else if (this.phase === 'win') {
      drawEndScreen(ctx, this, true);
    }

    drawCursor(ctx, this);
  }
}

function drawSpiderSafe(g, e, t) {
  drawSpider(g, e, t);
}
