import { C } from './palette.js';
import { drawText, textWidth } from './font.js';
import { px, pixelCircle, drawIcon, blit, SPRITES, SPIDER_SPRITES, drawFlame } from './art.js';
import { TOWER_DEFS, canAfford } from './towers.js';
import { TAU } from './util.js';

const PANEL = 'rgba(15,12,22,0.82)';
const PANEL_SOLID = 'rgba(18,14,26,0.94)';
const BORDER = '#4a3550';
const BORDER_LIGHT = '#6b4d6e';

function panel(g, x, y, w, h, opts = {}) {
  x = Math.round(x);
  y = Math.round(y);
  g.fillStyle = opts.border || BORDER;
  g.fillRect(x, y, w, h);
  g.fillStyle = opts.fill || PANEL;
  g.fillRect(x + 1, y + 1, w - 2, h - 2);
  if (opts.highlight !== false) {
    g.fillStyle = 'rgba(255,240,210,0.06)';
    g.fillRect(x + 1, y + 1, w - 2, 1);
  }
  if (opts.strong) {
    px(g, x, y, 3, 1, C.gold2);
    px(g, x, y, 1, 3, C.gold2);
    px(g, x + w - 3, y + h - 1, 3, 1, C.gold2);
    px(g, x + w - 1, y + h - 3, 1, 3, C.gold2);
  }
}

function drawBar(g, x, y, w, h, pct, color, opts = {}) {
  g.fillStyle = C.ink;
  g.fillRect(x - 1, y - 1, w + 2, h + 2);
  g.fillStyle = opts.bg || '#2a2030';
  g.fillRect(x, y, w, h);
  const fill = Math.max(0, Math.min(1, pct));
  const fw = Math.round(w * fill);
  if (fw > 0) {
    g.fillStyle = color;
    g.fillRect(x, y, fw, h);
    g.fillStyle = 'rgba(255,255,255,0.22)';
    g.fillRect(x, y, fw, 1);
  }
  for (let i = 12; i < w; i += 12) {
    g.fillStyle = 'rgba(0,0,0,0.25)';
    g.fillRect(x + i, y, 1, h);
  }
}

function timeString(seconds) {
  const s = Math.max(0, Math.ceil(seconds));
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
}

export function drawHUD(ctx, game) {
  const dog = game.dog;
  const tent = game.world.tent;
  const phase = game.phase;

  /* ---- Left: dog + tent ---- */
  panel(ctx, 6, 6, 158, 38);
  drawIcon(ctx, 'paw', 11, 10, 1);
  drawText(ctx, 'SIR PIP', 22, 11, C.cream, { scale: 1 });
  const hpPct = dog.hp / dog.effectiveMaxHp(game);
  const hpColor = hpPct > 0.55 ? C.green4 : hpPct > 0.28 ? C.gold : C.red;
  drawText(
    ctx,
    `${Math.ceil(dog.hp)}/${Math.round(dog.effectiveMaxHp(game))}`,
    157,
    11,
    dog.ko > 0 ? C.eye : C.cream2,
    { scale: 1, align: 'right' },
  );
  drawBar(ctx, 11, 20, 145, 4, hpPct, dog.ko > 0 ? C.red2 : hpColor);
  drawIcon(ctx, 'bag', 11, 29, 1);
  drawText(ctx, 'TENT', 22, 30, C.cream3, { scale: 1 });
  drawBar(
    ctx,
    52,
    32,
    104,
    3,
    tent.hp / tent.maxHp,
    tent.hp / tent.maxHp > 0.4 ? C.gold : C.red,
  );

  /* ---- Center: phase ---- */
  panel(ctx, 170, 6, 140, 38);
  const isNight = phase === 'night';
  drawIcon(ctx, isNight ? 'moon' : 'sun', 176, 11, 1);
  let label = 'DAY';
  let sub = timeString(game.phaseTime);
  if (phase === 'dusk') {
    label = 'DUSK';
    sub = 'THE TREES STIR';
  } else if (phase === 'night') {
    label = `NIGHT ${game.day}`;
    const wr = game.waveRunner;
    sub = wr ? `WAVE ${wr.waveNumber}/${wr.totalWaves}` : 'DEFEND';
  } else if (phase === 'dawn') {
    label = 'SUNRISE';
    sub = 'YOU SURVIVED';
  } else if (phase === 'win') {
    label = 'DAWN';
    sub = 'RESCUED';
  }
  drawText(ctx, label, 188, 11, isNight ? C.blue4 : C.gold, { scale: 1 });
  drawText(ctx, sub, 303, 11, C.cream2, { scale: 1, align: 'right' });
  if (phase === 'day') {
    drawBar(ctx, 177, 23, 126, 4, game.phaseTime / game.dayLength, C.gold);
    drawBar(ctx, 177, 30, 126, 2, game.nightProgress(), C.purple3);
  } else if (phase === 'night') {
    const wr = game.waveRunner;
    const total = wr ? wr.queue.length + game.enemies.length : 0;
    drawBar(ctx, 177, 23, 126, 4, game.nightProgress(), C.purple4);
    drawText(
      ctx,
      wr && wr.state === 'intermission' ? 'NEXT WAVE INCOMING' : `${total} SPIDERS LEFT`,
      177,
      31,
      C.cream3,
      { scale: 1 },
    );
  } else if (phase === 'dusk') {
    drawBar(ctx, 177, 23, 126, 4, 1 - game.phaseTime / game.duskLength, C.purple3);
  } else {
    drawBar(ctx, 177, 23, 126, 4, 1 - Math.max(0, game.phaseTime) / 5, C.gold);
  }

  /* ---- Right: resources ---- */
  panel(ctx, 314, 6, 160, 26);
  const res = game.resources;
  const list = [
    ['wood', res.wood],
    ['stone', res.stone],
    ['berries', res.berries],
    ['herbs', res.herbs],
  ];
  list.forEach(([kind, amount], i) => {
    const x = 320 + i * 38;
    drawIcon(ctx, kind, x, 12, 1);
    drawText(ctx, String(amount), x + 10, 13, C.cream, { scale: 1 });
  });

  /* ---- Bottom-left: abilities ---- */
  const abilities = [
    { icon: 'sword', key: 'LMB', cd: 0, max: 1, label: 'BITE' },
    {
      icon: 'paw',
      key: 'SPC',
      cd: dog.dashCd,
      max: 3.4,
      label: 'DASH',
    },
    { icon: 'fire', key: 'Q', cd: dog.barkCd, max: 10.5, label: 'BARK' },
    { icon: 'berries', key: 'R', cd: 0, max: 1, label: 'EAT' },
  ];
  const bx = 6;
  const by = 238;
  panel(ctx, bx, by, 230, 26);
  abilities.forEach((ab, i) => {
    const x = bx + 6 + i * 55;
    const ready = ab.cd <= 0;
    ctx.fillStyle = C.ink2;
    ctx.fillRect(x, by + 4, 18, 18);
    px(ctx, x, by + 4, 18, 1, ready ? C.gold2 : C.ink3);
    drawIcon(ctx, ab.icon, x + 6, by + 9, 1);
    if (!ready) {
      const frac = Math.min(1, ab.cd / ab.max);
      ctx.globalAlpha = 0.64;
      ctx.fillStyle = C.black;
      ctx.fillRect(x, by + 4, 18, Math.ceil(18 * frac));
      ctx.globalAlpha = 1;
      drawText(ctx, String(Math.ceil(ab.cd)), x + 9, by + 9, C.cream2, {
        scale: 1,
        align: 'center',
      });
    }
    const dim = i === 3 && res.berries <= 0;
    drawText(ctx, ab.label, x + 22, by + 6, ready && !dim ? C.cream2 : C.cream3, { scale: 1 });
    drawText(ctx, ab.key, x + 22, by + 15, ready && !dim ? C.gold : C.cream3, { scale: 1 });
    if (i === 3) {
      drawText(ctx, `x${res.berries}`, x + 42, by + 6, dim ? C.red2 : C.gold, {
        scale: 1,
      });
    }
    if (i < 3) px(ctx, x + 50, by + 5, 1, 15, C.ink3);
  });

  /* ---- Bottom-right hint ---- */
  let hint = '';
  if (phase === 'day') {
    hint = dayHint(game);
  } else if (phase === 'night') {
    hint = 'STOP THEM BEFORE THE TENT';
  }
  if (hint) {
    drawText(ctx, hint, 470, 252, 'rgba(244,227,193,0.55)', { scale: 1, align: 'right' });
  }

  /* ---- Interaction prompt ---- */
  if (game.prompt) {
    const w = Math.max(90, textWidth(game.prompt.text, 1) + 26);
    const x = 240 - w / 2;
    panel(ctx, x, 216, w, 17, { fill: 'rgba(12,9,18,0.88)' });
    drawText(ctx, game.prompt.text, 240, 221, game.prompt.color || C.cream, {
      scale: 1,
      align: 'center',
    });
    if (game.gatherProgress > 0) {
      drawBar(ctx, x + 8, 229, w - 16, 2, game.gatherProgress, C.gold);
    }
  }

  /* ---- Toasts ---- */
  const toasts = game.toasts.slice(-3);
  toasts.forEach((toast, i) => {
    const a = Math.min(1, toast.life * 2, (toast.maxLife - toast.life) * 4 + 0.2);
    ctx.globalAlpha = a;
    const tw = textWidth(toast.text, 1);
    const x = 240 - tw / 2;
    const y = 206 - (toasts.length - 1 - i) * 13;
    ctx.fillStyle = 'rgba(10,8,15,0.7)';
    ctx.fillRect(x - 6, y - 3, tw + 12, 13);
    drawText(ctx, toast.text, 240, y, toast.color || C.cream2, {
      scale: 1,
      align: 'center',
      shadow: C.black,
    });
    ctx.globalAlpha = 1;
  });

  /* ---- Banner ---- */
  if (game.banner && game.banner.life > 0) {
    const b = game.banner;
    const fadeIn = Math.min(1, (b.maxLife - b.life) * 3);
    const fadeOut = Math.min(1, b.life * 2.2);
    const a = Math.min(fadeIn, fadeOut);
    ctx.globalAlpha = a;
    ctx.fillStyle = 'rgba(10,7,14,0.55)';
    ctx.fillRect(0, 86, 480, 46);
    ctx.fillStyle = 'rgba(240,182,74,0.6)';
    ctx.fillRect(120, 86, 240, 1);
    ctx.fillRect(120, 131, 240, 1);
    drawText(ctx, b.title, 240, 94, C.gold, {
      scale: 2,
      align: 'center',
      shadow: C.black,
    });
    drawText(ctx, b.sub, 240, 118, C.cream2, {
      scale: 1,
      align: 'center',
      shadow: C.black,
    });
    ctx.globalAlpha = 1;
  }

  /* ---- Night wave pips ---- */
  if (game.waveRunner && (phase === 'night' || phase === 'dusk')) {
    const wr = game.waveRunner;
    for (let i = 0; i < wr.totalWaves; i++) {
      const active = i < wr.waveNumber;
      const x = 240 - (wr.totalWaves * 9) / 2 + i * 9;
      ctx.fillStyle = active ? C.purple4 : C.ink3;
      ctx.fillRect(Math.round(x), 47, 6, 3);
    }
  }
}

function dayHint(game) {
  if (game.day === 1 && !game.hints.gathered) return 'HOLD E TO GATHER';
  if (game.phaseTime < 12) return 'NIGHTFALL IS CLOSE';
  return 'HOLD N TO CALL NIGHT EARLY';
}

/* ------------------------------------------------------------------ */
/* Menus                                                              */
/* ------------------------------------------------------------------ */

export function menuLayout(game) {
  const m = game.menu;
  if (!m) return null;
  const w = 322;
  const rowH = 34;
  const height = 48 + m.options.length * rowH + 22;
  const x = Math.round((480 - w) / 2);
  const y = Math.round(Math.max(10, Math.min(270 - height - 10, 135 - height / 2)));
  return { x, y, w, h: height, rowH, rows: m.options.map((_, i) => ({
    x: x + 8,
    y: y + 44 + i * rowH,
    w: w - 16,
    h: rowH - 4,
  })) };
}

export function drawMenu(ctx, game) {
  const m = game.menu;
  if (!m) return;
  const layout = menuLayout(game);
  if (!layout) return;

  ctx.fillStyle = 'rgba(7,5,11,0.6)';
  ctx.fillRect(0, 0, 480, 270);

  panel(ctx, layout.x, layout.y, layout.w, layout.h, {
    fill: 'rgba(24,18,28,0.97)',
    border: C.gold3,
    strong: true,
  });
  // Header
  drawText(ctx, m.title, layout.x + 14, layout.y + 10, C.gold, {
    scale: 2,
    shadow: C.black,
  });
  if (m.subtitle) {
    drawText(ctx, m.subtitle, layout.x + layout.w - 14, layout.y + 16, C.cream3, {
      scale: 1,
      align: 'right',
    });
  }
  ctx.fillStyle = C.ink3;
  ctx.fillRect(layout.x + 10, layout.y + 36, layout.w - 20, 1);
  px(ctx, layout.x + 10, layout.y + 36, 26, 1, C.gold2);

  m.options.forEach((opt, i) => {
    const r = layout.rows[i];
    const selected = i === m.index;
    const affordable = !opt.cost || canAfford(game.resources, opt.cost);
    if (selected) {
      ctx.fillStyle = 'rgba(240,182,74,0.12)';
      ctx.fillRect(r.x, r.y, r.w, r.h);
      px(ctx, r.x, r.y, 2, r.h, C.gold);
      px(ctx, r.x + r.w - 1, r.y, 1, r.h, C.gold3);
    }
    // Number badge
    const badgeColor = affordable ? C.ink2 : C.red3;
    ctx.fillStyle = badgeColor;
    ctx.fillRect(r.x + 4, r.y + 6, 12, 12);
    drawText(ctx, String(i + 1), r.x + 10, r.y + 8, affordable ? C.gold : C.cream3, {
      scale: 1,
      align: 'center',
    });
    drawText(
      ctx,
      opt.label,
      r.x + 22,
      r.y + 6,
      affordable ? (selected ? C.cream : C.cream2) : C.cream3,
      { scale: 1 },
    );
    if (opt.desc) {
      ctx.save();
      ctx.beginPath();
      ctx.rect(r.x, r.y, r.w - 4, r.h);
      ctx.clip();
      drawText(
        ctx,
        opt.desc,
        r.x + 22,
        r.y + 17,
        affordable ? 'rgba(217,195,155,0.86)' : C.cream3,
        { scale: 1 },
      );
      ctx.restore();
    }
    if (opt.cost) {
      drawCost(ctx, opt.cost, r.x + r.w - 6, r.y + 5, affordable);
    }
    if (opt.level) {
      drawText(ctx, opt.level, r.x + r.w - 6, r.y + 18, C.gold2, { scale: 1, align: 'right' });
    }
    if (opt.icon && !opt.cost) {
      drawIcon(ctx, opt.icon, r.x + r.w - 16, r.y + 5, 1);
    }
  });

  const footer = 'ENTER SELECT  ·  ESC CLOSE';
  drawText(ctx, footer, 240, layout.y + layout.h - 14, C.cream3, {
    scale: 1,
    align: 'center',
  });
}

function drawCost(ctx, cost, xRight, y, affordable) {
  const entries = Object.entries(cost);
  let total = 0;
  for (const [k, v] of entries) total += 13 + textWidth(String(v), 1);
  total += (entries.length - 1) * 5;
  let x = xRight - total;
  for (const [k, v] of entries) {
    drawIcon(ctx, k, x, y, 1);
    drawText(ctx, String(v), x + 9, y + 1, affordable ? C.cream : C.red, { scale: 1 });
    x += 13 + textWidth(String(v), 1) + 5;
  }
}

/* ------------------------------------------------------------------ */
/* Title / end screens                                                */
/* ------------------------------------------------------------------ */

function vignette(ctx) {
  const grad = ctx.createRadialGradient(240, 130, 70, 240, 135, 280);
  grad.addColorStop(0, 'rgba(0,0,0,0)');
  grad.addColorStop(1, 'rgba(5,4,10,0.75)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 480, 270);
}

export function drawTitle(ctx, game) {
  const t = game.time;
  vignette(ctx);
  ctx.fillStyle = 'rgba(8,6,14,0.35)';
  ctx.fillRect(0, 0, 480, 270);

  // Decorative dog and spider flanking the title.
  ctx.save();
  ctx.translate(120, 110);
  ctx.scale(2, 2);
  blit(ctx, SPRITES.dogIdle, -8, -16);
  ctx.restore();
  ctx.save();
  ctx.translate(360, 106);
  ctx.scale(2, 2);
  ctx.globalAlpha = 0.9;
  blit(ctx, SPIDER_SPRITES.crawler[Math.floor(t * 3) % 2], -6, -10);
  ctx.globalAlpha = 1;
  ctx.restore();

  drawText(ctx, 'EMBER', 240, 36, C.gold, {
    scale: 5,
    align: 'center',
    shadow: '#3a1f2e',
  });
  drawText(ctx, '& FANG', 240, 74, C.gold, {
    scale: 5,
    align: 'center',
    shadow: '#3a1f2e',
  });
  drawText(ctx, "A KNIGHT'S BEST FRIEND", 240, 124, C.cream2, {
    scale: 1,
    align: 'center',
    shadow: C.black,
  });

  const blink = Math.sin(t * 4) > -0.3;
  if (blink) {
    drawText(ctx, 'CLICK OR PRESS ENTER', 240, 143, C.cream, {
      scale: 2,
      align: 'center',
      shadow: C.black,
    });
  }
  drawText(ctx, 'SIR ROWAN SLEEPS. SIR PIP MUST HOLD THE CAMP TILL DAWN.', 240, 166, C.cream3, {
    scale: 1,
    align: 'center',
    shadow: C.black,
  });

  panel(ctx, 62, 184, 356, 68, { fill: 'rgba(12,9,18,0.8)' });
  drawText(ctx, 'DAY - GATHER & BUILD', 78, 193, C.gold, { scale: 1 });
  drawText(ctx, 'WASD MOVE · HOLD E GATHER / INTERACT', 78, 204, C.cream2, { scale: 1 });
  drawText(ctx, 'E AT PADS BUILD · E AT TENT UPGRADE', 78, 215, C.cream2, { scale: 1 });
  drawText(ctx, 'NIGHT - DEFEND THE TENT', 78, 228, C.eye, { scale: 1 });
  drawText(ctx, 'LMB BITE · SPACE DASH · Q BARK · R BERRY', 78, 239, C.cream2, { scale: 1 });

  drawText(ctx, 'SURVIVE 5 NIGHTS', 240, 262, C.gold2, {
    scale: 1,
    align: 'center',
  });
}

export function drawEndScreen(ctx, game, victory) {
  vignette(ctx);
  ctx.fillStyle = victory ? 'rgba(40,28,18,0.42)' : 'rgba(30,4,14,0.55)';
  ctx.fillRect(0, 0, 480, 270);

  if (victory) {
    drawText(ctx, 'SUNRISE', 240, 44, C.gold, {
      scale: 4,
      align: 'center',
      shadow: '#3a1f2e',
    });
    drawText(ctx, 'A RESCUE PARTY FINDS THE CAMP ALIVE', 240, 84, C.cream2, {
      scale: 1,
      align: 'center',
      shadow: C.black,
    });
  } else {
    drawText(ctx, 'THE CAMP HAS FALLEN', 240, 44, C.eye, {
      scale: 3,
      align: 'center',
      shadow: C.black,
    });
    drawText(ctx, 'THE SPIDERS TOOK THE TENT AT NIGHTFALL', 240, 78, C.cream3, {
      scale: 1,
      align: 'center',
      shadow: C.black,
    });
  }

  panel(ctx, 130, 100, 220, 92, { fill: 'rgba(10,8,15,0.85)' });
  drawText(ctx, victory ? 'NIGHTS SURVIVED' : 'NIGHTS SURVIVED', 146, 112, C.cream3, { scale: 1 });
  drawText(ctx, String(victory ? 5 : Math.max(0, game.day - 1)), 334, 112, C.gold, {
    scale: 1,
    align: 'right',
  });
  drawText(ctx, 'SPIDERS SLAIN', 146, 128, C.cream3, { scale: 1 });
  drawText(ctx, String(game.stats.kills), 334, 128, C.cream, { scale: 1, align: 'right' });
  drawText(ctx, 'RESOURCES GATHERED', 146, 144, C.cream3, { scale: 1 });
  drawText(ctx, String(game.stats.gathered), 334, 144, C.cream, { scale: 1, align: 'right' });
  drawText(ctx, 'DEFENSES BUILT', 146, 160, C.cream3, { scale: 1 });
  drawText(ctx, String(game.stats.towersBuilt), 334, 160, C.cream, { scale: 1, align: 'right' });
  drawText(ctx, 'DARING DASHES', 146, 176, C.cream3, { scale: 1 });
  drawText(ctx, String(game.stats.dashes), 334, 176, C.cream, { scale: 1, align: 'right' });

  drawText(ctx, 'PRESS ENTER TO PLAY AGAIN', 240, 216, C.cream, {
    scale: 2,
    align: 'center',
    shadow: C.black,
  });
  drawText(ctx, 'OR CLICK ANYWHERE', 240, 236, C.cream3, {
    scale: 1,
    align: 'center',
    shadow: C.black,
  });
}

export function drawPause(ctx, game) {
  ctx.fillStyle = 'rgba(7,5,11,0.65)';
  ctx.fillRect(0, 0, 480, 270);
  panel(ctx, 160, 80, 160, 118, { fill: 'rgba(22,16,26,0.97)', border: C.gold3, strong: true });
  drawText(ctx, 'PAUSED', 240, 94, C.gold, { scale: 3, align: 'center', shadow: C.black });
  drawText(ctx, 'ESC RESUME', 240, 130, C.cream2, { scale: 1, align: 'center' });
  drawText(ctx, 'M MUTE SOUND', 240, 144, C.cream2, { scale: 1, align: 'center' });
  drawText(ctx, 'ENTER RESTART RUN', 240, 158, C.cream2, { scale: 1, align: 'center' });
  drawText(ctx, 'F FULLSCREEN', 240, 172, C.cream2, { scale: 1, align: 'center' });
  drawText(ctx, 'THE FOREST WAITS...', 240, 187, C.cream3, { scale: 1, align: 'center' });
}

export function drawCursor(ctx, game) {
  if (!game.input.mouse.inside) return;
  const { x, y } = game.input.mouse;
  const mx = Math.round(x);
  const my = Math.round(y);
  const color = game.menu ? C.gold : C.cream;
  // Pixel crosshair with dark outline.
  ctx.fillStyle = C.ink;
  ctx.fillRect(mx - 4, my, 3, 1);
  ctx.fillRect(mx + 2, my, 3, 1);
  ctx.fillRect(mx, my - 4, 1, 3);
  ctx.fillRect(mx, my + 2, 1, 3);
  ctx.fillStyle = color;
  ctx.fillRect(mx - 3, my, 3, 1);
  ctx.fillRect(mx + 1, my, 3, 1);
  ctx.fillRect(mx, my - 3, 1, 3);
  ctx.fillRect(mx, my + 1, 1, 3);
  ctx.fillRect(mx, my, 1, 1);
}

export function drawSleepOverlay(ctx, game) {
  // Darkens the scene slightly while the title is up; also used for dawn.
  ctx.fillStyle = 'rgba(12,10,24,0.25)';
  ctx.fillRect(0, 0, 480, 270);
}
