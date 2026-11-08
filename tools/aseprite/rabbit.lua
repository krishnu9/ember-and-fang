-- Camp rabbit, 18x16, single frame. Front-facing, two upright ears, cream fur.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local C = L.palette {
  o = P.ink, F = P.cream, f = P.cream2, c = P.cream3, e = P.ink, n = P.red,
}

local ROWS = {
  ".....o......o.....",
  "....oFo....oFo....",
  "....oFo....oFo....",
  "....oco....oco....",
  "....oFo....oFo....",
  "....oFo....oFo....",
  "...oFFo....oFFo...",
  "..oFFFFooooFFFFo..",
  "..oFFFFFFFFFFFFo..",
  ".oFFFeFFFFFFeFFFo.",
  ".oFFFFFFFFFFFFFFo.",
  ".oFFFFFFFFFFFFFFo.",
  ".oFFFFFFnnFFFFFFo.",
  "..oFFFFFFFFFFFFo..",
  "...offffffffffo...",
  "....oFFo..oFFo....",
}

assert(#ROWS == 16, "rabbit art must be 16 rows")
for i, row in ipairs(ROWS) do
  assert(#row == 18, "rabbit row " .. i .. " is " .. #row .. " wide")
end

local spr = L.sprite(18, 16, out, "rabbit")
L.frames(spr, 1, function(img)
  L.rows(img, ROWS, C)
end)
L.tag(spr, 1, "idle", 1, 1)
L.save(spr)
