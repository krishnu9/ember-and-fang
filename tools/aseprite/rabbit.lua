-- Camp rabbit, 9x8, single frame.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local C = L.palette {
  o = P.ink, F = P.cream3, f = P.cream, e = P.ink, n = P.red,
}

local ROWS = {
  "..o...o..",
  ".oFo.oFo.",
  ".oFo.oFo.",
  ".oFoooFo.",
  "oFffffffo",
  "oFfefefFo",
  "oFffffffo",
  ".offfffo.",
}

local spr = L.sprite(9, 8, out, "rabbit")
L.frames(spr, 1, function(img)
  L.rows(img, ROWS, C)
end)
L.tag(spr, 1, "idle", 1, 1)
L.save(spr)
