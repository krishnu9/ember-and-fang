-- Spiders, 24x20. Articulated legs (thick at the root, 1px at the tip) under a
-- hand-drawn body. Six frames: crawler / runner / armored, two walk poses each.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

-- Left-side legs as {body_x, body_y, knee_x, knee_y, tip_x, tip_y}; mirrored at x=23.
local LEGS_A = {
  { 8, 9, 4, 5, 1, 3 },
  { 7, 11, 3, 9, 1, 7 },
  { 7, 13, 3, 15, 1, 16 },
  { 8, 15, 4, 17, 1, 19 },
}
local LEGS_B = {
  { 8, 9, 5, 6, 2, 4 },
  { 7, 11, 4, 12, 1, 10 },
  { 7, 13, 4, 12, 1, 14 },
  { 8, 15, 5, 16, 2, 18 },
}

-- Drawn at y8; head on top, abdomen below.
local BODY = {
  ".........oooooo.........",
  "........oPPPPPPo........",
  "........oRRPPRRo........",
  "......oPPPPPPPPPPo......",
  ".....oPpPPPPPPPPpPo.....",
  ".....oPppPPPPPPppPo.....",
  "......oPppPPPPppPo......",
  ".......oPPPPPPPPo.......",
  "........oPPPPPPo........",
  ".........oooooo.........",
}

assert(#BODY == 10, "spider body must be 10 rows (offset y8)")
for i, row in ipairs(BODY) do
  assert(#row == 24, "spider body row " .. i .. " is " .. #row .. " wide")
end

-- { name, p, P, R }
local TYPES = {
  { "crawler", P.purple3, P.purple4, P.eye },
  { "runner",  P.teal2,   P.teal,    P.ember },
  { "armored", P.stone2,  P.stone4,  P.eye },
}

local function legs(img, list, c)
  for _, l in ipairs(list) do
    for _, mx in ipairs({ 0, 1 }) do
      -- mirror a thick block, not just its origin (else the right legs shift 1px)
      local f = function(x, t) return mx == 0 and x or (24 - x - t) end
      L.line(img, f(l[1], 2), l[2], f(l[3], 2), l[4], c, 2)
      L.line(img, f(l[3], 1), l[4], f(l[5], 1), l[6], c)
    end
  end
end

local function leg_core(img, list, c)
  for _, l in ipairs(list) do
    for _, mx in ipairs({ 0, 1 }) do
      local f = function(x, t) return mx == 0 and x or (24 - x - t) end
      L.line(img, f(l[1], 1), l[2], f(l[3], 1), l[4], c)
    end
  end
end

local spr = L.sprite(24, 20, out, "spiders")
L.frames(spr, #TYPES * 2, function(img, f)
  local def = TYPES[math.floor((f - 1) / 2) + 1]
  local C = {
    o = L.col(P.ink),
    p = L.col(def[2]),
    P = L.col(def[3]),
    R = L.col(def[4]),
  }
  local list = ((f - 1) % 2 == 0) and LEGS_A or LEGS_B
  legs(img, list, C.o)
  leg_core(img, list, C.p)
  L.rows(img, BODY, C, 0, 8)
end)
for i, def in ipairs(TYPES) do
  L.tag(spr, i, def[1], (i - 1) * 2 + 1, i * 2)
end
L.save(spr)
