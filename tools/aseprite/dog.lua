-- Sir Pip, 16x16. Two run frames cycle the existing legs-apart / legs-together art.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local C = L.palette {
  o = P.ink, h = P.stone4, s = P.stone3, d = P.stone1,
  f = P.cream, F = P.cream2, e = P.ink, n = P.ink,
  t = P.red, c = P.blue2, C = P.blue1, b = P.brown1,
}

local IDLE = {
  "....hhhhhhhh....",
  "..hhsssssssshh..",
  ".hsddddddddddsh.",
  ".hssssssssssssh.",
  "oFffffffffffffFo",
  ".fFffffffffffFf.",
  ".fFffeffffeffFf.",
  ".fFffffffffffFf.",
  ".fFfffnnnnfffFf.",
  "..ffffttttffff..",
  "..ocCCCCCCCCco..",
  ".ocCCCCCCCCCCco.",
  "ocCCCCCCCCCCCCco",
  "..oc........co..",
  "..obb......bbo..",
  "..obb......bbo..",
}

local RUN = {
  "....hhhhhhhh....",
  "..hhsssssssshh..",
  ".hsddddddddddsh.",
  ".hssssssssssssh.",
  "oFffffffffffffFo",
  ".fFffffffffffFf.",
  ".fFffeffffeffFf.",
  ".fFffffffffffFf.",
  ".fFfffnnnnfffFf.",
  "..ffffttttffff..",
  "..ocCCCCCCCCco..",
  ".ocCCCCCCCCCCco.",
  "ocCCCCCCCCCCCCco",
  "..oc........co..",
  ".obb........bbo.",
  ".obb........bbo.",
}

local spr = L.sprite(16, 16, out, "dog")
L.frames(spr, 3, function(img, f)
  L.rows(img, f == 2 and RUN or IDLE, C)
end)
L.tag(spr, 1, "idle", 1, 1)
L.tag(spr, 2, "run", 2, 3)
L.save(spr)
