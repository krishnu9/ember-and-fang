const PREVENT = new Set([
  'ArrowUp',
  'ArrowDown',
  'ArrowLeft',
  'ArrowRight',
  'Space',
  'Tab',
  'KeyQ',
  'KeyE',
  'KeyR',
  'KeyN',
  'KeyM',
  'KeyF',
]);

export class Input {
  constructor(canvas) {
    this.canvas = canvas;
    this.down = new Set();
    this.just = new Set();
    this.mouse = { x: 240, y: 135, down: false, clicked: false, inside: false };
    this.anyInput = false;

    window.addEventListener('keydown', (e) => {
      if (PREVENT.has(e.code)) e.preventDefault();
      if (e.repeat) return;
      this.down.add(e.code);
      this.just.add(e.code);
      this.anyInput = true;
    });
    window.addEventListener('keyup', (e) => {
      this.down.delete(e.code);
    });
    window.addEventListener('blur', () => {
      this.down.clear();
      this.mouse.down = false;
    });

    const toGame = (e) => {
      const r = canvas.getBoundingClientRect();
      this.mouse.x = ((e.clientX - r.left) / r.width) * canvas.width;
      this.mouse.y = ((e.clientY - r.top) / r.height) * canvas.height;
      this.mouse.inside =
        e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom;
    };
    canvas.addEventListener('pointermove', toGame);
    canvas.addEventListener('pointerdown', (e) => {
      toGame(e);
      if (e.button === 0) {
        this.mouse.down = true;
        this.mouse.clicked = true;
      }
      this.anyInput = true;
      if (e.button === 2) this.just.add('RightClick');
      if (e.pointerType === 'mouse') e.preventDefault();
    });
    window.addEventListener('pointerup', (e) => {
      if (e.button === 0) this.mouse.down = false;
    });
    canvas.addEventListener('contextmenu', (e) => e.preventDefault());
    canvas.addEventListener('pointerenter', () => (this.mouse.inside = true));
    canvas.addEventListener('pointerleave', () => (this.mouse.inside = false));
  }

  isDown(...codes) {
    return codes.some((c) => this.down.has(c));
  }

  pressed(...codes) {
    return codes.some((c) => this.just.has(c));
  }

  axis() {
    let x = 0;
    let y = 0;
    if (this.isDown('KeyA', 'ArrowLeft')) x -= 1;
    if (this.isDown('KeyD', 'ArrowRight')) x += 1;
    if (this.isDown('KeyW', 'ArrowUp')) y -= 1;
    if (this.isDown('KeyS', 'ArrowDown')) y += 1;
    if (x && y) {
      const inv = Math.SQRT1_2;
      x *= inv;
      y *= inv;
    }
    return { x, y };
  }

  /** Called once after update+render. */
  endFrame() {
    this.just.clear();
    this.mouse.clicked = false;
  }
}
