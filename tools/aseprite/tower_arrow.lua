-- Arrow tower, 128x192 (ground at 64,156). 3 levels x 2 flag frames.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local W, H, AX, AY = 128, 192, 64, 156
local C = L.palette {
  brown0 = P.brown0, brown1 = P.brown1, brown2 = P.brown2, brown3 = P.brown3,
  stone1 = P.stone1, stone3 = P.stone3, cream2 = P.cream2, gold = P.gold,
  gold2 = P.gold2, ember = P.ember,
  red = P.red, red2 = P.red2, red3 = P.red3,
}
local SHADOW = Color(7, 6, 12, 77)

local function px(img, x, y, w, h, c) L.rect(img, AX + x, AY + y, w, h, c) end
local function ln(img, x0, y0, x1, y1, c, t) L.line(img, AX + x0, AY + y0, AX + x1, AY + y1, c, t) end
local function el(img, x, y, rx, ry, c) L.ellipse(img, AX + x, AY + y, rx, ry, c) end

local function draw(img, level, frame)
  local h = (22 + level * 3) * 2
  local flap = (frame == 2) and 2 or 0

  el(img, 0, 4, 22, 8, SHADOW)

  -- Splayed foot.
  px(img, -7, -6, 14, 6, C.brown0)
  px(img, -6, -7, 12, 5, C.brown2)
  px(img, -6, -7, 12, 1, C.brown3)

  -- Post, with two plank seams and one grain streak.
  px(img, -4, -h, 8, h, C.brown0)
  px(img, -2, -h + 2, 4, h - 2, C.brown2)
  px(img, -2, -h + 2, 1, h - 2, C.brown3)
  px(img, 3, -h + 2, 1, h - 2, C.brown1)
  ln(img, -3, -h + 12, 3, -h + 4, C.brown1)
  for i = 1, 2 do
    local y = -math.floor(h * (i * 0.33))
    px(img, -4, y, 8, 1, C.brown0)
    px(img, -4, y + 1, 8, 1, C.brown1)
  end

  -- Crossbar: dark rail behind, lighter beam in front. Each upgrade widens the
  -- beam by 8px, which reads as a longer reach at a glance.
  local bw = 16 + (level - 1) * 4
  px(img, -bw, -h - 6, bw * 2, 6, C.brown0)
  px(img, -bw + 2, -h - 8, bw * 2 - 4, 6, C.brown2)
  px(img, -bw + 2, -h - 8, bw * 2 - 4, 1, C.brown3)
  px(img, -bw + 2, -h - 3, bw * 2 - 4, 1, C.brown0)
  for i = 0, 2 do
    px(img, -bw, -h - 8 + i * 4, 2, 2, C.brown1)
    px(img, bw - 2, -h - 8 + i * 4, 2, 2, C.brown1)
  end
  px(img, -bw + 4, -h - 5, 2, 2, C.stone3)
  px(img, bw - 6, -h - 5, 2, 2, C.stone3)

  -- Housing and cap.
  px(img, -10, -h - 16, 20, 10, C.brown0)
  px(img, -8, -h - 16, 16, 8, C.brown2)
  px(img, -8, -h - 16, 16, 1, C.brown3)
  px(img, -4, -h - 18, 8, 4, C.brown3)
  px(img, -12, -h - 12, 24, 2, C.brown1)
  px(img, 0, -h - 18, 2, 12, C.stone3)
  px(img, -4, -h - 14, 18, 2, C.cream2)
  px(img, 12, -h - 16, 4, 6, C.stone3)
  px(img, 13, -h - 15, 2, 2, C.cream2)
  px(img, -10, -h - 8, 2, 2, C.stone1)
  px(img, 8, -h - 8, 2, 2, C.stone1)

  -- Reinforced frame: short diagonal braces under the crossbar and a second
  -- lower rail. L1 is the bare post, L2 reads as a braced frame.
  if level >= 2 then
    ln(img, -bw + 3, -h - 4, -4, -h + 8, C.brown1)
    ln(img, bw - 3, -h - 4, 4, -h + 8, C.brown1)
    px(img, -12, -h + 6, 24, 2, C.brown0)
    px(img, -12, -h + 6, 24, 1, C.brown2)
    px(img, -12, -h + 5, 2, 4, C.brown1)
    px(img, 10, -h + 5, 2, 4, C.brown1)
  end

  -- Crown finial: a gold band and three tall points, with an ember-lit gem.
  if level >= 3 then
    px(img, -10, -h - 22, 20, 3, C.gold2)
    px(img, -10, -h - 22, 20, 1, C.gold)
    px(img, -9, -h - 28, 3, 6, C.gold)
    px(img, -1, -h - 30, 3, 8, C.gold)
    px(img, 7, -h - 28, 3, 6, C.gold)
    px(img, -8, -h - 27, 1, 5, C.gold2)
    px(img, 0, -h - 29, 1, 7, C.gold2)
    px(img, 8, -h - 27, 1, 5, C.gold2)
    px(img, -1, -h - 23, 3, 2, C.ember)
    px(img, -10, -h - 19, 20, 1, C.gold)
  end

  -- Gold level pips under the beam.
  for i = 0, level - 1 do px(img, -8 + i * 8, -h - 2, 4, 4, C.gold) end

  -- Pennant on a short staff, mounted at the beam tip.
  local sx = bw - 6
  px(img, sx, -h - 26, 2, 12, C.brown0)
  px(img, sx - 6, -h - 18, 6, 2, C.brown1)
  px(img, sx + 2, -h - 26 + flap, 10, 4, C.red2)
  px(img, sx + 2, -h - 26 + flap, 6, 2, C.red)
  px(img, sx + 2, -h - 24 + flap, 10, 1, C.red3)
end

local spr = L.sprite(W, H, out, "tower_arrow")
L.frames(spr, 3 * 2, function(img, f)
  draw(img, math.floor((f - 1) / 2) + 1, ((f - 1) % 2) + 1)
end)
for i = 1, 3 do L.tag(spr, i, "lv" .. i, (i - 1) * 2 + 1, i * 2) end
L.save(spr)
