-- Spiders, 12x10. One row map, four palettes, two walk frames each.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local A = {
  "..o......o..",
  ".o.o....o.o.",
  "o...o..o...o",
  ".o..oooo..o.",
  "..opPppPpo..",
  ".opPpRRpPpo.",
  "..opPppPpo..",
  ".o..oooo..o.",
  "o...o..o...o",
  ".o.o....o.o.",
}

local B = {
  "...o....o...",
  "..o.o..o.o..",
  ".o...oo...o.",
  "..oooooooo..",
  "..opPppPpo..",
  ".opPpRRpPpo.",
  "..opPppPpo..",
  ".o..oooo..o.",
  "..o.o..o.o..",
  "...o....o...",
}

-- { name, p, P, R }
local TYPES = {
  { "crawler", P.purple3, P.purple4, P.eye },
  { "runner",  P.teal2,   P.teal,    P.ember },
  { "armored", P.stone2,  P.stone4,  P.eye },
  { "boss",    "6b2f43",  "a34d5b",  P.ember },
}

local spr = L.sprite(12, 10, out, "spiders")
L.frames(spr, #TYPES * 2, function(img, f)
  local def = TYPES[math.floor((f - 1) / 2) + 1]
  local C = {
    o = L.col(P.ink),
    L = L.col(P.purple1),
    p = L.col(def[2]),
    P = L.col(def[3]),
    R = L.col(def[4]),
  }
  L.rows(img, ((f - 1) % 2 == 0) and A or B, C)
end)
for i, def in ipairs(TYPES) do
  L.tag(spr, i, def[1], (i - 1) * 2 + 1, i * 2)
end
L.save(spr)
