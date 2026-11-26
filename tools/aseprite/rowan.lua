-- Sir Rowan, 48x56 (ground at 24,52). A human foreman in a blue cloak and
-- cream tunic, with a satchel for gathering orders.
-- Tags: idle 1-2, walk 3-6, work 7-8, asleep 9, carry 10-11, stirring 12-13.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local W, H, OX, OY = 48, 56, 24, 52
local C = L.palette {
  o = P.ink, u = P.blue2, U = P.blue1, v = P.blue3,
  f = P.cream, F = P.cream2, c = P.cream3,
  b = P.brown1, B = P.brown2, d = P.brown0, D = P.brown3,
  g = P.gold, G = P.gold2, w = P.white,
  s = P.stone3, S = P.stone4,
}

local function px(img, x, y, w, h, c) L.rect(img, OX + x, OY + y, w, h, c) end
local function el(img, x, y, rx, ry, c) L.ellipse(img, OX + x, OY + y, rx, ry, c) end
local function ln(img, x0, y0, x1, y1, c, t)
  L.line(img, OX + x0, OY + y0, OX + x1, OY + y1, c, t)
end

local function legs(img, lift_l, lift_r)
  for _, leg in ipairs({ { -8, lift_l }, { 3, lift_r } }) do
    local x, lift = leg[1], leg[2]
    px(img, x, -10 + lift, 5, 10, C.b)
    px(img, x, -4 + lift, 5, 4, C.d)
    px(img, x, -2 + lift, 6, 2, C.d)
    px(img, x + 1, -9 + lift, 1, 6, C.B)
    px(img, x, -1 + lift, 6, 1, C.o)
  end
end

local function body(img, bob)
  local top = -32 + bob
  local bottom = -10
  for y = bottom, top, -1 do
    local t = (bottom - y) / (bottom - top)
    -- The cloak flares at the hem, as it does in the seated stirring frames.
    local hw = 8 + math.floor(t * 3)
    if y >= bottom - 1 then hw = hw + 1 end
    -- Round the shoulders, as the seated frames do.
    if y <= top + 1 then hw = hw - 1 end
    px(img, -hw, y, hw * 2, 1, C.u)
    px(img, -hw, y, 2, 1, C.v)
    px(img, hw - 2, y, 2, 1, C.U)
    local fw = 3 + math.floor((1 - t) * 2)
    px(img, -fw, y, fw * 2, 1, C.F)
    px(img, -fw, y, 1, 1, C.f)
  end
  -- Belt and buckle.
  px(img, -10, -19, 20, 2, C.d)
  px(img, -2, -19, 4, 3, C.g)
  px(img, -1, -18, 2, 1, C.G)
  -- Collar scarf.
  px(img, -7, top + 1, 14, 2, C.c)
  px(img, -5, top + 2, 10, 1, C.f)
end

local function arm(img, x, swing)
  ln(img, x, -30, x + swing, -21, C.u, 2)
  px(img, x + swing - 1, -22, 3, 3, C.F)
  px(img, x + swing - 1, -22, 3, 1, C.f)
end

local function head(img, bob)
  local hy = -41 + bob
  px(img, -2, -35 + bob, 5, 3, C.F)
  el(img, 0, hy, 6, 6, C.F)
  el(img, 0, hy + 1, 5, 4, C.f)
  el(img, 0, hy - 3, 6, 4, C.B)
  px(img, -6, hy - 4, 12, 3, C.B)
  px(img, -5, hy - 5, 10, 2, C.d)
  px(img, -6, hy - 2, 2, 5, C.B)
  px(img, 4, hy - 2, 2, 5, C.B)
  px(img, -3, hy, 2, 2, C.o)
  px(img, 2, hy, 2, 2, C.o)
  px(img, -3, hy, 1, 1, C.w)
  px(img, 2, hy, 1, 1, C.w)
  px(img, 0, hy + 2, 1, 2, C.F)
  px(img, -1, hy + 4, 3, 1, C.c)
end

local function pick(img, lift)
  ln(img, 9, -22 - lift, -9, -32 - lift, C.D, 2)
  ln(img, 9, -22 - lift, -9, -32 - lift, C.b, 1)
  px(img, -12, -35 - lift, 5, 3, C.s)
  px(img, -12, -35 - lift, 5, 1, C.S)
  px(img, -10, -33 - lift, 3, 2, C.b)
end

local function sack(img)
  el(img, -13, -27, 5, 5, C.c)
  el(img, -13, -27, 4, 4, C.F)
  px(img, -17, -29, 9, 1, C.b)
  px(img, -15, -32, 5, 2, C.b)
  ln(img, -9, -27, 5, -24, C.b, 1)
end

local function asleep(img)
  el(img, 0, -5, 11, 4, C.U)
  el(img, 0, -7, 9, 4, C.u)
  el(img, -2, -9, 6, 3, C.u)
  px(img, -10, -6, 20, 2, C.U)
  el(img, -6, -11, 4, 3, C.F)
  px(img, -9, -13, 7, 2, C.B)
  px(img, -3, -8, 1, 3, C.v)
end

-- Sir Rowan sits up when the tent takes damage. Frame 1 rests one hand on the
-- ground; frame 2 lifts the torso by one pixel and raises the other hand.
local function stirring(img, f)
  local bob = (f == 2) and -1 or 0
  -- Contact shadow: two short patches, never one long bar.
  px(img, -15, 0, 9, 1, C.o)
  px(img, 6, 0, 9, 1, C.o)
  -- The cloak spreads into a mound under him.
  el(img, 0, -5, 14, 5, C.U)
  el(img, 0, -7, 11, 4, C.u)
  px(img, -9, -9, 18, 1, C.v)
  -- Folded legs, knees forward.
  el(img, -6, -8 + bob, 7, 4, C.b)
  el(img, 4, -9 + bob, 6, 4, C.B)
  px(img, -12, -4 + bob, 5, 2, C.d)
  px(img, 8, -4 + bob, 5, 2, C.d)
  -- Upright torso under the cloak.
  local top = -30 + bob
  for y = -10 + bob, top, -1 do
    local t = (-10 - y) / 20.0
    local hw = 7 + math.floor(t * 3)
    px(img, -hw, y, hw * 2, 1, C.u)
    px(img, -hw, y, 2, 1, C.v)
    px(img, hw - 2, y, 2, 1, C.U)
  end
  -- The open cloak shows a tapered tunic, not a slab.
  px(img, -3, -27 + bob, 6, 7, C.F)
  px(img, -3, -27 + bob, 1, 7, C.f)
  px(img, -4, -21 + bob, 9, 7, C.F)
  px(img, -4, -21 + bob, 1, 7, C.f)
  -- Collar and belt cross the chest.
  px(img, -7, -28 + bob, 14, 2, C.c)
  px(img, -9, -14 + bob, 18, 3, C.u)
  px(img, -6, -14 + bob, 12, 2, C.d)
  -- Satchel on the left hip.
  el(img, -8, -16 + bob, 3, 3, C.b)
  el(img, -8, -16 + bob, 2, 2, C.B)
  -- Arms: frame 1 rests on the ground, frame 2 lifts a hand clear of the lap.
  if f == 1 then
    ln(img, -6, -25 + bob, -10, -5 + bob, C.u, 2)
    px(img, -12, -5 + bob, 4, 2, C.F)
    px(img, -12, -5 + bob, 4, 1, C.f)
  else
    ln(img, 5, -25 + bob, 9, -21 + bob, C.u, 2)
    el(img, 10, -21 + bob, 2, 2, C.F)
  end
  head(img, 6 + bob)
end

local function draw(img, f)
  if f == 9 then
    asleep(img)
    return
  end
  if f == 12 or f == 13 then
    stirring(img, f - 11)
    return
  end

  local bob, ll, lr = 0, 0, 0
  local swing = 0
  local carrying = f >= 10
  local working = f == 7 or f == 8

  if f <= 2 then
    bob = (f == 2) and -1 or 0
  elseif f <= 6 then
    local k = f - 2
    bob = (k % 2 == 0) and -1 or 0
    if k == 1 then ll = -2 end
    if k == 2 then ll = 1 end
    if k == 3 then lr = -2 end
    if k == 4 then lr = 1 end
  elseif working then
    bob = (f == 8) and -1 or 0
  else
    local k = f - 9
    bob = (k % 2 == 0) and -1 or 0
    if k == 1 then ll = -2 else lr = -2 end
  end
  swing = (ll ~= 0) and 2 or ((lr ~= 0) and -2 or 0)
  if working then swing = 0 end

  legs(img, ll, lr)
  body(img, bob)
  if working then
    arm(img, -9, -1)
    arm(img, 9, 1)
    pick(img, (f == 8) and 3 or 0)
  else
    arm(img, -9, -swing)
    arm(img, 9, swing)
  end
  if carrying then sack(img) end
  head(img, bob)
end

local spr = L.sprite(W, H, out, "rowan")
L.frames(spr, 13, draw)
L.tag(spr, 1, "idle", 1, 2)
L.tag(spr, 2, "walk", 3, 6)
L.tag(spr, 3, "work", 7, 8)
L.tag(spr, 4, "asleep", 9, 9)
L.tag(spr, 5, "carry", 10, 11)
L.tag(spr, 6, "stirring", 12, 13)
L.save(spr)
