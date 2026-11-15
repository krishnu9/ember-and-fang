-- Sir Pip, 24x32 Shiba knight on a 40x48 canvas.
-- Ported from the reference generator that produced assets/sprites/dog/*.png.
-- Each frame is a grid of palette letters; every closed shape gets a 1px ink
-- outline, and the whole figure is shifted by OX so its centre lands on the
-- registry anchor column (20) rather than the drawing centre (18).
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

-- Letters, not palette names: 12 hues, no grey and no red.
local K = L.palette {
  o = P.ink, f = P.cream, F = P.cream2, c = P.cream3, e = P.ember,
  G = P.gold, H = P.gold2,
  b = P.brown1, B = P.brown2, t = P.brown3,
  U = P.blue1, u = P.blue2,
}

local W, H = 40, 48
local OX = 2 -- keeps the silhouette centred on anchor column 20

local function blank()
  local g = {}
  for y = 0, H - 1 do
    local row = {}
    for x = 0, W - 1 do row[x] = "." end
    g[y] = row
  end
  return g
end

-- Drawing coordinates are unshifted; OX is applied once, on the way out.
local function set_px(g, x, y, ch)
  local cx = x + OX
  if cx >= 0 and cx < W and y >= 0 and y < H then g[y][cx] = ch end
end

-- A part is a keyed set of pixels. The key is x * 256 + y, so lookups stay flat.
local function put(part, x, y, ch)
  part[x * 256 + y] = { x = x, y = y, ch = ch }
end

local function block(part, x0, x1, y0, y1, fn)
  for y = y0, y1 do
    for x = x0, x1 do put(part, x, y, fn(x, y)) end
  end
end

-- Ring every pixel's 4-neighbours that the part does not claim, in ink, then
-- paint the part over them. A later part therefore sits on an earlier one.
local function shape(g, part)
  local ring = {}
  for _, p in pairs(part) do
    local n = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
    for i = 1, 4 do
      local nx, ny = p.x + n[i][1], p.y + n[i][2]
      if not part[nx * 256 + ny] then ring[nx * 256 + ny] = { x = nx, y = ny } end
    end
  end
  for _, p in pairs(ring) do set_px(g, p.x, p.y, "o") end
  for _, p in pairs(part) do set_px(g, p.x, p.y, p.ch) end
end

-- Legs and boots. Boots are brown1 with a brown2 lit top-left.
local function legs(g, mode)
  local left, right = {}, {}
  if mode == "idle" then
    block(left, 14, 17, 42, 46, function(x, y) return (x <= 15 and y <= 44) and "B" or "b" end)
    block(right, 22, 25, 42, 46, function(x, y) return (x <= 23 and y <= 44) and "B" or "b" end)
  elseif mode == "run0" then
    block(left, 15, 18, 42, 46, function(x) return x <= 16 and "B" or "b" end)
    block(right, 11, 13, 41, 45, function(x) return x <= 12 and "B" or "b" end)
  elseif mode == "run1" then
    block(left, 14, 17, 41, 45, function(x) return x <= 15 and "B" or "b" end)
    block(right, 21, 24, 40, 44, function(x) return x <= 22 and "B" or "b" end)
  elseif mode == "run2" then
    block(right, 23, 26, 41, 45, function(x) return x <= 24 and "B" or "b" end)
    block(left, 12, 14, 41, 44, function(x) return x <= 13 and "B" or "b" end)
  elseif mode == "run3" then
    block(right, 21, 24, 42, 46, function(x) return x <= 22 and "B" or "b" end)
    block(left, 14, 16, 41, 45, function(x) return x <= 15 and "B" or "b" end)
  elseif mode == "run4" then
    block(left, 15, 18, 40, 44, function(x) return x <= 16 and "B" or "b" end)
    block(right, 20, 23, 41, 45, function(x) return x <= 21 and "B" or "b" end)
  else -- run5
    block(left, 14, 17, 42, 46, function(x) return x <= 15 and "B" or "b" end)
    block(right, 23, 25, 41, 44, function(x) return x <= 24 and "B" or "b" end)
  end
  shape(g, left)
  shape(g, right)
end

-- Head and ear pair. The left ear carries the asymmetric notch; the tips are ember.
local LEFT_EAR = {
  { 13, 0, "e" }, { 14, 0, "e" },
  { 13, 1, "e" }, { 14, 1, "t" }, { 15, 1, "t" },
  { 13, 2, "e" }, { 14, 2, "t" }, { 15, 2, "B" },
  { 13, 3, "e" }, { 14, 3, "f" }, { 15, 3, "t" }, { 16, 3, "B" },
  { 12, 4, "e" }, { 13, 4, "t" }, { 14, 4, "f" }, { 15, 4, "t" }, { 16, 4, "B" },
  { 12, 5, "e" }, { 13, 5, "t" }, { 14, 5, "f" }, { 15, 5, "f" }, { 16, 5, "t" }, { 17, 5, "B" },
}

local RIGHT_EAR = {
  { 26, 0, "e" }, { 27, 0, "e" },
  { 25, 1, "e" }, { 26, 1, "t" }, { 27, 1, "t" },
  { 25, 2, "t" }, { 26, 2, "t" }, { 27, 2, "B" }, { 28, 2, "B" },
  { 24, 3, "t" }, { 25, 3, "f" }, { 26, 3, "t" }, { 27, 3, "B" }, { 28, 3, "B" },
  { 24, 4, "t" }, { 25, 4, "f" }, { 26, 4, "f" }, { 27, 4, "t" }, { 28, 4, "B" },
  { 23, 5, "t" }, { 24, 5, "f" }, { 25, 5, "f" }, { 26, 5, "t" }, { 27, 5, "B" }, { 28, 5, "B" },
}

local function head_shape(hy)
  local head = {}
  for _, p in ipairs(LEFT_EAR) do put(head, p[1], hy + p[2], p[3]) end
  for _, p in ipairs(RIGHT_EAR) do put(head, p[1], hy + p[2], p[3]) end
  for dy = 6, 16 do
    local y = hy + dy
    local x0, x1
    if dy <= 9 then
      x0, x1 = 12, 28
    elseif dy <= 14 then
      x0, x1 = 11, 29
    elseif dy == 15 then
      x0, x1 = 12, 28
    else
      x0, x1 = 13, 26
    end
    for x = x0, x1 do
      local col
      if dy <= 10 then
        if x <= 13 then col = "e"
        elseif x >= 26 then col = "B"
        else col = "t" end
      elseif dy <= 12 then
        if dy == 11 and (x == 15 or x == 16 or x == 23 or x == 24) then col = "f"
        elseif x <= 13 then col = "e"
        elseif x >= 27 then col = "B"
        elseif x >= 19 and x <= 21 then col = "t"
        else col = "f" end
      else
        if x <= 13 and dy <= 14 then col = "e"
        elseif x >= 27 or dy == 16 then col = "c"
        elseif x >= 25 or dy == 15 then col = "F"
        else col = "f" end
      end
      put(head, x, y, col)
    end
  end
  return head
end

-- Hilt and blade, held aloft on the viewer's left, clear of the left ear.
local function sword_shape(sx, sy)
  local arm = {}
  put(arm, sx + 3, sy + 5, "u")
  put(arm, sx + 4, sy + 5, "U")
  put(arm, sx + 2, sy + 4, "f")
  put(arm, sx + 3, sy + 4, "F")
  put(arm, sx + 4, sy + 4, "U")
  put(arm, sx + 1, sy + 3, "f")
  put(arm, sx + 2, sy + 3, "f")
  put(arm, sx + 3, sy + 3, "F")
  put(arm, sx, sy + 2, "e")
  put(arm, sx + 1, sy + 2, "f")
  put(arm, sx + 2, sy + 2, "F")

  local sword = {}
  put(sword, sx + 1, sy + 4, "H") -- pommel
  put(sword, sx + 1, sy + 1, "b") -- grip
  put(sword, sx - 1, sy, "G")     -- crossguard
  put(sword, sx, sy, "e")
  put(sword, sx + 1, sy, "G")
  put(sword, sx + 2, sy, "H")
  put(sword, sx + 3, sy, "H")
  for by = sy - 11, sy - 1 do
    put(sword, sx, by, "e")     -- ember lit edge
    put(sword, sx + 1, by, "f") -- cream core
    put(sword, sx + 2, by, "F") -- cream2 shaded edge
  end
  put(sword, sx + 1, sy - 12, "e")
  return arm, sword
end

-- Round buckler on the viewer's right. Gold rim, gold2 face, ember boss:
-- art bible Section 4 forbids red on anything static.
local function shield_shape(shx, shy)
  local part = {}
  for dy = 0, 4 do
    for dx = 0, 4 do
      if not ((dx == 0 or dx == 4) and (dy == 0 or dy == 4)) then
        local ch
        if dx == 0 or dx == 4 or dy == 0 or dy == 4 then
          ch = "G"
        elseif dx == 2 and dy == 2 then
          ch = "e"
        else
          ch = "H"
        end
        put(part, shx + dx, shy + dy, ch)
      end
    end
  end
  return part
end

local function build(s)
  local g = blank()

  -- 1. tail, behind the body
  local tail = {}
  local ty = 36 + s.torso_dy + s.tail_dy
  put(tail, 11, ty + 1, "c")
  put(tail, 12, ty + 1, "F")
  put(tail, 10, ty, "F")
  put(tail, 11, ty, "f")
  put(tail, 12, ty, "f")
  put(tail, 10, ty - 1, "e")
  put(tail, 11, ty - 1, "f")
  put(tail, 11, ty - 2, "e")
  put(tail, 12, ty - 2, "F")
  shape(g, tail)

  -- 2. legs and boots
  legs(g, s.leg)

  -- 3. tunic, belt and crest
  local torso = {}
  local ty0 = 34 + s.torso_dy
  for y = ty0, ty0 + 7 do
    for x = 13, 26 do
      if not (y == ty0 and (x == 13 or x == 26)) then
        put(torso, x, y, (x <= 15 and y <= ty0 + 4) and "u" or "U")
      end
    end
  end
  for x = 14, 25 do put(torso, x, ty0 + 6, (x > 21) and "H" or "G") end
  put(torso, 20, ty0 + 2, "G")
  put(torso, 19, ty0 + 3, "G")
  put(torso, 20, ty0 + 3, "e")
  put(torso, 21, ty0 + 3, "H")
  put(torso, 20, ty0 + 4, "H")
  shape(g, torso)

  -- 4. sword arm, then the sword itself. sword_dx and shield_dx default to 0.
  local sx = 7 + (s.sword_dx or 0)
  local sy = 27 + s.sword_dy
  local arm, sword = sword_shape(sx, sy)
  shape(g, arm)
  shape(g, sword)

  -- 5. head and ear pair
  local hy = 16 + s.head_dy
  shape(g, head_shape(hy))
  set_px(g, 15, hy + 12, "o")
  set_px(g, 16, hy + 12, "o")
  set_px(g, 15, hy + 13, "o")
  set_px(g, 16, hy + 13, "o")
  set_px(g, 23, hy + 12, "o")
  set_px(g, 24, hy + 12, "o")
  set_px(g, 23, hy + 13, "o")
  set_px(g, 24, hy + 13, "o")
  set_px(g, 19, hy + 14, "o")
  set_px(g, 20, hy + 14, "o")
  set_px(g, 19, hy + 15, "c")
  set_px(g, 20, hy + 15, "c")

  -- 6. buckler, last so it sits over the shoulder
  shape(g, shield_shape(26 + (s.shield_dx or 0), 34 + s.shield_dy))

  return g
end

-- Frames 1-4 idle at 4 fps: one-pixel breathing, ears and eyes still.
local IDLE = {
  { head_dy = 0, torso_dy = 0, sword_dy = 0, shield_dy = 0, leg = "idle", tail_dy = 0 },
  { head_dy = 0, torso_dy = 1, sword_dy = 1, shield_dy = 1, leg = "idle", tail_dy = 0 },
  { head_dy = 0, torso_dy = 1, sword_dy = 1, shield_dy = 1, leg = "idle", tail_dy = 1 },
  { head_dy = 0, torso_dy = 0, sword_dy = 0, shield_dy = 0, leg = "idle", tail_dy = 0 },
}

-- Frames 5-10 run at 10 fps: the bob is drawn into the art, one to two pixels.
local RUN = {
  { head_dy = 0, torso_dy = 0, sword_dy = 0, sword_dx = 0, shield_dy = 0, shield_dx = 0, leg = "run0", tail_dy = 0 },
  { head_dy = -1, torso_dy = -1, sword_dy = -1, sword_dx = -1, shield_dy = -1, shield_dx = 1, leg = "run1", tail_dy = -1 },
  { head_dy = -1, torso_dy = -1, sword_dy = -1, sword_dx = 0, shield_dy = -1, shield_dx = 1, leg = "run2", tail_dy = -1 },
  { head_dy = 1, torso_dy = 1, sword_dy = 1, sword_dx = 1, shield_dy = 1, shield_dx = 0, leg = "run3", tail_dy = 1 },
  { head_dy = -1, torso_dy = -1, sword_dy = -1, sword_dx = 0, shield_dy = -1, shield_dx = -1, leg = "run4", tail_dy = -1 },
  { head_dy = 0, torso_dy = 0, sword_dy = 0, sword_dx = -1, shield_dy = 0, shield_dx = 0, leg = "run5", tail_dy = 0 },
}

local SPECS = {}
for i = 1, 4 do SPECS[i] = IDLE[i] end
for i = 1, 6 do SPECS[i + 4] = RUN[i] end

local function draw(img, f)
  local g = build(SPECS[f])
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local c = K[g[y][x]]
      if c then img:drawPixel(x, y, c) end
    end
  end
end

local spr = L.sprite(40, 48, out, "dog")
L.frames(spr, 10, draw)
L.tag(spr, 1, "idle", 1, 4)
L.tag(spr, 2, "run", 5, 10)
L.save(spr)
