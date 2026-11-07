import { C } from './palette.js';
import { spawnEnemy } from './enemies.js';
import { spawnParticles } from './particles.js';

export function buildWaves(day) {
  const n = day;
  const armored = Math.max(0, n - 1);
  const boss = n % 5 === 0 ? 1 : 0;
  return [
    {
      groups: [
        { type: 'crawler', count: 3 + n },
        ...(n >= 3 ? [{ type: 'runner', count: 2 }] : []),
      ],
      gates: [0, 2],
      interval: 0.85,
    },
    {
      groups: [
        { type: 'crawler', count: 4 + n },
        { type: 'runner', count: n >= 2 ? 1 + Math.floor(n * 0.4) : 0 },
      ].filter((g) => g.count > 0),
      gates: [1, 3],
      interval: 0.75,
    },
    {
      groups: [
        { type: 'crawler', count: 5 + n },
        { type: 'runner', count: n >= 2 ? 1 + n : 0 },
        ...(armored > 0 ? [{ type: 'armored', count: armored }] : []),
        ...(boss ? [{ type: 'boss', count: 1 }] : []),
      ].filter((g) => g.count > 0),
      gates: [0, 1, 2, 3],
      interval: 0.7,
    },
  ];
}

function interleave(groups) {
  const queues = groups.map((g) => Array.from({ length: g.count }, () => g.type));
  const out = [];
  let added = true;
  while (added) {
    added = false;
    for (const q of queues) {
      if (q.length) {
        out.push(q.shift());
        added = true;
      }
    }
  }
  return out;
}

export class WaveRunner {
  constructor(day) {
    this.day = day;
    this.waves = buildWaves(day);
    this.waveIndex = 0; // next wave to start
    this.state = 'intermission';
    this.timer = 3.2;
    this.queue = [];
    this.spawnTimer = 0;
    this.gateCursor = 0;
    this.done = false;
    this.waveGates = [0, 2];
    this.waveInterval = 0.8;
    this.first = true;
  }

  get waveNumber() {
    if (this.state === 'spawning' || this.state === 'waiting') return this.waveIndex;
    return Math.min(this.waves.length, this.waveIndex + 1);
  }

  get totalWaves() {
    return this.waves.length;
  }

  get finished() {
    return this.done;
  }

  startWave(game) {
    const wave = this.waves[this.waveIndex];
    this.queue = interleave(wave.groups);
    this.spawnTimer = this.first ? 0.3 : 0.6;
    this.state = 'spawning';
    this.gateCursor = 0;
    this.waveGates = wave.gates;
    this.waveInterval = wave.interval;
    this.waveIndex++;
    const final = this.waveIndex === this.waves.length;
    game.showBanner(
      final ? `THE FINAL WAVE` : `WAVE ${this.waveIndex}`,
      this.waveSubtitle(wave.groups),
      2.5,
    );
    game.sound.sfx('wave');
    for (const gateIdx of wave.gates) {
      const gate = game.world.gates[gateIdx];
      spawnParticles(game, gate.x, gate.y, 12, {
        colors: [C.green3, C.green2, C.brown2],
        speed: 30,
        gravity: -25,
        life: 1,
        type: 'dust',
      });
    }
  }

  waveSubtitle(groups) {
    const counts = {};
    for (const g of groups) counts[g.type] = (counts[g.type] || 0) + g.count;
    const bits = [];
    if (counts.crawler) bits.push(`${counts.crawler} CRAWLERS`);
    if (counts.runner) bits.push(`${counts.runner} SKITTERERS`);
    if (counts.armored) bits.push(`${counts.armored} CARAPACES`);
    if (counts.boss) bits.push('THE WIDOW');
    return bits.join(' · ');
  }

  update(game, dt) {
    if (this.done) return;

    if (this.state === 'intermission') {
      this.timer -= dt;
      if (this.timer <= 0) {
        if (this.waveIndex >= this.waves.length) {
          this.done = true;
          game.nightCleared();
          return;
        }
        this.startWave(game);
        this.first = false;
      }
      return;
    }

    if (this.state === 'spawning') {
      this.spawnTimer -= dt;
      if (this.spawnTimer <= 0 && this.queue.length) {
        const type = this.queue.shift();
        const gates = this.waveGates;
        const gateIdx = gates[this.gateCursor % gates.length];
        this.gateCursor++;
        spawnEnemy(game, type, gateIdx);
        this.spawnTimer = type === 'boss' ? 1.8 : this.waveInterval;
      }
      if (!this.queue.length) {
        this.state = 'waiting';
        this.timer = 0.4;
      }
      return;
    }

    if (this.state === 'waiting') {
      this.timer -= dt;
      if (this.timer > 0) return;
      if (game.enemies.some((e) => !e.dead)) {
        this.timer = 0.4;
        return;
      }
      if (this.waveIndex >= this.waves.length) {
        this.done = true;
        this.state = 'done';
        game.nightCleared();
      } else {
        this.state = 'intermission';
        this.timer = 7;
        const next = this.waves[this.waveIndex];
        game.showBanner('A MOMENT TO BREATHE', `NEXT: ${this.waveSubtitle(next.groups)}`, 3.4);
        game.toast('REPAIR OR UPGRADE (E) BEFORE THE NEXT WAVE', C.cream2, 3.5);
      }
    }
  }
}
