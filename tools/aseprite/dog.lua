-- Sir Pip, 24x32 Shiba knight on a 40x48 canvas.
-- Ported from the reference generators that produced assets/sprites/dog/*.png.
-- Each frame is a grid of palette letters; every closed shape gets a 1px ink
-- outline, and the whole figure is shifted by OX so its centre lands on the
-- registry anchor column (20) rather than the drawing centre (18).
--
-- Seven tags, 34 frames: idle (4), run (6), attack (6), hurt (4), bark (4),
-- eat (4), ko (6). Append new tags after the last one; tag ranges are 1-based
-- global frame indices, so an insert rewrites every exported PNG after it.
local here = assert(app.params["here"], "missing --script-param here")
local out = assert(app.params["out"], "missing --script-param out")
local L = dofile(here .. "/lib.lua")
local P = dofile(here .. "/palette.lua")

-- Letters, not palette names: 12 hues, no grey and no red.
-- Art bible Section 4 forbids red on anything static, so the buckler is
-- gold/gold2/ember even in the attack and KO frames.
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
-- The canvas top and bottom crop the ink ring: the ear tips lose their upper
-- ring, and the ground line at y=47 is the figure's bottom edge. The sides are
-- different: a pixel that would land past column 39 is a reach bug, so the
-- build fails loudly instead of clipping the silhouette.
local function set_px(g, x, y, ch)
  if y < 0 or y >= H then return end
  local cx = x + OX
  if cx < 0 or cx >= W then
    error(string.format("dog: pixel (%d,%d) -> (%d,%d) outside %dx%d",
      x, y, cx, y, W, H))
  end
  g[y][cx] = ch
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
-- The collapse frames (ko0..ko5) sink the legs and widen the stance.
local function legs(g, mode)
  local left, right = {}, {}
  local function lit(part, x0, x1, y0, y1, threshold, hi, lo, lit_y)
    block(part, x0, x1, y0, y1,
      function(x, y)
        local on = x <= threshold
        if lit_y then on = on and y <= lit_y end
        return on and hi or lo
      end)
  end
  if mode == "idle" then
    lit(left, 14, 17, 42, 46, 15, "B", "b", 44)
    lit(right, 22, 25, 42, 46, 23, "B", "b", 44)
  elseif mode == "brace" then
    lit(left, 13, 16, 42, 46, 14, "B", "b")
    lit(right, 22, 25, 42, 46, 23, "B", "b")
  elseif mode == "crouch" then
    lit(left, 12, 16, 43, 46, 14, "B", "b")
    lit(right, 21, 25, 43, 46, 23, "B", "b")
  elseif mode == "lunge" then
    lit(left, 12, 15, 42, 46, 13, "B", "b")
    lit(right, 24, 28, 42, 46, 26, "B", "b")
  elseif mode == "forward" then
    lit(left, 15, 18, 42, 46, 16, "B", "b")
    lit(right, 23, 26, 42, 46, 24, "B", "b")
  elseif mode == "hurt" or mode == "flinch" then
    block(left, 11, 14, 43, 46, function() return "b" end)
    block(right, 20, 23, 43, 46, function() return "b" end)
  elseif mode == "ko0" then
    lit(left, 12, 15, 42, 46, 13, "B", "b")
    lit(right, 21, 24, 42, 46, 22, "B", "b")
  elseif mode == "ko1" then
    block(left, 11, 14, 43, 46, function() return "b" end)
    block(right, 20, 23, 43, 46, function() return "b" end)
  elseif mode == "ko2" then
    block(left, 10, 14, 44, 46, function() return "b" end)
    block(right, 18, 22, 44, 46, function() return "b" end)
  elseif mode == "ko3" then
    block(left, 8, 13, 45, 46, function() return "b" end)
    block(right, 16, 20, 45, 46, function() return "b" end)
  elseif mode == "ko4" then
    block(left, 6, 11, 45, 46, function() return "b" end)
    block(right, 14, 19, 45, 46, function() return "b" end)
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

-- Tail. The ember tip is the warmest point on the back, and it rises with the
-- idle breathing and drops as the dog collapses.
local function tail(g, tx, ty)
  local part = {}
  put(part, tx + 1, ty + 1, "c")
  put(part, tx + 2, ty + 1, "F")
  put(part, tx, ty, "F")
  put(part, tx + 1, ty, "f")
  put(part, tx + 2, ty, "f")
  put(part, tx, ty - 1, "e")
  put(part, tx + 1, ty - 1, "f")
  put(part, tx + 1, ty - 2, "e")
  put(part, tx + 2, ty - 2, "F")
  shape(g, part)
end

-- Tunic, belt and crest. `w` and `h` shrink for the collapsed KO torso, and
-- `crest_high` moves the chest emblem up one row in those same frames.
local function torso(g, tx0, ty0, w, h, crest_high)
  local part = {}
  for y = ty0, ty0 + h - 1 do
    for x = tx0, tx0 + w - 1 do
      if not (y == ty0 and (x == tx0 or x == tx0 + w - 1)) then
        put(part, x, y, (x <= tx0 + 2 and y <= ty0 + 4) and "u" or "U")
      end
    end
  end
  local belt_y = ty0 + h - 2
  for x = tx0 + 1, tx0 + w - 2 do
    put(part, x, belt_y, (x > tx0 + w - 6) and "H" or "G")
  end
  local cx = tx0 + math.floor(w / 2)
  if crest_high then
    put(part, cx, ty0 + 2, "G")
    put(part, cx - 1, ty0 + 3, "G")
    put(part, cx, ty0 + 3, "e")
    put(part, cx + 1, ty0 + 3, "H")
    put(part, cx, ty0 + 4, "H")
  else
    put(part, cx, ty0 + 1, "G")
    put(part, cx - 1, ty0 + 2, "G")
    put(part, cx, ty0 + 2, "e")
    put(part, cx + 1, ty0 + 2, "H")
  end
  shape(g, part)
end

-- Head and ear pair. The left ear carries the asymmetric notch; the tips are
-- ember. `hx` shifts the whole head for a turn, a lunge or a collapse.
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

local function head_shape(hy, hx)
  local head = {}
  for _, p in ipairs(LEFT_EAR) do put(head, p[1] + hx, hy + p[2], p[3]) end
  for _, p in ipairs(RIGHT_EAR) do put(head, p[1] + hx, hy + p[2], p[3]) end
  for dy = 6, 16 do
    local y = hy + dy
    local x0, x1
    if dy <= 9 then
      x0, x1 = 12 + hx, 28 + hx
    elseif dy <= 14 then
      x0, x1 = 11 + hx, 29 + hx
    elseif dy == 15 then
      x0, x1 = 12 + hx, 28 + hx
    else
      x0, x1 = 13 + hx, 26 + hx
    end
    for x = x0, x1 do
      local col
      if dy <= 10 then
        if x <= 13 + hx then col = "e"
        elseif x >= 26 + hx then col = "B"
        else col = "t" end
      elseif dy <= 12 then
        if dy == 11 and (x == 15 + hx or x == 16 + hx
            or x == 23 + hx or x == 24 + hx) then col = "f"
        elseif x <= 13 + hx then col = "e"
        elseif x >= 27 + hx then col = "B"
        elseif x >= 19 + hx and x <= 21 + hx then col = "t"
        else col = "f" end
      else
        if x <= 13 + hx and dy <= 14 then col = "e"
        elseif x >= 27 + hx or dy == 16 then col = "c"
        elseif x >= 25 + hx or dy == 15 then col = "F"
        else col = "f" end
      end
      put(head, x, y, col)
    end
  end
  return head
end

-- Eyes, nose and mouth. `mouth` also opens an ink bite cavity inside the head
-- fill before the mouth pixels land, so the open jaw reads as a hole.
local function face(g, hx, hy, eyes, mouth)
  if mouth == "open_bite" then
    for y = hy + 13, hy + 15 do
      for x = 17 + hx, 22 + hx do set_px(g, x, y, "o") end
    end
  end
  if eyes == "dot" then
    for _, p in ipairs({
      { 15, 12 }, { 16, 12 }, { 15, 13 }, { 16, 13 },
      { 23, 12 }, { 24, 12 }, { 23, 13 }, { 24, 13 },
    }) do set_px(g, p[1] + hx, hy + p[2], "o") end
  elseif eyes == "closed" then
    for _, p in ipairs({ { 15, 12 }, { 16, 12 }, { 23, 12 }, { 24, 12 } }) do
      set_px(g, p[1] + hx, hy + p[2], "o")
    end
  elseif eyes == "closed_sad" then
    for _, p in ipairs({ { 14, 12 }, { 15, 12 }, { 24, 12 }, { 25, 12 } }) do
      set_px(g, p[1] + hx, hy + p[2], "o")
    end
  elseif eyes == "cross" then
    for _, p in ipairs({
      { 14, 12 }, { 15, 11 }, { 15, 13 }, { 16, 12 },
      { 23, 12 }, { 24, 11 }, { 24, 13 }, { 25, 12 },
    }) do set_px(g, p[1] + hx, hy + p[2], "o") end
  end
  set_px(g, 19 + hx, hy + 14, "o")
  set_px(g, 20 + hx, hy + 14, "o")
  if mouth == "closed" then
    set_px(g, 19 + hx, hy + 15, "c")
    set_px(g, 20 + hx, hy + 15, "c")
  elseif mouth == "open_bite" then
    set_px(g, 17 + hx, hy + 14, "o")
    set_px(g, 21 + hx, hy + 14, "o")
  elseif mouth == "bark" then
    set_px(g, 18 + hx, hy + 15, "o")
    set_px(g, 19 + hx, hy + 15, "e")
    set_px(g, 20 + hx, hy + 15, "e")
    set_px(g, 21 + hx, hy + 15, "o")
    set_px(g, 18 + hx, hy + 16, "o")
    set_px(g, 19 + hx, hy + 16, "o")
    set_px(g, 20 + hx, hy + 16, "o")
    set_px(g, 21 + hx, hy + 16, "o")
  elseif mouth == "chew" then
    set_px(g, 18 + hx, hy + 15, "F")
    set_px(g, 19 + hx, hy + 15, "c")
    set_px(g, 20 + hx, hy + 15, "o")
    set_px(g, 21 + hx, hy + 15, "c")
  end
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

-- Standing and running frames. The part order matters: the sword sits under
-- the head, and the buckler is painted last so it sits over the shoulder.
local function build(s)
  local g = blank()
  tail(g, 10 + (s.torso_dx or 0), 36 + s.torso_dy + s.tail_dy)
  legs(g, s.leg)
  torso(g, 13 + (s.torso_dx or 0), 34 + s.torso_dy, 14, 8, true)
  local sx = 7 + (s.sword_dx or 0)
  local sy = 27 + s.sword_dy
  local arm, sword = sword_shape(sx, sy)
  shape(g, arm)
  shape(g, sword)
  local hx = s.head_dx or 0
  local hy = 16 + s.head_dy
  shape(g, head_shape(hy, hx))
  face(g, hx, hy, s.eyes or "dot", s.mouth or "closed")
  shape(g, shield_shape(26 + (s.shield_dx or 0), 34 + s.shield_dy))
  return g
end

-- One generic pose for the four-frame action set. Same part order as `build`,
-- with an optional overlay for the bark ring and the eat crumbs.
local function build_pose(p)
  local g = blank()
  tail(g, 10 + (p.torso_dx or 0), 36 + (p.torso_dy or 0) + (p.tail_dy or 0))
  legs(g, p.leg or "idle")
  torso(g, 13 + (p.torso_dx or 0), 34 + (p.torso_dy or 0), 14, 8, true)
  local sx = 7 + (p.sword_dx or 0)
  local sy = 27 + (p.sword_dy or 0)
  local arm, sword = sword_shape(sx, sy)
  shape(g, arm)
  shape(g, sword)
  local hx = p.head_dx or 0
  local hy = 16 + (p.head_dy or 0)
  shape(g, head_shape(hy, hx))
  face(g, hx, hy, p.eyes or "dot", p.mouth or "closed")
  if p.overlay then p.overlay(g, hx, hy) end
  shape(g, shield_shape(26 + (p.torso_dx or 0) + (p.shield_dx or 0),
    34 + (p.torso_dy or 0) + (p.shield_dy or 0)))
  return g
end

-- The sword strike: wind-up, coiled peak, cleave, horizontal slash, thrust and
-- recovery. The blade is kept clear of the ear pair in every frame.
local function build_attack(phase)
  local g = blank()
  local head_dx, head_dy, torso_dx, torso_dy, leg_mode, shield_dx, shield_dy

  if phase == 1 then
    head_dx, head_dy = 0, 0
    torso_dx, torso_dy = 0, 0
    leg_mode, shield_dx, shield_dy = "brace", 1, 0
  elseif phase == 2 then
    head_dx, head_dy = -1, 1
    torso_dx, torso_dy = -1, 1
    leg_mode, shield_dx, shield_dy = "crouch", 1, 1
  elseif phase == 3 then
    head_dx, head_dy = 1, 1
    torso_dx, torso_dy = 1, 1
    leg_mode, shield_dx, shield_dy = "lunge", -2, 1
  elseif phase == 4 then
    head_dx, head_dy = 1, 0
    torso_dx, torso_dy = 1, 0
    leg_mode, shield_dx, shield_dy = "lunge", -3, 0
  elseif phase == 5 then
    head_dx, head_dy = 1, 0
    torso_dx, torso_dy = 1, 0
    leg_mode, shield_dx, shield_dy = "lunge", -2, 0
  else
    head_dx, head_dy = 0, 0
    torso_dx, torso_dy = 0, 0
    leg_mode, shield_dx, shield_dy = "brace", 0, 0
  end

  tail(g, 10 + torso_dx, 36 + torso_dy)
  legs(g, leg_mode)
  torso(g, 13 + torso_dx, 34 + torso_dy, 14, 8, true)
  shape(g, shield_shape(26 + torso_dx + shield_dx, 34 + torso_dy + shield_dy))
  local hx = head_dx
  local hy = 16 + head_dy
  shape(g, head_shape(hy, hx))
  face(g, hx, hy, "dot", "none")

  local arm, sword = {}, {}
  local function a(x, y, ch) put(arm, x, y, ch) end
  local function s(x, y, ch) put(sword, x, y, ch) end

  if phase == 1 then
    -- High ready: blade straight up in the free space above the left ear.
    local sx, sy = 6, 23
    a(sx + 4, sy + 9, "u") a(sx + 5, sy + 9, "U")
    a(sx + 3, sy + 8, "u") a(sx + 4, sy + 8, "U")
    a(sx + 2, sy + 7, "f") a(sx + 3, sy + 7, "F")
    a(sx + 1, sy + 6, "f") a(sx + 2, sy + 6, "F")
    a(sx, sy + 5, "e") a(sx + 1, sy + 5, "f") a(sx + 2, sy + 5, "F")
    a(sx, sy + 4, "e") a(sx + 1, sy + 4, "f") a(sx + 2, sy + 4, "F")
    s(sx + 1, sy + 6, "H")
    s(sx + 1, sy + 3, "b")
    s(sx - 1, sy + 2, "G") s(sx, sy + 2, "e") s(sx + 1, sy + 2, "G")
    s(sx + 2, sy + 2, "H") s(sx + 3, sy + 2, "H")
    for by = sy - 10, sy + 1 do
      s(sx, by, "e") s(sx + 1, by, "f") s(sx + 2, by, "F")
    end
    s(sx + 1, sy - 11, "e")
  elseif phase == 2 then
    -- Coiled overhead: the blade draws back into the top-left corner.
    local sx, sy = 5, 22
    a(sx + 5, sy + 10, "u") a(sx + 6, sy + 10, "U")
    a(sx + 4, sy + 9, "u") a(sx + 5, sy + 9, "U")
    a(sx + 3, sy + 8, "f") a(sx + 4, sy + 8, "F")
    a(sx + 2, sy + 7, "f") a(sx + 3, sy + 7, "F")
    a(sx + 1, sy + 6, "e") a(sx + 2, sy + 6, "f") a(sx + 3, sy + 6, "F")
    a(sx + 1, sy + 5, "e") a(sx + 2, sy + 5, "f") a(sx + 3, sy + 5, "F")
    s(sx + 2, sy + 7, "H")
    s(sx + 2, sy + 4, "b")
    s(sx, sy + 3, "G") s(sx + 1, sy + 3, "e") s(sx + 2, sy + 3, "G")
    s(sx + 3, sy + 3, "H") s(sx + 4, sy + 3, "H")
    for i = 0, 14 do
      local by = sy - 12 + i
      local bx = sx + ((i < 6) and 0 or 1)
      s(bx, by, "e") s(bx + 1, by, "f") s(bx + 2, by, "F")
    end
    s(sx + 1, sy - 13, "e")
  elseif phase == 3 then
    -- Diagonal cleave: the paw drives forward-right, the blade sweeps up.
    for y = 36, 37 do
      for x = 15, 20 do a(x, y, (x == 15) and "u" or "U") end
    end
    a(21, 35, "e") a(22, 35, "f") a(23, 35, "f")
    a(21, 36, "f") a(22, 36, "f") a(23, 36, "F")
    a(21, 37, "F") a(22, 37, "F") a(23, 37, "c")
    s(20, 37, "H")
    s(24, 34, "G") s(25, 34, "e") s(24, 35, "G") s(25, 35, "H") s(26, 36, "H")
    for step = 0, 8 do
      local bx, by = 25 + step, 33 - step
      s(bx, by - 1, "e") s(bx, by, "f") s(bx + 1, by, "F")
    end
    s(34, 24, "e")
    set_px(g, 33, 21, "e") set_px(g, 34, 22, "e")
    set_px(g, 35, 23, "f") set_px(g, 36, 24, "f")
  elseif phase == 4 then
    -- Horizontal slash: the blade lies level at chest height.
    for y = 35, 36 do
      for x = 15, 20 do a(x, y, (x == 15) and "u" or "U") end
    end
    a(21, 34, "e") a(22, 34, "f") a(23, 34, "f")
    a(21, 35, "f") a(22, 35, "f") a(23, 35, "F")
    a(21, 36, "F") a(22, 36, "F") a(23, 36, "c")
    s(20, 35, "H")
    s(24, 35, "b")
    s(25, 33, "G") s(25, 34, "e") s(25, 35, "G") s(25, 36, "H") s(25, 37, "H")
    for bx = 26, 34 do
      s(bx, 34, "e") s(bx, 35, "f") s(bx, 36, "F")
    end
    s(35, 35, "e")
    set_px(g, 33, 29, "e") set_px(g, 34, 30, "e")
    set_px(g, 35, 31, "f") set_px(g, 36, 32, "f")
    set_px(g, 32, 31, "f") set_px(g, 33, 32, "F")
  elseif phase == 5 then
    -- Low thrust: the lunge holds while the blade angles down at full reach.
    for y = 35, 36 do
      for x = 15, 20 do a(x, y, (x == 15) and "u" or "U") end
    end
    a(21, 35, "e") a(22, 35, "f") a(23, 35, "f")
    a(21, 36, "f") a(22, 36, "f") a(23, 36, "F")
    a(21, 37, "F") a(22, 37, "F") a(23, 37, "c")
    s(20, 35, "H")
    s(24, 34, "G") s(24, 35, "e") s(24, 36, "G") s(24, 37, "H") s(24, 38, "H")
    for bx = 25, 35 do
      local by = 35 + math.floor((bx - 25) / 4)
      s(bx, by, "e") s(bx, by + 1, "f") s(bx, by + 2, "F")
    end
    s(36, 38, "e")
  else
    -- Recovery and the idle guard: the sword returns to its rest position.
    local arm2, sword2 = sword_shape(7, 27)
    arm = arm2
    sword = sword2
  end

  shape(g, arm)
  shape(g, sword)
  return g
end

-- The knock-out: a six-frame collapse. The sword and buckler leave the paws
-- and land on the ground; the last frame holds while the stars orbit.
local function build_ko(phase)
  local g = blank()
  local tail_x, tail_y, leg_mode, tx0, ty0, hy, hx

  if phase == 1 then
    tail_x, tail_y = 10, 36
    leg_mode, tx0, ty0 = "ko0", 12, 34
    hy, hx = 16, -1
  elseif phase == 2 then
    tail_x, tail_y = 9, 37
    leg_mode, tx0, ty0 = "ko1", 11, 35
    hy, hx = 18, -1
  elseif phase == 3 then
    tail_x, tail_y = 7, 40
    leg_mode, tx0, ty0 = "ko2", 10, 38
    hy, hx = 22, -2
  elseif phase == 4 then
    tail_x, tail_y = 5, 42
    leg_mode, tx0, ty0 = "ko3", 9, 40
    hy, hx = 26, -3
  elseif phase == 5 then
    tail_x, tail_y = 4, 43
    leg_mode, tx0, ty0 = "ko4", 8, 41
    hy, hx = 29, -4
  else
    tail_x, tail_y = 4, 43
    leg_mode, tx0, ty0 = "ko4", 8, 40
    hy, hx = 29, -4
  end

  tail(g, tail_x, tail_y)
  legs(g, leg_mode)
  torso(g, tx0, ty0, 13, 7, false)
  shape(g, head_shape(hy, hx))
  face(g, hx, hy, "closed", "none")

  local sword, shield = {}, {}
  local shx, shy
  local function s(x, y, ch) put(sword, x, y, ch) end
  if phase == 1 then
    for by = 17, 26 do s(3, by, (by < 22) and "e" or "f") end
    s(2, 27, "G") s(3, 27, "G") s(4, 27, "H")
    shx, shy = 27, 34
  elseif phase == 2 then
    for by = 25, 32 do s(2, by, "f") end
    s(1, 33, "G") s(2, 33, "G")
    shx, shy = 29, 38
  elseif phase == 3 then
    for by = 40, 43 do s(3, by, "f") end
    s(2, 44, "G") s(3, 44, "G")
    shx, shy = 28, 42
  elseif phase == 4 then
    for bx = 2, 9 do s(bx, 45, "f") end
    s(2, 44, "G") s(2, 46, "H")
    shx, shy = 31, 42
  else
    for bx = 1, 8 do s(bx, 45, (bx > 5) and "F" or "f") end
    s(1, 44, "G") s(1, 46, "H")
    shx, shy = 30, 42
  end
  shape(g, sword)
  shape(g, shield_shape(shx, shy))
  return g
end

-- Frames 1-4 idle at 4 fps: one-pixel breathing, ears and eyes still. Frame 4
-- lifts the tail only, so it no longer repeats frame 1 byte for byte (TD-005).
local IDLE = {
  { head_dy = 0, torso_dy = 0, sword_dy = 0, shield_dy = 0, leg = "idle", tail_dy = 0 },
  { head_dy = 0, torso_dy = 1, sword_dy = 1, shield_dy = 1, leg = "idle", tail_dy = 0 },
  { head_dy = 0, torso_dy = 1, sword_dy = 1, shield_dy = 1, leg = "idle", tail_dy = 1 },
  { head_dy = 0, torso_dy = 0, sword_dy = 0, shield_dy = 0, leg = "idle", tail_dy = 1 },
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

-- Hurt: the blow knocks him back and down, eyes crossed, then settles.
local HURT = {
  { head_dx = -2, head_dy = -1, torso_dx = -1, torso_dy = 0, sword_dy = 0, shield_dx = -1, leg = "hurt", mouth = "closed", eyes = "cross" },
  { head_dx = -3, head_dy = -2, torso_dx = -2, torso_dy = -1, sword_dx = 1, shield_dx = -2, leg = "hurt", mouth = "closed", eyes = "cross" },
  { head_dx = -1, head_dy = 0, torso_dx = -1, torso_dy = 0, sword_dy = 0, shield_dx = -1, leg = "hurt", mouth = "closed", eyes = "closed_sad" },
  { head_dx = 0, head_dy = 0, torso_dx = 0, torso_dy = 0, sword_dy = 0, shield_dx = 0, leg = "idle", mouth = "closed", eyes = "dot" },
}

-- Bark: head up, jaw wide, a three-pixel sonic ring leaving the mouth.
local BARK = {
  { head_dx = -1, head_dy = 0, torso_dx = 0, torso_dy = 0, sword_dx = -1, shield_dx = 0, leg = "idle", mouth = "closed", eyes = "dot" },
  { head_dx = 1, head_dy = -1, torso_dx = 0, torso_dy = -1, sword_dx = 0, shield_dx = 1, leg = "forward", mouth = "bark", eyes = "dot",
    overlay = function(g, hx, hy)
      set_px(g, 24 + hx, hy + 14, "e")
      set_px(g, 25 + hx, hy + 15, "f")
      set_px(g, 26 + hx, hy + 14, "e")
    end },
  { head_dx = 2, head_dy = -1, torso_dx = 1, torso_dy = -1, sword_dx = 0, shield_dx = 1, leg = "forward", mouth = "bark", eyes = "dot",
    overlay = function(g, hx, hy)
      set_px(g, 24 + hx, hy + 15, "e")
      set_px(g, 25 + hx, hy + 14, "f")
      set_px(g, 26 + hx, hy + 15, "e")
    end },
  { head_dx = 0, head_dy = 0, torso_dx = 0, torso_dy = 0, sword_dx = 0, shield_dx = 0, leg = "idle", mouth = "closed", eyes = "dot" },
}

-- Eat: the head drops to the berry and two gold crumbs fall away.
local EAT = {
  { head_dx = 0, head_dy = 1, torso_dx = 0, torso_dy = 0, sword_dx = 0, shield_dx = 0, leg = "idle", mouth = "closed", eyes = "dot" },
  { head_dx = 1, head_dy = 2, torso_dx = 0, torso_dy = 0, sword_dx = 0, shield_dx = 0, leg = "idle", mouth = "chew", eyes = "closed_sad" },
  { head_dx = 1, head_dy = 3, torso_dx = 0, torso_dy = 0, sword_dx = -1, shield_dx = -1, leg = "idle", mouth = "chew", eyes = "closed_sad",
    overlay = function(g, hx, hy)
      set_px(g, 23 + hx, hy + 16, "G")
      set_px(g, 24 + hx, hy + 17, "H")
      set_px(g, 21 + hx, hy + 18, "H")
    end },
  { head_dx = 0, head_dy = 1, torso_dx = 0, torso_dy = 0, sword_dx = 0, shield_dx = 0, leg = "idle", mouth = "closed", eyes = "dot" },
}

-- Sequence order fixes the global frame ranges. Never insert before `ko`.
local SEQUENCES = {
  { name = "idle", count = 4, build = function(i) return build(IDLE[i]) end },
  { name = "run", count = 6, build = function(i) return build(RUN[i]) end },
  { name = "attack", count = 6, build = build_attack },
  { name = "hurt", count = 4, build = function(i) return build_pose(HURT[i]) end },
  { name = "bark", count = 4, build = function(i) return build_pose(BARK[i]) end },
  { name = "eat", count = 4, build = function(i) return build_pose(EAT[i]) end },
  { name = "ko", count = 6, build = build_ko },
}

local FRAMES = {}
for _, seq in ipairs(SEQUENCES) do
  for i = 1, seq.count do FRAMES[#FRAMES + 1] = { build = seq.build, i = i } end
end
assert(#FRAMES == 34, "dog frame count changed: " .. #FRAMES)

local function draw(img, f)
  local g = FRAMES[f].build(FRAMES[f].i)
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local c = K[g[y][x]]
      if c then img:drawPixel(x, y, c) end
    end
  end
end

local spr = L.sprite(40, 48, out, "dog")
L.frames(spr, #FRAMES, draw)
local first = 1
for index, seq in ipairs(SEQUENCES) do
  L.tag(spr, index, seq.name, first, first + seq.count - 1)
  first = first + seq.count
end
L.save(spr)
assert(#spr.frames == 34, "dog: expected 34 frames, got " .. #spr.frames)
assert(#spr.tags == 7, "dog: expected 7 tags, got " .. #spr.tags)
