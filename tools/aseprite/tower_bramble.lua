-- Bramble tower, 128x128 (ground at 64,88). 3 levels x 3 mote frames.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local W, H, AX, AY = 128, 128, 64, 88
local C = L.palette {
  green0 = P.green0, green1 = P.green1, green2 = P.green2, green3 = P.green3,
  stone1 = P.stone1, stone2 = P.stone2, stone3 = P.stone3, cream3 = P.cream3,
  purple4 = P.purple4, purple5 = P.purple5, gold = P.gold, gold2 = P.gold2,
}
local SHADOW = Color(7, 6, 12, 77)
local FRAMES = 3

local function draw(img, level, frame)
  local sc = (1 + level * 0.08) * 2
  local rnd = L.rng(31)

  local function px(x, y, w, h, c) L.rect(img, AX + x * sc, AY + y * sc, w * sc, h * sc, c) end
  local function ln(x0, y0, x1, y1, c) L.line(img, AX + x0 * sc, AY + y0 * sc, AX + x1 * sc, AY + y1 * sc, c) end
  local function el(x, y, rx, ry, c) L.ellipse(img, AX + x * sc, AY + y * sc, rx * sc, ry * sc, c) end

  L.ellipse(img, AX, AY + 4, 22, 8, SHADOW)

  for i = 0, 8 do
    local a = (i / 9) * L.TAU
    local r = 6 + rnd() * 5
    ln(0, 0, math.cos(a) * r, math.sin(a) * r * 0.5 - 3, C.green1)
  end
  el(0, -1, 10, 5, C.green0)
  el(0, -2, 8, 4, C.green2)
  el(-2, -3, 5, 3, C.green3)

  -- Bramble crown behind the core, then the stone boulder on top.
  el(0, -5, 5, 2, C.green2)
  el(0, -2, 3.5, 2.5, C.stone1)
  el(-1, -2.5, 2.5, 1.5, C.stone2)
  px(-2, -3, 3, 1, C.cream3)
  px(2, -1, 1, 1, C.stone3)

  -- Bramble lobes closing over the core.
  el(-6, -2, 3, 2, C.green2)
  el(6, -2, 3, 2, C.green3)
  el(0, -4, 4, 1, C.green2)

  for _ = 1, 8 do
    local a = rnd() * L.TAU
    local r = 5 + rnd() * 5
    local tx = math.cos(a) * r
    local ty = math.sin(a) * r * 0.5 - 4
    ln(tx, ty, tx + math.cos(a) * 4, ty - 2 - rnd() * 2, C.stone3)
    px(tx + math.cos(a) * 4, ty - 2, 1, 1, C.cream3)
  end

  -- Leaf ring around the rim (fixed positions, ignoring the base rng).
  for i = 0, 11 do
    local a = (i / 12) * L.TAU
    px(math.cos(a) * 9, math.sin(a) * 3.5 - 4, 2, 1, (i % 2 == 0) and C.green3 or C.green1)
  end
  ln(-5, -4, -3, -5, C.stone1)
  ln(3, -3, 5, -4, C.stone1)

  local phase = (frame - 1) / FRAMES * L.TAU / 3
  for i = 0, 2 do
    local a = phase + (i / 3) * L.TAU
    px(math.cos(a) * 9, math.sin(a) * 4 - 4, 2, 2, C.purple4)
    px(math.cos(a) * 9, math.sin(a) * 4 - 4, 1, 1, C.purple5)
  end
  for i = 0, 1 do
    local a = -phase + (i / 2) * L.TAU + 1.0
    px(math.cos(a) * 11, math.sin(a) * 5 - 5, 1, 1, C.purple4)
  end

  -- Thickened growth: a second, tighter ring of leaves and upright thorns.
  if level >= 2 then
    for i = 0, 11 do
      local a = (i / 12) * L.TAU
      px(math.cos(a) * 13, math.sin(a) * 4.5 - 5, 1, 1, C.green2)
    end
    for i = -2, 2 do
      if i ~= 0 then
        ln(i * 5, -6, i * 7, -12, C.stone3)
        px(i * 7, -12, 1, 1, C.cream3)
      end
    end
  end

  -- Blooming bramble: a purple flower above the stone core.
  if level >= 3 then
    el(0, -13, 3, 2, C.purple4)
    px(-3, -16, 2, 3, C.purple5)
    px(1, -16, 2, 3, C.purple5)
    px(-1, -19, 2, 3, C.purple4)
    px(0, -20, 1, 1, C.cream3)
    px(-5, -14, 2, 2, C.green3)
    px(4, -14, 2, 2, C.green2)
  end

  for i = 0, level - 1 do
    px(-4 + i * 4, 0, 2, 1, C.gold)
    px(-4 + i * 4, 1, 2, 1, C.gold2)
  end
end

local spr = L.sprite(W, H, out, "tower_bramble")
L.frames(spr, 3 * FRAMES, function(img, f)
  draw(img, math.floor((f - 1) / FRAMES) + 1, ((f - 1) % FRAMES) + 1)
end)
for i = 1, 3 do L.tag(spr, i, "lv" .. i, (i - 1) * FRAMES + 1, i * FRAMES) end
L.save(spr)
