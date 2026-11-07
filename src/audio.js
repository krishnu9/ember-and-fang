// Procedural audio: tiny synth SFX, a soft ambient score, and night crickets.
export class Sound {
  constructor() {
    this.ctx = null;
    this.master = null;
    this.musicGain = null;
    this.muted = false;
    this.night = false;
    this.chordIndex = 0;
    this.nextChord = 0;
    this.nextPluck = 0;
    this.musicTimer = null;
    this.noiseBuffer = null;
    this._chords = [
      [220.0, 261.63, 329.63], // Am
      [174.61, 220.0, 261.63], // F
      [196.0, 246.94, 293.66], // G
      [130.81, 196.0, 261.63], // C
    ];
    this._scale = [440, 523.25, 587.33, 659.25, 783.99, 880, 1046.5];
  }

  init() {
    if (this.ctx) {
      if (this.ctx.state === 'suspended') this.ctx.resume();
      return;
    }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    this.ctx = new AC();
    this.master = this.ctx.createGain();
    this.master.gain.value = this.muted ? 0 : 0.55;
    this.master.connect(this.ctx.destination);

    this.musicGain = this.ctx.createGain();
    this.musicGain.gain.value = 0.12;
    this.musicGain.connect(this.master);

    // Soft wind bed.
    this.noiseBuffer = this._makeNoise(2);
    const wind = this.ctx.createBufferSource();
    wind.buffer = this.noiseBuffer;
    wind.loop = true;
    const windFilter = this.ctx.createBiquadFilter();
    windFilter.type = 'lowpass';
    windFilter.frequency.value = 420;
    const windGain = this.ctx.createGain();
    windGain.gain.value = 0.045;
    wind.connect(windFilter).connect(windGain).connect(this.master);
    wind.start();

    this.nextChord = this.ctx.currentTime + 0.4;
    this.nextPluck = this.ctx.currentTime + 2.2;
    this.musicTimer = setInterval(() => this._schedule(), 500);
  }

  _makeNoise(seconds) {
    const len = Math.floor(this.ctx.sampleRate * seconds);
    const buffer = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < len; i++) data[i] = Math.random() * 2 - 1;
    return buffer;
  }

  setMuted(v) {
    this.muted = v;
    if (this.master) {
      this.master.gain.setTargetAtTime(v ? 0 : 0.55, this.ctx.currentTime, 0.05);
    }
  }

  toggleMute() {
    this.setMuted(!this.muted);
    return this.muted;
  }

  setNight(v) {
    if (this.night === v) return;
    this.night = v;
    if (this.musicGain && this.ctx) {
      this.musicGain.gain.setTargetAtTime(v ? 0.09 : 0.12, this.ctx.currentTime, 1.5);
    }
  }

  _schedule() {
    if (!this.ctx || this.ctx.state !== 'running' || this.muted) return;
    const now = this.ctx.currentTime;
    if (this.nextChord < now + 1.5) {
      const chord = this._chords[this.chordIndex % this._chords.length];
      this.chordIndex++;
      this._pad(chord, this.nextChord, 6.5);
      this.nextChord += 6.8;
    }
    if (this.nextPluck < now + 0.5) {
      const note = this._scale[Math.floor(Math.random() * this._scale.length)];
      this._pluck(note, this.nextPluck, this.night ? 0.06 : 0.045);
      this.nextPluck += 0.9 + Math.random() * 1.6;
    }
  }

  _pad(chord, t, dur) {
    for (const f of chord) {
      for (const detune of [-4, 4]) {
        const o = this.ctx.createOscillator();
        const g = this.ctx.createGain();
        o.type = 'triangle';
        o.frequency.value = f;
        o.detune.value = detune;
        g.gain.setValueAtTime(0.0001, t);
        g.gain.linearRampToValueAtTime(0.035, t + 2.2);
        g.gain.linearRampToValueAtTime(0.0001, t + dur);
        o.connect(g).connect(this.musicGain);
        o.start(t);
        o.stop(t + dur + 0.1);
      }
    }
  }

  _pluck(freq, t, vol = 0.05) {
    const o = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    o.type = 'sine';
    o.frequency.value = freq;
    g.gain.setValueAtTime(0.0001, t);
    g.gain.linearRampToValueAtTime(vol, t + 0.01);
    g.gain.exponentialRampToValueAtTime(0.0001, t + 0.9);
    o.connect(g).connect(this.musicGain);
    o.start(t);
    o.stop(t + 1);
  }

  _tone(freq, dur, type = 'square', vol = 0.08, slideTo = null, when = 0) {
    if (!this.ctx) return;
    const t = this.ctx.currentTime + when;
    const o = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    o.type = type;
    o.frequency.setValueAtTime(freq, t);
    if (slideTo) o.frequency.exponentialRampToValueAtTime(Math.max(20, slideTo), t + dur);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.linearRampToValueAtTime(vol, t + 0.008);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g).connect(this.master);
    o.start(t);
    o.stop(t + dur + 0.02);
  }

  _noise(dur, vol = 0.1, freq = 1200, type = 'bandpass', when = 0) {
    if (!this.ctx || !this.noiseBuffer) return;
    const t = this.ctx.currentTime + when;
    const src = this.ctx.createBufferSource();
    src.buffer = this.noiseBuffer;
    const f = this.ctx.createBiquadFilter();
    f.type = type;
    f.frequency.value = freq;
    f.Q.value = 1.1;
    const g = this.ctx.createGain();
    g.gain.setValueAtTime(vol, t);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    src.connect(f).connect(g).connect(this.master);
    src.start(t);
    src.stop(t + dur + 0.02);
  }

  sfx(name) {
    if (!this.ctx || this.muted) return;
    switch (name) {
      case 'bite':
        this._noise(0.08, 0.09, 1800);
        this._tone(220, 0.06, 'square', 0.05, 120);
        break;
      case 'biteHit':
        this._noise(0.11, 0.13, 900);
        this._tone(150, 0.1, 'square', 0.07, 60);
        break;
      case 'crit':
        this._tone(880, 0.09, 'square', 0.06, 1320);
        this._tone(1320, 0.12, 'square', 0.04, 1760, 0.05);
        break;
      case 'hurt':
        this._tone(190, 0.22, 'sawtooth', 0.09, 70);
        this._noise(0.15, 0.08, 500, 'lowpass');
        break;
      case 'gather':
        this._tone(520, 0.08, 'triangle', 0.09);
        this._tone(780, 0.1, 'triangle', 0.07, null, 0.06);
        break;
      case 'pickup':
        this._tone(660, 0.07, 'square', 0.05);
        this._tone(990, 0.09, 'square', 0.04, null, 0.05);
        break;
      case 'build':
        this._tone(110, 0.16, 'square', 0.08, 80);
        this._noise(0.12, 0.08, 700);
        this._tone(660, 0.12, 'triangle', 0.06, null, 0.1);
        break;
      case 'upgrade':
        [523, 659, 784, 1046].forEach((f, i) => this._tone(f, 0.16, 'triangle', 0.06, null, i * 0.06));
        break;
      case 'dash':
        this._noise(0.18, 0.1, 1500, 'highpass');
        this._tone(320, 0.14, 'sine', 0.04, 620);
        break;
      case 'bark':
        this._tone(220, 0.13, 'sawtooth', 0.1, 110);
        this._tone(180, 0.18, 'square', 0.08, 70, 0.09);
        this._noise(0.14, 0.1, 600, 'lowpass');
        break;
      case 'arrow':
        this._noise(0.06, 0.045, 2400, 'highpass');
        break;
      case 'fire':
        this._noise(0.16, 0.07, 800, 'lowpass');
        break;
      case 'explode':
        this._noise(0.28, 0.14, 420, 'lowpass');
        this._tone(90, 0.24, 'sine', 0.1, 40);
        break;
      case 'wave':
        this._tone(98, 0.7, 'sawtooth', 0.08, 84);
        this._tone(147, 0.8, 'sawtooth', 0.05, 110, 0.22);
        this._noise(0.7, 0.03, 300, 'lowpass');
        break;
      case 'dawn':
        [392, 523, 659, 784, 1046].forEach((f, i) =>
          this._tone(f, 0.5, 'triangle', 0.06, null, i * 0.12),
        );
        break;
      case 'lose':
        [392, 330, 262, 196, 131].forEach((f, i) =>
          this._tone(f, 0.5, 'sawtooth', 0.055, null, i * 0.16),
        );
        break;
      case 'ui':
        this._tone(600, 0.05, 'square', 0.04);
        break;
      case 'error':
        this._tone(160, 0.12, 'square', 0.05, 120);
        break;
      case 'boss':
        this._tone(70, 1.2, 'sawtooth', 0.09, 55);
        this._noise(1.0, 0.05, 200, 'lowpass');
        break;
      case 'cricket': {
        if (!this.ctx) return;
        const base = 3200 + Math.random() * 900;
        for (let i = 0; i < 3; i++) {
          this._tone(base, 0.045, 'sine', 0.012, base * 0.94, i * 0.075);
        }
        break;
      }
      default:
        break;
    }
  }
}
