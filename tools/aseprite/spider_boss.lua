-- Boss spider, 48x40, two walk frames. Own canvas because the normal spiders
-- are 24x20. Armoured body, bone crown behind the head, ember eyes and studs.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local C = L.palette {
  o = P.ink,
  p = "6b2f43",
  P = "a34d5b",
  R = P.ember,
  b = P.stone4,
  d = P.stone2,
}

-- Left-side legs {body_x, body_y, knee_x, knee_y, tip_x, tip_y}; mirrored at x=48.
local LEGS_A = {
  { 16, 16, 8, 10, 3, 4 },
  { 15, 19, 6, 17, 2, 13 },
  { 15, 22, 6, 24, 2, 27 },
  { 16, 25, 9, 30, 4, 34 },
}
local LEGS_B = {
  { 16, 16, 10, 12, 5, 7 },
  { 15, 19, 7, 19, 3, 16 },
  { 15, 22, 7, 23, 3, 25 },
  { 16, 25, 10, 29, 6, 32 },
}

-- Crown spikes {centre_x, height, half_width}, same base line for all.
local CROWN = {
  { 24, 17, 3 },
  { 20, 13, 2 },
  { 28, 13, 2 },
  { 17, 9, 2 },
  { 31, 9, 2 },
}
local CROWN_BASE = 20

local function tri(img, cx, ybase, halfw, h, c)
  for i = 0, h - 1 do
    local w = L.rnd(halfw * (h - 1 - i) / math.max(1, h - 1))
    L.rect(img, cx - w, ybase - i, w * 2 + 1, 1, c)
  end
end

local function leg(img, list, dy, c, thick)
  for _, l in ipairs(list) do
    local x0, y0, kx, ky, x1, y1 = l[1], l[2], l[3], l[4], l[5], l[6]
    for _, mx in ipairs({ 0, 1 }) do
      -- mirror a thick block, not just its origin
      local f = function(x) return mx == 0 and x or (49 - x - thick) end
      L.line(img, f(x0), y0 + dy, f(kx), ky + dy, c, thick)
      L.line(img, f(kx), ky + dy, f(x1), y1 + dy, c, thick)
    end
  end
end

local function crown(img, dy)
  for _, s in ipairs(CROWN) do
    local cx, h, hw = s[1], s[2], s[3]
    tri(img, cx, CROWN_BASE + dy, hw + 1, h + 1, C.o)
    tri(img, cx, CROWN_BASE + dy, hw, h, C.b)
    L.rect(img, cx, CROWN_BASE + dy - h + 1, 1, 2, C.R)
  end
end

local function body(img, dy)
  -- abdomen (back segment)
  L.ellipse(img, 24, 31 + dy, 12, 8, C.o)
  L.ellipse(img, 24, 31 + dy, 11, 7, C.p)
  L.ellipse(img, 24, 31 + dy, 8, 4, C.P)
  -- cephalothorax (front segment)
  L.ellipse(img, 24, 19 + dy, 9, 6, C.o)
  L.ellipse(img, 24, 19 + dy, 8, 5, C.p)
  L.ellipse(img, 24, 19 + dy, 6, 3, C.P)
end

local function detail(img, dy)
  -- bone armour plates on the abdomen shoulders
  L.rect(img, 17, 27 + dy, 3, 1, C.b)
  L.rect(img, 29, 27 + dy, 3, 1, C.b)
  L.rect(img, 15, 33 + dy, 3, 1, C.d)
  L.rect(img, 31, 33 + dy, 3, 1, C.d)
  -- ember spine studs
  for _, y in ipairs({ 28, 34 }) do
    L.rect(img, 24, y + dy, 1, 1, C.R)
    L.rect(img, 23, y + 1 + dy, 3, 1, C.R)
    L.rect(img, 24, y + 2 + dy, 1, 1, C.R)
  end
  -- bone brow and ember eyes
  L.rect(img, 19, 15 + dy, 11, 1, C.b)
  L.rect(img, 21, 18 + dy, 2, 2, C.R)
  L.rect(img, 26, 18 + dy, 2, 2, C.R)
  L.rect(img, 19, 21 + dy, 1, 1, C.R)
  L.rect(img, 29, 21 + dy, 1, 1, C.R)
end

local spr = L.sprite(48, 40, out, "spider_boss")
L.frames(spr, 2, function(img, f)
  local dy = (f == 2) and -1 or 0
  local list = (f == 2) and LEGS_B or LEGS_A
  leg(img, list, dy, C.o, 3)
  leg(img, list, dy, C.p, 2)
  crown(img, dy)
  body(img, dy)
  detail(img, dy)
end)
L.tag(spr, 1, "boss", 1, 2)
L.save(spr)
