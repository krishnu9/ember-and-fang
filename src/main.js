import { Input } from './input.js';
import { Sound } from './audio.js';
import { Game } from './game.js';
import { validateFont } from './font.js';

const canvas = document.getElementById('game');
const input = new Input(canvas);
const sound = new Sound();
const game = new Game(canvas, input, sound);

validateFont();
window.__game = game;

function resize() {
  const pad = 18;
  const maxW = window.innerWidth - pad;
  const maxH = window.innerHeight - pad;
  const scale = Math.max(1, Math.min(maxW / 480, maxH / 270, 6));
  canvas.style.width = `${Math.floor(480 * scale)}px`;
  canvas.style.height = `${Math.floor(270 * scale)}px`;
}
window.addEventListener('resize', resize);
resize();

// Audio can only start after a user gesture.
const unlock = () => {
  sound.init();
};
window.addEventListener('pointerdown', unlock, { once: true });
window.addEventListener('keydown', unlock, { once: true });

window.addEventListener('keydown', (e) => {
  if (e.code === 'KeyF') {
    if (!document.fullscreenElement) {
      document.documentElement.requestFullscreen?.().catch(() => {});
    } else {
      document.exitFullscreen?.().catch(() => {});
    }
  }
});

let last = performance.now();
let pausedByVisibility = false;

document.addEventListener('visibilitychange', () => {
  if (document.hidden) {
    pausedByVisibility = true;
  } else if (pausedByVisibility) {
    pausedByVisibility = false;
    last = performance.now();
  }
});

function frame(now) {
  let dt = (now - last) / 1000;
  last = now;
  if (!Number.isFinite(dt) || dt < 0) dt = 0;
  dt = Math.min(dt, 0.05);

  game.update(dt);
  game.render();
  input.endFrame();

  requestAnimationFrame(frame);
}

requestAnimationFrame(frame);
