-- Ember brazier, 64x88 (ground at 32,68). 3 levels x 6 flame frames.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local W, H, AX, AY = 64, 88, 32, 68
local C = L.palette {
  stone0 = P.stone0, stone1 = P.stone1, stone2 = P.stone2, stone3 = P.stone3,
  ink = P.ink, orange = P.orange, orange2 = P.orange2, gold = P.gold,
  ember = P.ember,
}
local SHADOW = Color(7, 6, 12, 77)
local FRAMES = 6

local function px(img, x, y, w, h, c) L.rect(img, AX + x, AY + y, w, h, c) end
local function ln(img, x0, y0, x1, y1, c, thick)
  L.line(img, AX + x0, AY + y0, AX + x1, AY + y1, c, thick)
end

local function flame(img, x, y, t, level)
  local h = 10 + level * 2
  local flick = math.sin(t * 13) * 1.5 + math.sin(t * 21.7) * 0.8

  for i = 0, h - 1 do
    local prog = i / h
    local w = math.max(0, L.rnd((1 - prog) * (5 + level) + math.sin(t * 9 + i) * 0.8))
    if w > 0 then
      px(img, x + (-w + flick * 0.4), y + (-i - 2), w * 2, 1,
        i > h * 0.55 and C.orange or C.orange2)
    end
  end
  for i = 0, h - 4 do
    local prog = i / (h - 3)
    local w = math.max(0, L.rnd((1 - prog) * 3.2))
    if w > 0 then px(img, x - w, y + (-i - 3), w * 2, 1, C.gold) end
  end

  px(img, x - 1, y - 4, 2, 3, C.ember)

  local spark = math.fmod(t * 0.8, 1.0)
  px(img, x + 2, y + (-L.rnd(h * 0.5) - spark * 10), 1, 1, C.ember)
  px(img, x - 2, y + (-L.rnd(h * 0.7) - math.fmod(spark + 0.5, 1.0) * 8), 1, 1, C.gold)
end

local function draw(img, level, frame)
  local h = 13 + level * 2
  local t = (frame - 1) / FRAMES

  L.ellipse(img, AX, AY + 2, 11, 4, SHADOW)

  ln(img, -5, 0, -2, -h + 2, C.stone1, 2)
  ln(img, 5, 0, 2, -h + 2, C.stone1, 2)
  ln(img, 0, 1, 0, -h + 2, C.stone1)

  px(img, -7, -h, 14, 4, C.stone0)
  px(img, -6, -h - 1, 12, 4, C.stone2)
  px(img, -6, -h - 1, 12, 1, C.stone3)
  px(img, -4, -h - 2, 8, 1, C.ink)
  px(img, -4, -h - 1, 8, 1, C.orange2)
  px(img, -2, -h - 1, 4, 1, C.gold)

  flame(img, 0, -h - 1, t, level + 1)

  for i = 0, level - 1 do px(img, -4 + i * 4, 5, 2, 2, C.gold) end
end

local spr = L.sprite(W, H, out, "tower_brazier")
L.frames(spr, 3 * FRAMES, function(img, f)
  draw(img, math.floor((f - 1) / FRAMES) + 1, ((f - 1) % FRAMES) + 1)
end)
for i = 1, 3 do L.tag(spr, i, "lv" .. i, (i - 1) * FRAMES + 1, i * FRAMES) end
L.save(spr)
