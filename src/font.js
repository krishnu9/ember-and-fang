// A tiny 5x7 bitmap font, drawn on the pixel grid so every screen stays crisp.
const RAW = {
  A: '.###./#...#/#...#/#####/#...#/#...#/#...#',
  B: '####./#...#/#...#/####./#...#/#...#/####.',
  C: '.###./#...#/#..../#..../#..../#...#/.###.',
  D: '####./#...#/#...#/#...#/#...#/#...#/####.',
  E: '#####/#..../#..../####./#..../#..../#####',
  F: '#####/#..../#..../####./#..../#..../#....',
  G: '.###./#...#/#..../#.###/#...#/#...#/.###.',
  H: '#...#/#...#/#...#/#####/#...#/#...#/#...#',
  I: '#####/..#../..#../..#../..#../..#../#####',
  J: '..###/...#./...#./...#./...#./#..#./.##..',
  K: '#...#/#..#./#.#../##.../#.#../#..#./#...#',
  L: '#..../#..../#..../#..../#..../#..../#####',
  M: '#...#/##.##/#.#.#/#...#/#...#/#...#/#...#',
  N: '#...#/##..#/#.#.#/#..##/#...#/#...#/#...#',
  O: '.###./#...#/#...#/#...#/#...#/#...#/.###.',
  P: '####./#...#/#...#/####./#..../#..../#....',
  Q: '.###./#...#/#...#/#...#/#.#.#/#..#./.##.#',
  R: '####./#...#/#...#/####./#.#../#..#./#...#',
  S: '.####/#..../#..../.###./....#/....#/####.',
  T: '#####/..#../..#../..#../..#../..#../..#..',
  U: '#...#/#...#/#...#/#...#/#...#/#...#/.###.',
  V: '#...#/#...#/#...#/#...#/#...#/.#.#./..#..',
  W: '#...#/#...#/#...#/#...#/#.#.#/##.##/#...#',
  X: '#...#/#...#/.#.#./..#../.#.#./#...#/#...#',
  Y: '#...#/#...#/.#.#./..#../..#../..#../..#..',
  Z: '#####/....#/...#./..#../.#.../#..../#####',
  0: '.###./#...#/#..##/#.#.#/##..#/#...#/.###.',
  1: '..#../.##../..#../..#../..#../..#../.###.',
  2: '.###./#...#/....#/...#./..#../.#.../#####',
  3: '####./....#/....#/.###./....#/....#/####.',
  4: '...#./..##./.#.#./#..#./#####/...#./...#.',
  5: '#####/#..../####./....#/....#/#...#/.###.',
  6: '.###./#..../#..../####./#...#/#...#/.###.',
  7: '#####/....#/...#./..#../.#.../.#.../.#...',
  8: '.###./#...#/#...#/.###./#...#/#...#/.###.',
  9: '.###./#...#/#...#/.####/....#/....#/.###.',
  ' ': '...../...../...../...../...../...../.....',
  '.': '...../...../...../...../...../.##../.##..',
  ',': '...../...../...../...../.##../..#../.#...',
  '!': '..#../..#../..#../..#../..#../...../..#..',
  '?': '.###./#...#/....#/...#./..#../...../..#..',
  ':': '...../.##../.##../...../.##../.##../.....',
  ';': '...../.##../.##../...../.##../..#../.#...',
  '-': '...../...../...../#####/...../...../.....',
  '+': '...../..#../..#../#####/..#../..#../.....',
  '=': '...../...../#####/...../#####/...../.....',
  '/': '....#/....#/...#./..#../.#.../#..../#....',
  "'": '..#../..#../...../...../...../...../.....',
  '"': '.#.#./.#.#./...../...../...../...../.....',
  '%': '##..#/##.#./...#./..#../.#.../#.##./#..##',
  '(': '...#./..#../.#.../.#.../.#.../..#../...#.',
  ')': '.#.../..#../...#./...#./...#./..#../.#...',
  '[': '.###./.#.../.#.../.#.../.#.../.#.../.###.',
  ']': '.###./...#./...#./...#./...#./...#./.###.',
  '<': '...#./..#../.#.../#..../.#.../..#../...#.',
  '>': '.#.../..#../...#./....#/...#./..#../.#...',
  '#': '.#.#./#####/.#.#./.#.#./#####/.#.#./.....',
  '*': '...../#.#.#/.###./#####/.###./#.#.#/.....',
  '&': '.##../#..#./#..#./.##../#.#.#/#..##/.##.#',
  '^': '..#../.#.#./#...#/...../...../...../.....',
  '_': '...../...../...../...../...../...../#####',
  '~': '...../...../.##.#/#..#./...../...../.....',
};

const GLYPHS = {};
for (const [ch, raw] of Object.entries(RAW)) {
  GLYPHS[ch] = raw.split('/');
}

const CHAR_W = 5;
const CHAR_H = 7;
const ADVANCE = 6;

const CHAR_MAP = {
  '—': '-',
  '–': '-',
  '·': '-',
  '•': '-',
  '×': 'X',
  '’': "'",
  '‘': "'",
  '“': '"',
  '”': '"',
  '…': '.',
  '→': '>',
  '←': '<',
  '\t': ' ',
};

function normalize(text) {
  const upper = String(text).toUpperCase();
  let out = '';
  for (let i = 0; i < upper.length; i++) {
    const ch = upper[i];
    if (ch === '\n') out += ch;
    else if (GLYPHS[ch]) out += ch;
    else if (CHAR_MAP[ch]) out += CHAR_MAP[ch];
    else out += '?';
  }
  return out;
}

export function textWidth(text, scale = 1, spacing = 1) {
  const str = normalize(text);
  let max = 0;
  for (const line of str.split('\n')) {
    max = Math.max(max, line.length * (CHAR_W + spacing) - spacing);
  }
  return max * scale;
}

export function textHeight(text, scale = 1, lineGap = 2) {
  const lines = normalize(text).split('\n').length;
  return (lines * CHAR_H + (lines - 1) * lineGap) * scale;
}

/**
 * Draw pixel text.
 * opts: scale, align ('left'|'center'|'right'), shadow (color), spacing
 */
export function drawText(ctx, text, x, y, color, opts = {}) {
  const scale = opts.scale || 1;
  const spacing = opts.spacing ?? 1;
  const align = opts.align || 'left';
  const shadow = opts.shadow || null;
  const lines = normalize(text).split('\n');
  const lineH = (CHAR_H + 2) * scale;
  const advance = (CHAR_W + spacing) * scale;

  if (shadow) {
    drawText(ctx, text, x + scale, y + scale, shadow, { ...opts, shadow: null });
  }

  ctx.fillStyle = color;
  let cy = y;
  for (const line of lines) {
    const width = line.length * advance - spacing * scale;
    let cx = x;
    if (align === 'center') cx = x - width / 2;
    else if (align === 'right') cx = x - width;
    cx = Math.round(cx);

    for (let i = 0; i < line.length; i++) {
      const glyph = GLYPHS[line[i]] || GLYPHS['?'];
      const gx = cx + i * advance;
      for (let row = 0; row < CHAR_H; row++) {
        const bits = glyph[row];
        for (let col = 0; col < CHAR_W; col++) {
          if (bits[col] === '#') {
            ctx.fillRect(gx + col * scale, cy + row * scale, scale, scale);
          }
        }
      }
    }
    cy += lineH;
  }
}

export function drawTextShadow(ctx, text, x, y, color, opts = {}) {
  return drawText(ctx, text, x, y, color, { shadow: '#171221', ...opts });
}

// A chunky drop-shadowed title variant used on menus.
export function drawTitle(ctx, text, x, y, color, scale = 3) {
  drawText(ctx, text, x + scale, y + scale, '#3a1f2e', { scale, align: 'center' });
  drawText(ctx, text, x, y, '#0d0a12', { scale, align: 'center' });
  drawText(ctx, text, x - scale, y - scale, color, { scale, align: 'center' });
  drawText(ctx, text, x - scale + 1, y - scale + 1, color, { scale, align: 'center' });
}

export function validateFont() {
  for (const [ch, rows] of Object.entries(GLYPHS)) {
    if (rows.length !== 7) console.warn(`font glyph ${ch} has ${rows.length} rows`);
    for (const row of rows) {
      if (row.length !== 5) console.warn(`font glyph ${ch} row "${row}" is ${row.length}`);
    }
  }
}
