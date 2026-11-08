-- Sir Pip, 24x32 Shiba knight on a 40x48 canvas (body at 8,16; feet on y47).
-- Sword arm in the left padding, round shield in the right.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

local C = L.palette {
  o = P.ink, f = P.cream, F = P.cream2, c = P.cream3, w = P.white,
  b = P.brown1, B = P.brown2, e = P.ink,
  s = P.stone3, S = P.stone4, d = P.stone1,
  g = P.gold, G = P.gold2,
  u = P.blue2, U = P.blue1, h = P.blue4,
}

local OX, OY = 8, 16

-- Head: local y 0..15 (ears, face, chin under the scarf).
local HEAD = {
  ".....oo..........oo.....",
  "....obbo........obbo....",
  "...oBFbo........obFBo...",
  "..oBFFbo........obFFBo..",
  ".oBFFbbo........obbFFBo.",
  ".oBFFbboooooooooobbFFBo.",
  ".obbbbbbffffffffbbbbbbo.",
  ".oFFFffffffffffffffccco.",
  "oFFFfffffffffffffffcccco",
  "oFFfweeffffffffffweefcco",
  "offfeeeffffffffffeeefcco",
  "offffeffwwwwwwwwffeffcco",
  "ofcffffwwwwoowwwwffffcco",
  "occfffwwwwowwowwwwffccco",
  "occffwwwwwwwwwwffcccccco",
  "...occcccccccccccccco...",
}

-- Torso: local y 15..24 (scarf, gold collar, tunic, belt).
local TORSO = {
  "....ouuuuuuuuuuuuuuo....",
  "...ouuuuuuugguuuuuUUo...",
  "....oUUUUUUggUUUUUUo....",
  ".oSSsouuuuuuuuuuuuosSSo.",
  ".oSssouuuguguguuuuodsso.",
  ".osssouuuuggguuuuuossso.",
  ".....ouuuuggguuuuuo.....",
  ".....ouuuuuuuuuuuuo.....",
  ".....obbbbbggbbbbbo.....",
  ".....obbbbbbbbbbbbo.....",
}

-- Legs: local y 24..31, feet always on the last row.
local LEGS = {
  wide = {
    ".....obbbbbbbbbbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    "....oBbbbbo..oBbbbbo....",
    "....oBbbbbo..oBbbbbo....",
  },
  narrow = {
    ".....obbbbbbbbbbbbo.....",
    "......oBbbbooBbbbo......",
    "......oBbbbooBbbbo......",
    "......oBbbbooBbbbo......",
    "......oBbbbooBbbbo......",
    "......oBbbbooBbbbo......",
    ".....oBbbbbooBbbbbo.....",
    ".....oBbbbbooBbbbbo.....",
  },
  lift = {
    ".....obbbbbbbbbbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    ".....oBbbbo..oBbbbo.....",
    "....oBbbbbo..oBbbbo.....",
    ".............oBbbbbo....",
    ".............oBbbbbo....",
  },
}

local function check(name, rows, w)
  for i, r in ipairs(rows) do
    assert(#r == w, name .. " row " .. i .. " is " .. #r .. " wide, want " .. w)
  end
end
check("HEAD", HEAD, 24)
check("TORSO", TORSO, 24)
for k, rows in pairs(LEGS) do check("LEGS." .. k, rows, 24) end

-- Sword held aloft, viewer's left. All coords are canvas coords.
local function sword(img, dy)
  local function px(x, y, w, h, c) L.rect(img, x, y + dy, w, h, c) end

  px(3, 6, 2, 1, C.o)             -- point
  px(2, 7, 3, 1, C.o)
  px(3, 7, 1, 1, C.S)
  px(2, 8, 4, 21, C.o)            -- blade body
  px(3, 8, 2, 21, C.s)
  px(3, 8, 1, 21, C.S)            -- lit edge

  px(1, 29, 7, 1, C.o)            -- crossguard
  px(2, 29, 5, 1, C.G)
  px(3, 29, 3, 1, C.g)

  px(2, 30, 4, 1, C.o)            -- grip
  px(3, 30, 2, 1, C.b)

  px(1, 31, 5, 4, C.o)            -- paw fist
  px(2, 32, 3, 2, C.f)
  px(2, 32, 1, 1, C.F)

  px(2, 35, 3, 2, C.o)            -- pommel
  px(3, 35, 1, 1, C.g)

  -- forearm: stepped band from the fist down to the pauldron
  px(5, 33, 4, 1, C.o)
  px(6, 34, 4, 1, C.o)
  px(7, 35, 4, 1, C.o)
  px(8, 36, 4, 1, C.o)
  px(6, 33, 2, 1, C.s)
  px(7, 34, 2, 1, C.s)
  px(8, 35, 2, 1, C.s)
  px(9, 36, 2, 1, C.s)
  px(6, 33, 1, 1, C.S)            -- lit edge
end

-- Round shield, viewer's right.
local function shield(img, dy)
  local cx, cy = 34, 37 + dy
  L.ellipse(img, cx, cy, 5, 5, C.o)
  L.ellipse(img, cx, cy, 4, 4, C.s)
  L.ellipse(img, cx, cy, 3, 3, C.u)

  L.rect(img, cx - 4, cy - 3, 2, 1, C.S)   -- steel lit rim
  L.rect(img, cx - 4, cy - 2, 1, 2, C.S)
  L.rect(img, cx + 3, cy - 1, 1, 3, C.d)   -- steel shadowed rim
  L.rect(img, cx + 1, cy + 4, 3, 1, C.d)
  L.rect(img, cx + 3, cy + 2, 1, 1, C.d)

  L.rect(img, cx - 3, cy - 2, 2, 1, C.h)   -- blue field shading
  L.rect(img, cx + 1, cy + 2, 2, 1, C.U)

  L.rect(img, cx - 2, cy - 1, 1, 1, C.g)   -- gold paw emblem
  L.rect(img, cx, cy - 1, 1, 1, C.g)
  L.rect(img, cx + 2, cy - 1, 1, 1, C.g)
  L.rect(img, cx - 1, cy, 3, 2, C.g)
  L.rect(img, cx, cy + 1, 1, 1, C.G)
end

local function draw(img, f)
  local bob, legs, blink
  if f <= 4 then
    bob = (f % 2 == 0) and -1 or 0
    legs, blink = "wide", f == 3
  else
    local k = f - 4
    bob = (k % 2 == 0) and -1 or 0
    legs = ({"wide", "narrow", "lift"})[(k - 1) % 3 + 1]
    blink = false
  end

  L.rows(img, LEGS[legs], C, OX, OY + 24)
  L.rows(img, HEAD, C, OX, OY + bob)
  L.rows(img, TORSO, C, OX, OY + 15 + bob)
  sword(img, bob)
  shield(img, bob)

  if blink then
    L.rect(img, OX + 4, OY + bob + 9, 3, 3, C.f)
    L.rect(img, OX + 17, OY + bob + 9, 3, 3, C.f)
    L.rect(img, OX + 4, OY + bob + 10, 3, 1, C.o)
    L.rect(img, OX + 17, OY + bob + 10, 3, 1, C.o)
  end
end

local spr = L.sprite(40, 48, out, "dog")
L.frames(spr, 10, draw)
L.tag(spr, 1, "idle", 1, 4)
L.tag(spr, 2, "run", 5, 10)
L.save(spr)
