-- Ember brazier, 128x176 (ground at 64,136). 3 levels x 6 flame frames.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local W, H, AX, AY = 128, 176, 64, 136
local C = L.palette {
  stone0 = P.stone0, stone1 = P.stone1, stone2 = P.stone2, stone3 = P.stone3,
  stone4 = P.stone4, ink = P.ink, orange = P.orange, orange2 = P.orange2,
  gold = P.gold, gold2 = P.gold2, ember = P.ember,
}
local SHADOW = Color(7, 6, 12, 77)
local FRAMES = 6
local S = 2

local function px(img, x, y, w, h, c) L.rect(img, AX + x, AY + y, w, h, c) end
local function ln(img, x0, y0, x1, y1, c, thick)
  L.line(img, AX + x0, AY + y0, AX + x1, AY + y1, c, thick)
end

local function flame(img, x, y, t, level)
  local rows = 10 + level * 2
  local h = rows * S
  local flick = (math.sin(t * 13) * 1.5 + math.sin(t * 21.7) * 0.8) * S

  for i = 0, rows - 1 do
    local prog = i / rows
    local w = math.max(0, L.rnd((1 - prog) * (5 + level) + math.sin(t * 9 + i) * 0.8))
    if w > 0 then
      px(img, x + (-w * S + flick * 0.4), y - i * S - 4, w * 2 * S, S,
        i * S > h * 0.55 and C.orange or C.orange2)
    end
  end
  for i = 0, rows - 4 do
    local prog = i / (rows - 3)
    local w = math.max(0, L.rnd((1 - prog) * 3.2))
    if w > 0 then px(img, x - w * S, y - i * S - 6, w * 2 * S, S, C.gold) end
  end

  px(img, x - 2, y - 8, 4, 6, C.ember)

  local spark = math.fmod(t * 0.8, 1.0)
  px(img, x + 4, y - (L.rnd(rows * 0.5) + spark * 10) * S, 2, 2, C.ember)
  px(img, x - 4, y - (L.rnd(rows * 0.7) + math.fmod(spark + 0.5, 1.0) * 8) * S, 2, 2, C.gold)
end

local function draw(img, level, frame)
  local h = (13 + level * 2) * S
  local t = (frame - 1) / FRAMES

  L.ellipse(img, AX, AY + 4, 22, 8, SHADOW)

  -- Tripod with a low brace and stone feet.
  ln(img, -10, 0, -4, -h + 4, C.stone1, 4)
  ln(img, 10, 0, 4, -h + 4, C.stone1, 4)
  ln(img, 0, 2, 0, -h + 4, C.stone1, 2)
  px(img, -13, -3, 7, 3, C.stone0)
  px(img, 6, -3, 7, 3, C.stone0)
  ln(img, -9, -h * 0.5, 9, -h * 0.5, C.stone1, 2)
  px(img, -9, -h * 0.5 - 1, 2, 4, C.stone3)
  px(img, 7, -h * 0.5 - 1, 2, 4, C.stone3)

  -- Bowl.
  px(img, -14, -h, 28, 8, C.stone0)
  px(img, -12, -h - 4, 24, 8, C.stone2)
  px(img, -12, -h - 4, 24, 2, C.stone3)
  px(img, -8, -h - 6, 16, 2, C.ink)
  px(img, -8, -h - 4, 16, 2, C.orange2)
  px(img, -4, -h - 4, 8, 2, C.gold)

  -- Rivets and hairline cracks on the bowl face.
  px(img, -10, -h + 2, 3, 3, C.stone3)
  px(img, 7, -h + 2, 3, 3, C.stone3)
  px(img, -10, -h + 2, 2, 1, C.stone4)
  px(img, 7, -h + 2, 2, 1, C.stone4)
  ln(img, -7, -h + 4, -3, -h + 6, C.stone0)
  ln(img, 4, -h + 5, 9, -h + 2, C.stone0)

  -- Hanging side cups, so a braced brazier reads wider than the plain tripod.
  if level >= 2 then
    for _, s in ipairs({ -1, 1 }) do
      ln(img, s * 12, -h * 0.5, s * 18, -h * 0.62, C.stone1, 2)
      px(img, s * 18 - 4, -h * 0.62 - 3, 8, 3, C.stone0)
      px(img, s * 18 - 3, -h * 0.62 - 5, 6, 3, C.stone2)
      px(img, s * 18 - 2, -h * 0.62 - 4, 2, 1, C.orange2)
      px(img, s * 18 - 1, -h * 0.62 - 6, 1, 1, C.gold)
    end
  end

  flame(img, 0, -h - 2, t, level + 1)

  -- Gold fire-cage: two uprights and an arch clear of the flame tips.
  if level >= 3 then
    px(img, -17, -h - 22, 2, 20, C.gold2)
    px(img, -17, -h - 22, 1, 20, C.gold)
    px(img, 15, -h - 22, 2, 20, C.gold2)
    px(img, 16, -h - 22, 1, 20, C.gold)
    px(img, -18, -h - 24, 36, 2, C.gold2)
    px(img, -18, -h - 24, 36, 1, C.gold)
    px(img, -18, -h - 26, 2, 3, C.gold)
    px(img, 16, -h - 26, 2, 3, C.gold)
    px(img, -1, -h - 27, 2, 2, C.ember)
  end

  for i = 0, level - 1 do
    px(img, -8 + i * 8, 10, 4, 4, C.gold)
    px(img, -8 + i * 8, 12, 4, 2, C.gold2)
  end
end

local spr = L.sprite(W, H, out, "tower_brazier")
L.frames(spr, 3 * FRAMES, function(img, f)
  draw(img, math.floor((f - 1) / FRAMES) + 1, ((f - 1) % FRAMES) + 1)
end)
for i = 1, 3 do L.tag(spr, i, "lv" .. i, (i - 1) * FRAMES + 1, i * FRAMES) end
L.save(spr)
