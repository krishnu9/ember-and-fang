-- Shared helpers for the sprite generators.
-- Mirrors CanvasPainter's drawing semantics (same rounding, same scanlines)
-- so the generated sprites match the procedural art they replace.
local M = {}

M.TAU = math.pi * 2

function M.rnd(v)
  if v >= 0 then return math.floor(v + 0.5) end
  return math.ceil(v - 0.5)
end

function M.col(hex)
  return Color(
    tonumber(hex:sub(1, 2), 16),
    tonumber(hex:sub(3, 4), 16),
    tonumber(hex:sub(5, 6), 16),
    255)
end

function M.palette(hexes)
  local out = {}
  for k, v in pairs(hexes) do out[k] = M.col(v) end
  return out
end

function M.rect(img, x, y, w, h, c)
  x, y, w, h = M.rnd(x), M.rnd(y), M.rnd(w), M.rnd(h)
  for j = 0, h - 1 do
    for i = 0, w - 1 do img:drawPixel(x + i, y + j, c) end
  end
end

function M.line(img, x0, y0, x1, y1, c, thick)
  thick = thick or 1
  x0, y0, x1, y1 = M.rnd(x0), M.rnd(y0), M.rnd(x1), M.rnd(y1)
  local dx = math.abs(x1 - x0)
  local dy = -math.abs(y1 - y0)
  local sx = x0 < x1 and 1 or -1
  local sy = y0 < y1 and 1 or -1
  local err = dx + dy
  local ix, iy = x0, y0
  for _ = 1, 500 do
    M.rect(img, ix, iy, thick, thick, c)
    if ix == x1 and iy == y1 then break end
    local e2 = 2 * err
    if e2 >= dy then err = err + dy; ix = ix + sx end
    if e2 <= dx then err = err + dx; iy = iy + sy end
  end
end

function M.ellipse(img, cx, cy, rx, ry, c)
  cx, cy = M.rnd(cx), M.rnd(cy)
  local iy = M.rnd(ry)
  for y = -iy, iy do
    local w = math.floor(rx * math.sqrt(math.max(0.0, 1.0 - (y * y) / math.max(1.0, ry * ry))))
    M.rect(img, cx - w, cy + y, w * 2 + 1, 1, c)
  end
end

-- ASCII rows: '.' (or any char missing from the legend) stays transparent.
function M.rows(img, rows, legend, ox, oy)
  ox, oy = ox or 0, oy or 0
  for y, row in ipairs(rows) do
    for x = 1, #row do
      local c = legend[row:sub(x, x)]
      if c then img:drawPixel(x - 1 + ox, y - 1 + oy, c) end
    end
  end
end

function M.sprite(w, h, out, name)
  local spr = Sprite(w, h, ColorMode.RGB)
  spr.filename = out .. "/" .. name .. ".aseprite"
  spr.layers[1].name = "art"
  return spr
end

-- draw(img, frame_index_1_based)
function M.frames(spr, n, draw)
  local layer = spr.layers[1]
  for f = 1, n do
    if f > 1 then spr:newEmptyFrame(f) end
    local img = Image(spr.spec.width, spr.spec.height)
    img:clear(Color(0, 0, 0, 0))
    draw(img, f)
    spr:newCel(layer, f, img, Point(0, 0))
  end
end

function M.tag(spr, index, name, from, to)
  local t = spr:newTag(index)
  t.name = name
  t.fromFrame = from
  t.toFrame = to
end

function M.save(spr)
  spr:saveAs(spr.filename)
  print("built " .. spr.filename .. " frames=" .. #spr.frames .. " tags=" .. #spr.tags)
end

-- Exact mulberry32, matching scripts/autoload/rng.gd.
local function imul(a, b)
  local lo = (a & 0xFFFF) * b
  local hi = ((a >> 16) * b & 0xFFFF) << 16
  return (lo + hi) & 0xFFFFFFFF
end

function M.rng(seed)
  local state = seed & 0xFFFFFFFF
  return function()
    state = (state + 0x6D2B79F5) & 0xFFFFFFFF
    local t = state
    t = imul(t ~ (t >> 15), t | 1) & 0xFFFFFFFF
    t = (t ~ ((t + imul(t ~ (t >> 7), t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF
    return ((t ~ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0
  end
end

return M
