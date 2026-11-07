-- Arrow tower, 64x96 (ground at 32,78). 3 levels x 2 flag frames.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local W, H, AX, AY = 64, 96, 32, 78
local C = L.palette {
  brown0 = P.brown0, brown1 = P.brown1, brown2 = P.brown2, brown3 = P.brown3,
  stone3 = P.stone3, cream2 = P.cream2, gold = P.gold,
  red = P.red, red2 = P.red2,
}
local SHADOW = Color(7, 6, 12, 77)

local function px(img, x, y, w, h, c) L.rect(img, AX + x, AY + y, w, h, c) end
local function ln(img, x0, y0, x1, y1, c) L.line(img, AX + x0, AY + y0, AX + x1, AY + y1, c) end
local function el(img, x, y, rx, ry, c) L.ellipse(img, AX + x, AY + y, rx, ry, c) end

local function draw(img, level, frame)
  local h = 22 + level * 3
  local flap = (frame == 2) and 1 or 0

  el(img, 0, 2, 11, 4, SHADOW)

  px(img, -2, -h, 4, h, C.brown0)
  px(img, -1, -h + 1, 2, h - 1, C.brown2)
  px(img, -1, -h + 1, 1, h - 1, C.brown3)
  ln(img, -2, -h + 6, 2, -h + 2, C.brown1)

  px(img, -8, -h - 3, 16, 3, C.brown0)
  px(img, -7, -h - 4, 14, 3, C.brown2)
  px(img, -7, -h - 4, 14, 1, C.brown3)
  for i = 0, 2 do px(img, -8, -h - 4 + i * 2, 1, 2, C.brown1) end

  px(img, -5, -h - 8, 10, 5, C.brown0)
  px(img, -4, -h - 8, 8, 4, C.brown2)
  px(img, -2, -h - 9, 4, 2, C.brown3)
  px(img, -6, -h - 6, 12, 1, C.brown1)
  px(img, 0, -h - 9, 1, 6, C.stone3)
  px(img, -2, -h - 7, 9, 1, C.cream2)
  px(img, 6, -h - 8, 2, 3, C.stone3)

  for i = 0, level - 1 do px(img, -4 + i * 4, -h - 1, 2, 2, C.gold) end

  px(img, 5, -h - 13, 1, 6, C.brown0)
  px(img, 6, -h - 13 + flap, 5, 2, C.red2)
  px(img, 6, -h - 13 + flap, 3, 1, C.red)
end

local spr = L.sprite(W, H, out, "tower_arrow")
L.frames(spr, 3 * 2, function(img, f)
  draw(img, math.floor((f - 1) / 2) + 1, ((f - 1) % 2) + 1)
end)
for i = 1, 3 do L.tag(spr, i, "lv" .. i, (i - 1) * 2 + 1, i * 2) end
L.save(spr)
