#!/usr/bin/env python3
"""Generates the lantern game's defenses into assets/lantern/towers/.

    python3 tools/lantern/make_towers.py        (needs numpy and Pillow)

Same rules as make_art.py: 1 art pixel = 1 render pixel at 960x540, light from
the upper left, three flat tones, an ink outline. Every picture is 88x120 and
stands on (44, 110). Each level changes the outline, not only the trim, because
an unlit defense is seen as a silhouette.

  <type>_<level>_<0-3>   the loop at rest
  <type>_<level>_shoot_* just after a shot
  <type>_<level>_cold    a light that has been put out
  mirror_<level>_on      a mirror with Pip's light in it
"""
import math

from make_art import (Art, BLUE, BROWN, CREAM, CREAM2, CREAM3, DARK, EMBER, GOLD, INK, ORANGE,
                      RED, c)

W, H = 88, 120
CX, GY = 44, 110
STONE = (c("424958"), c("76829a"), c("b4becb"))
IRON = (c("33334a"), c("5d6678"), c("98a4b8"))
GILT = (c("a8692c"), GOLD, c("ffe9a8"))
VINE = (c("1f4a3c"), c("3f8a4e"), c("9bd46a"))
ROSE = (c("9c2f52"), c("e0557a"), c("ffa9b4"))
WHITE = c("fff6e0")


class Pic(Art):
    def __init__(self):
        super().__init__(W, H)

    def rect(self, x, y, w, h, col):
        super().rect(x, y, int(round(w)), int(round(h)), col)


def beam(a, x0, y0, x1, y1, w=5, tones=BROWN):
    """A round timber, lit along its left edge."""
    a.line(x0, y0, x1, y1, tones[1], w)
    a.line(x0 - w // 2, y0, x1 - w // 2, y1, tones[2])
    a.line(x0 + w // 2, y0, x1 + w // 2, y1, tones[0])


def plank(a, x, y, w, h, tones=BROWN):
    a.rect(x, y, w, h, tones[1])
    a.rect(x, y, w, 1, tones[2])
    a.rect(x, y + h - 1, w, 1, tones[0])


def over(a, *parts):
    """Outlines each part on its own, so parts read apart where they overlap."""
    for p in parts:
        a.paste(p.outline(), 0, 0)
    return a


def new():
    return Pic()


def stones(a, y, half, n, r=5):
    for i in range(n):
        x = CX - half + 2 * half * i / (n - 1)
        a.blob(x, y + (1 if i % 2 else 0), r, r * .8, STONE)


def crest(a, x, y):
    """Sir Rowan's shield: blue with a gold cross."""
    a.rect(x - 6, y - 7, 13, 9, BLUE[1])
    for k in range(6):
        a.rect(x - 6 + k, y + 2 + k, 13 - 2 * k, 1, BLUE[1])
    a.rect(x - 6, y - 7, 3, 9, BLUE[2])
    a.rect(x - 1, y - 6, 3, 12, GOLD)
    a.rect(x - 4, y - 3, 9, 3, GOLD)


# --------------------------------------------------------------------------
# Arrow: a lookout with a mounted bow. Post, then platform, then roofed tower.
# --------------------------------------------------------------------------
def bow(a, x, y, size, draw, trim, bolt=True):
    """`draw` runs from 0, string at rest, to 1, string pulled back."""
    pts = []
    for i in range(25):
        t = i / 24 * 2 - 1
        pts.append((x + 7 - 11 * t * t - 3 * draw * t * t, y + t * size * (1 - .08 * draw)))
    limb = new()
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        limb.line(ax, ay, bx, by, BROWN[2] if ay < y else BROWN[1], 3)
    for tip in (pts[0], pts[-1]):
        limb.rect(tip[0] - 1, tip[1] - 1, 4, 3, trim)
    limb.rect(x + 5, y - 4, 4, 9, trim)
    stock = new()
    plank(stock, x - 20, y - 1, 28, 5)
    stock.rect(x - 20, y + 3, 6, 4, BROWN[0])
    over(a, stock, limb)
    nock = (x - 3 - 13 * draw, y - 1)
    a.line(pts[0][0], pts[0][1], nock[0], nock[1], WHITE)
    a.line(pts[-1][0], pts[-1][1], nock[0], nock[1], WHITE)
    if bolt:
        b = new()
        b.rect(nock[0], y - 2, 26, 2, CREAM)
        b.rect(nock[0], y - 4, 5, 2, RED); b.rect(nock[0], y, 5, 1, RED)
        b.poly([(nock[0] + 25, y - 5), (nock[0] + 33, y - 1), (nock[0] + 25, y + 3)], STONE[2])
        over(a, b)


def pennant(a, x, y, f, long=15):
    a.rect(x, y, 2, 16, BROWN[1])
    for k in range(long):
        dy = round(math.sin(f / 4 * math.tau - k * .55) * 1.6 * k / long)
        hh = max(1, round(8 * (1 - k / long)))
        a.rect(x - 1 - k, y + 1 + (8 - hh) // 2 + dy, 1, hh, RED if k % 6 < 4 else c("ff8a7a"))


def arrow(lv, f=0, draw=1.0, bolt=True):
    a = new()
    top = (68, 64, 66)[lv - 1]
    half = (15, 19, 20)[lv - 1]
    back, front = new(), new()
    if lv == 1:
        beam(front, CX, top, CX, GY - 3, 7)
        beam(front, CX - 1, top + 22, CX - 12, GY - 2, 4)
        beam(front, CX + 1, top + 22, CX + 12, GY - 2, 4, DARK)
        front.rect(CX - 4, top + 17, 9, 4, CREAM3); front.rect(CX - 4, top + 19, 9, 1, c("8f6a42"))
    else:
        beam(back, CX - half + 9, top, CX - half + 7, GY - 8, 4, DARK)
        beam(back, CX + half - 9, top, CX + half - 7, GY - 8, 4, DARK)
        back.line(CX - half + 4, GY - 14, CX + half - 4, top + 12, DARK[1], 3)
        back.line(CX + half - 4, GY - 14, CX - half + 4, top + 12, BROWN[1], 3)
        beam(front, CX - half + 4, top, CX - half, GY - 3, 5)
        beam(front, CX + half - 4, top, CX + half, GY - 3, 5)
        for s in (-1, 1):
            front.blob(CX + s * half, GY - 3, 6, 4, STONE)
    deck = new()
    plank(deck, CX - half - 2, top, half * 2 + 5, 5)
    for x in range(CX - half + 4, CX + half, 8):
        deck.rect(x, top + 1, 1, 3, BROWN[0])
    if lv >= 2:
        # Sir Rowan's colours hang from the platform
        for x in range(-half, half + 1):
            drop = 9 + (3 if (x + half) % 10 in (4, 5, 6) else 1 if (x + half) % 10 in (3, 7) else 0)
            deck.rect(CX + x, top + 5, 1, drop, BLUE[2] if x < -half + 5 else BLUE[1])
        deck.rect(CX - half, top + 5, half * 2 + 1, 2, GOLD)
    roof = new()
    if lv == 3:
        for s in (-1, 1):
            beam(roof, CX + s * (half - 2), top - 34, CX + s * (half - 2), top - 1, 3, BROWN)
    over(a, back, front, deck)
    if lv >= 2:
        s = new(); crest(s, CX, top + 13); over(a, s)
    if lv == 3:
        over(a, roof)
    y = top - (13 if lv < 3 else 15)
    mount = new(); mount.rect(CX - 3, y + 3, 7, top - y - 3, IRON[1]); mount.rect(CX - 3, y + 3, 2, top - y - 3, IRON[2])
    over(a, mount)
    bow(a, CX + 4, y, (13, 14, 14)[lv - 1], draw, (STONE[2], STONE[2], GOLD)[lv - 1], bolt)
    if lv == 1:
        # A strip of red cloth tied to the platform
        rag = new()
        for k in range(12):
            rag.rect(CX - 14 + round(math.sin(f / 4 * math.tau + k * .5) * k / 11), top + 5 + k, 6 - k // 4, 1, RED if k % 5 else c("ff8a7a"))
        over(a, rag)
    elif lv == 2:
        flag = new(); pennant(flag, CX - half, top - 25, f, 13); flag.rect(CX - half, top - 10, 2, 10, BROWN[1]); over(a, flag)
    else:
        r = new()
        ry = top - 32
        for k in range(19):
            hw = 2 + (half + 4) * (k / 18) ** 1.25
            for x in range(int(-hw), int(hw) + 1):
                band = int((x / hw + 1) * 3.49)
                col = (BLUE[1], CREAM)[band % 2]
                if x > hw * .45:
                    col = (BLUE[0], CREAM3)[band % 2]
                r.put(CX + x, ry - 18 + k, col)
        r.rect(CX - half - 4, ry, half * 2 + 9, 3, GOLD); r.rect(CX - half - 4, ry + 2, half * 2 + 9, 1, GILT[0])
        flag = new(); pennant(flag, CX, ry - 28, f, 14)
        over(a, flag, r)
    return a


# --------------------------------------------------------------------------
# Brazier: a pot on sticks, then an iron bowl on stone, then a crowned altar.
# --------------------------------------------------------------------------
BOWL_Y = (70, 66, 64)


def flame(a, x, y, w, h, f, flare=0):
    ph = f / 4 * math.tau
    h += (0, 3, -1, 2)[f % 4] + flare
    for col, kw, kh in ((RED, 1, 1), (ORANGE, .8, .8), (GOLD, .56, .56), (c("fff3c4"), .3, .3)):
        n = int(h * kh)
        for k in range(n):
            t = k / n
            hw = w * kw * min(1, .72 + t * 1.6) * (1 - t) ** .75
            xo = math.sin(t * 4.2 + ph) * 3.4 * t
            a.rect(x + xo - hw, y - k, max(1, int(hw * 2) + 1), 1, col)
    # tongues that have broken free
    for s, d in ((-1, 0), (1, 2)):
        up = (f + d) % 4
        a.rect(x + s * (w * .7 + up), y - h * .55 - up * 4, 2, 3 - up // 2, ORANGE)


def bowl(a, y, half, depth, tones, rim):
    for k in range(depth):
        hw = half * math.sqrt(max(0, 1 - (k / depth) ** 2 * .8))
        a.rect(CX - hw, y + k, hw * 2 + 1, 1, tones[1])
        a.rect(CX - hw, y + k, hw * .4, 1, tones[2])
        a.rect(CX + hw * .5, y + k, hw * .5 + 1, 1, tones[0])
    a.rect(CX - half - 2, y - 2, half * 2 + 5, 3, rim[1]); a.rect(CX - half - 2, y - 2, half * 2 + 5, 1, rim[2])


def brazier(lv, f=0, flare=0, cold=False):
    a = new()
    y = BOWL_Y[lv - 1]
    half = (12, 15, 17)[lv - 1]
    base = new()
    if lv == 1:
        beam(base, CX + 1, y + 8, CX + 1, GY - 7, 4, DARK)
        beam(base, CX - 7, y + 6, CX - 14, GY - 2, 4)
        beam(base, CX + 7, y + 6, CX + 14, GY - 2, 4)
        base.rect(CX - 11, y + 22, 23, 3, CREAM3); base.rect(CX - 11, y + 24, 23, 1, c("8f6a42"))
        over(a, base)
    else:
        w = (8, 10)[lv - 2]
        rows = 4
        for r in range(rows):
            yy = y + 8 + r * 8
            ww = w + (r == rows - 1) * 2
            base.rect(CX - ww, yy, ww * 2 + 1, 8, STONE[1])
            base.rect(CX - ww, yy, ww * 2 + 1, 1, STONE[2]); base.rect(CX - ww, yy, 3, 8, STONE[2])
            base.rect(CX + ww - 3, yy, 4, 8, STONE[0]); base.rect(CX - ww, yy + 7, ww * 2 + 1, 1, STONE[0])
            base.rect(CX + (-3 if r % 2 else 3), yy, 1, 8, STONE[0])
        over(a, base)
        foot = new()
        stones(foot, GY - 3, w + 6, 5, 6)
        foot.rect(CX - w - 3, GY - 5, 5, 2, c("6d8f55")); foot.rect(CX + 5, GY - 2, 6, 2, c("6d8f55"))
        over(a, foot)
    fire = new()
    if cold:
        for i in range(5):
            fire.blob(CX - half + 4 + i * (half * 2 - 8) / 4, y - 4 - (i % 2) * 2, 5, 4, (INK, c("33334a"), c("56567a")))
        for k in range(16):
            fire.rect(CX + math.sin(k * .5) * 3, y - 14 - k, 2, 1, c("8d8fb8"))
        a.paste(fire, 0, 0)
    else:
        flame(fire, CX, y - 1, half - 1, (22, 27, 32)[lv - 1], f, flare)
        a.paste(fire.outline(c("7a2436")), 0, 0)
    b = new()
    bowl(b, y, half, (11, 12, 13)[lv - 1], (BROWN[0], c("9a5a3c"), c("c98058")) if lv == 1 else IRON,
         (CREAM3, CREAM2, WHITE) if lv == 1 else GILT if lv == 3 else (IRON[1], IRON[2], c("dfe6f0")))
    if lv >= 2:
        for x in (-1, 0, 1) if lv == 2 else (-2, -1, 0, 1, 2):
            px = CX + x * (half * (.95 if lv == 2 else .5))
            b.poly([(px - 3, y - 2), (px, y - (8 if lv == 2 else 10)), (px + 3, y - 2)], IRON[2] if lv == 2 else GOLD)
    over(a, b)
    if lv == 1:
        a.rect(CX - 6, y + 4, 13, 1, CREAM3)
    elif lv == 2:
        for x in (-8, 0, 8):
            a.rect(CX + x - 1, y + 4, 3, 3, ORANGE if not cold else IRON[0])
    else:
        # A golden hound's face. Its eyes go out with the fire.
        d = new()
        for s in (-1, 1):
            d.poly([(CX + s * 3, y + 8), (CX + s * 11, y + 3), (CX + s * 9, y + 14)], GILT[1] if s < 0 else GILT[0])
        d.blob(CX, y + 11, 8, 6, GILT)
        d.blob(CX, y + 17, 4, 5, GILT)
        d.outline()
        for s in (-1, 1):
            d.rect(CX + s * 4 - 1, y + 10, 3, 3, INK)
            d.rect(CX + s * 4, y + 11, 1, 1, RED if not cold else INK)
        d.rect(CX - 2, y + 18, 5, 2, INK); d.rect(CX, y + 20, 1, 2, INK)
        a.paste(d, 0, 0)
    return a


# --------------------------------------------------------------------------
# Bramble: a living briar. A tangle, then a thicket, then a rose with a crown.
# --------------------------------------------------------------------------
def cane(pts, w):
    """A thorny stem along a curve through three points."""
    a = new()
    (x0, y0), (x1, y1), (x2, y2) = pts
    path = []
    n = 26
    for i in range(n + 1):
        t = i / n
        path.append(((1 - t) ** 2 * x0 + 2 * t * (1 - t) * x1 + t * t * x2,
                     (1 - t) ** 2 * y0 + 2 * t * (1 - t) * y1 + t * t * y2))
    for i, (x, y) in enumerate(path):
        r = max(1.2, w * (1 - i / n * .65))
        a.rect(x - r / 2, y - r / 2, max(2, round(r)), max(2, round(r)), VINE[1])
    for i, (x, y) in enumerate(path[:-2]):
        r = w * (1 - i / n * .65)
        a.put(x - r / 2, y - r / 2, VINE[2])
        if r > 3:
            a.put(x + r / 2, y + r / 2, VINE[0])
    for i in range(4, n - 1, 5):
        (x, y), (nx, ny) = path[i], path[i + 1]
        d = math.hypot(nx - x, ny - y) or 1
        s = 1 if i % 2 else -1
        tx, ty = -(ny - y) / d * s, (nx - x) / d * s
        a.line(x + tx * w * .4, y + ty * w * .4, x + tx * (w * .5 + 3), y + ty * (w * .5 + 3), CREAM)
    return a


def leaf(a, x, y, s):
    a.blob(x + s * 3, y, 5, 3, VINE); a.line(x, y, x + s * 6, y - 1, VINE[0])


def rose(a, x, y, r):
    a.blob(x, y, r, r * .9, ROSE)
    if r >= 5:
        for k in range(14):
            t = k / 14 * 4.6
            a.put(x + math.cos(t) * r * (.12 + t * .11), y + math.sin(t) * r * (.12 + t * .1), ROSE[0])
    a.rect(x - 1, y - 1, 2, 2, GOLD)


def bramble(lv, f=0, lash=0.0):
    a = new()
    ph = f / 4 * math.tau
    g = GY - 5
    # base x, tip x, height, thickness; tips curl back down like real briars
    sets = {
        1: [(-7, -23, 21, 5), (6, 23, 24, 5), (0, -9, 30, 5), (3, 11, 25, 4)],
        2: [(-11, -30, 26, 5), (11, 31, 28, 5), (-6, -20, 40, 6), (6, 20, 42, 6), (0, -4, 34, 5)],
        3: [(-13, -36, 30, 6), (13, 36, 32, 6), (-9, -29, 48, 6), (9, 29, 50, 6), (-4, -15, 38, 5), (4, 15, 38, 5)],
    }[lv]
    for i, (bx, tx, hh, w) in enumerate(sets):
        sway = math.sin(ph + i * 1.9) * 1.8
        s = 1 if tx > 0 else -1
        out = tx + sway + s * lash * 7
        a.paste(cane([(CX + bx, g), (CX + bx * .6 + tx * .3 + sway, g - hh * 1.55 * (1 - .25 * lash)),
                      (CX + out, g - hh * (.55 - .4 * lash))], w).outline(), 0, 0)
    if lv == 3:
        stem = cane([(CX, g), (CX - 3, g - 25), (CX, g - 44)], 6); a.paste(stem.outline(), 0, 0)
    mound = new()
    half = (15, 20, 24)[lv - 1]
    for i in range(5):
        mound.blob(CX - half + i * half / 2, g + (2, 0, 3, 0, 2)[i], half * .36, 6, VINE)
    for i in range(lv + 2):
        leaf(mound, CX - half + 5 + i * (half * 2 - 10) / (lv + 1), g - 3 - (i % 2) * 3, 1 if i % 2 else -1)
    over(a, mound)
    buds = {1: [(-9, -9, 4)], 2: [(-13, -9, 5), (11, -13, 5), (1, -5, 4)],
            3: [(-17, -8, 5), (15, -10, 5), (-2, -4, 4)]}[lv]
    for x, y, r in buds:
        b = new(); rose(b, CX + x, g + y, r); over(a, b)
    if lv == 3:
        hy = g - 48 + round(math.sin(ph))
        for k in (0, 3, 1, 4, 2):
            t = k / 5 * math.tau - math.pi / 2
            petal = new(); petal.blob(CX + math.cos(t) * 9, hy + math.sin(t) * 7, 7, 6, ROSE)
            a.paste(petal.outline(c("5e1a36")), 0, 0)
        for r, tones in ((8, ROSE), (5, (ROSE[1], ROSE[2], c("ffd0d0")))):
            heart = new(); heart.blob(CX, hy, r, r * .85, tones); a.paste(heart.outline(c("5e1a36")), 0, 0)
        a.rect(CX - 2, hy - 1, 4, 3, GOLD); a.rect(CX - 1, hy - 1, 2, 1, GILT[2])
    return a


# --------------------------------------------------------------------------
# Lamp post: a crook with one lantern, then a pair, then a chandelier.
# --------------------------------------------------------------------------
def lamp(a, x, y, w, h, cold, f, trim=IRON):
    """A lantern hanging from (x, y)."""
    l = new()
    l.rect(x, y, 1, 4, IRON[2])
    l.rect(x - w // 2 + 2, y + 3, w - 3, 2, trim[1]); l.rect(x - w // 2, y + 5, w + 1, 2, trim[2])
    glass = (c("33334a"), c("56567a")) if cold else (GOLD, WHITE)
    l.rect(x - w // 2 + 1, y + 7, w - 1, h, glass[0])
    if cold:
        l.line(x - w // 2 + 2, y + 9, x, y + 7, glass[1])
    else:
        s = (0, 1, 0, -1)[f % 4]
        l.rect(x - w // 2 + 3, y + 9 - max(0, s), max(1, w - 5), h - 3 + max(0, s), EMBER)
        l.rect(x - 1, y + 10 + min(0, s), 3, h - 4, glass[1])
    l.rect(x - w // 2, y + 7, 1, h, trim[1]); l.rect(x + w // 2, y + 7, 1, h, trim[0])
    l.rect(x - w // 2, y + 7 + h, w + 1, 2, trim[1])
    over(a, l)


def lantern(lv, f=0, cold=False):
    a = new()
    sway = (0, 1, 0, -1)[f % 4] if not cold else 0
    top = (42, 36, 34)[lv - 1]
    post = new()
    if lv == 1:
        # A crooked branch, cut and planted
        beam(post, CX - 7, GY - 3, CX - 4, top + 26, 5)
        beam(post, CX - 4, top + 26, CX - 6, top + 6, 5)
        for i in range(17):
            t = i / 16 * math.pi * .95
            post.rect(CX + 2 - math.cos(t) * 8 - 2, top + 6 - math.sin(t) * 8 - 2, 4, 4, BROWN[2] if i < 8 else BROWN[1])
        post.line(CX - 5, top + 30, CX - 14, top + 22, BROWN[1], 3)
        foot = new()
        for x, r in ((-14, 5), (-1, 5), (-8, 6)):
            foot.blob(CX + x, GY - 2, r, r * .7, STONE)
        cloth = new(); cloth.rect(CX - 8, top + 34, 8, 4, RED); cloth.poly([(CX - 8, top + 37), (CX - 13, top + 47 + sway), (CX - 5, top + 38)], RED)
        over(a, post, cloth, foot)
        lamp(a, CX + 9 + sway, top + 7, 13, 10, cold, f)
    else:
        w = 5 if lv == 2 else 7
        beam(post, CX, top, CX, GY - 6, w, BROWN if lv == 2 else IRON)
        base = new()
        base.rect(CX - 8, GY - 9, 17, 4, STONE[2]); base.rect(CX - 11, GY - 5, 23, 6, STONE[1])
        base.rect(CX - 11, GY - 5, 23, 1, STONE[2]); base.rect(CX + 6, GY - 5, 6, 6, STONE[0])
        arm = new()
        reach = 17 if lv == 2 else 21
        if lv == 2:
            plank(arm, CX - reach - 2, top + 4, reach * 2 + 5, 5)
            for s in (-1, 1):
                arm.line(CX + s * 2, top + 22, CX + s * 11, top + 9, BROWN[0], 3)
            arm.rect(CX - 3, top - 3, 7, 5, IRON[1]); arm.rect(CX - 3, top - 3, 7, 1, IRON[2])
        else:
            for s in (-1, 1):
                for i in range(23):
                    t = i / 22
                    arm.rect(CX + s * reach * t - 1, top + 12 - math.sin(t * math.pi) * 9 - 5 * t, 3, 3, GILT[2] if s < 0 else GILT[1])
        over(a, post, arm, base)
        if lv == 2:
            b = new()
            b.rect(CX - 5, top + 32, 11, 17, BLUE[1]); b.rect(CX - 5, top + 32, 3, 17, BLUE[2])
            b.poly([(CX - 5, top + 49), (CX, top + 54), (CX + 5, top + 49)], BLUE[1])
            b.rect(CX - 5, top + 32, 11, 2, GOLD); b.rect(CX - 1, top + 37, 3, 9, GOLD); b.rect(CX - 3, top + 39, 7, 3, GOLD)
            over(a, b)
            lamp(a, CX - reach + sway, top + 9, 11, 9, cold, f)
            lamp(a, CX + reach + sway, top + 9, 11, 9, cold, f + 2)
        else:
            for yy in (top + 26, top + 48):
                g = new(); g.rect(CX - 5, yy, 11, 4, GOLD); g.rect(CX - 5, yy, 11, 1, GILT[2]); over(a, g)
            s = new(); crest(s, CX, top + 39); over(a, s)
            lamp(a, CX - reach + sway, top + 9, 11, 9, cold, f, GILT)
            lamp(a, CX + reach + sway, top + 9, 11, 9, cold, f + 2, GILT)
            # The great lamp on top, with a crown for a lid
            t = new()
            t.rect(CX - 7, top - 10, 15, 14, GOLD if not cold else c("33334a"))
            if not cold:
                t.rect(CX - 5, top - 8, 11, 11, EMBER); t.rect(CX - 2, top - 6 - (f % 2), 5, 9 + (f % 2), WHITE)
            for x in (-8, -3, 3, 7):
                t.rect(CX + x, top - 10, 1, 14, GILT[0])
            t.rect(CX - 9, top + 3, 19, 3, GILT[1]); t.rect(CX - 9, top + 5, 19, 1, GILT[0])
            t.rect(CX - 9, top - 13, 19, 3, GILT[1]); t.rect(CX - 9, top - 13, 19, 1, GILT[2])
            for x in (-7, 0, 7):
                t.poly([(CX + x - 3, top - 13), (CX + x, top - 19 - (x == 0) * 3), (CX + x + 3, top - 13)], GOLD)
            t.rect(CX - 1, top - 16, 3, 3, RED)
            over(a, t)
    return a


# --------------------------------------------------------------------------
# Mirror: Pip's light goes in, a beam comes out. Polished tin, then steel, then gold.
# --------------------------------------------------------------------------
GLASS = (c("7fa6c9"), c("bfe0ee"), c("f3fdff"))
GLOW = (GOLD, EMBER, WHITE)


def glass(a, x, y, rx, ry, rim, on, f):
    r = new(); r.blob(x, y, rx + 4, ry + 4, rim); over(a, r)
    g = new(); g.blob(x, y, rx, ry, GLOW if on else GLASS); g.outline(rim[0])
    a.paste(g, 0, 0)
    if rx > 8:
        slide = (0, 1, 2, 1)[f % 4]
        for k in range(3):
            a.line(x - rx * .6 + k * 5 + slide, y + ry * .5 - k, x + k * 5 + slide, y - ry * .5 + k * 2, WHITE, 2 if k == 1 else 1)


def mirror(lv, f=0, on=False):
    a = new()
    y = (54, 50, 48)[lv - 1]
    rx, ry = ((11, 13), (14, 16), (15, 18))[lv - 1]
    rim = (IRON, STONE, GILT)[lv - 1]
    p = new()
    if lv == 1:
        beam(p, CX, y + 12, CX, GY - 6, 5); beam(p, CX - 1, 86, CX - 12, GY - 2, 4); beam(p, CX + 1, 86, CX + 12, GY - 2, 4, DARK)
        over(a, p)
    else:
        beam(p, CX, y + 14, CX, GY - 6, 5 if lv == 2 else 7, IRON); over(a, p)
        b = new()
        b.rect(CX - 9, GY - 9, 19, 4, STONE[2]); b.rect(CX - 12, GY - 5, 25, 6, STONE[1])
        b.rect(CX - 12, GY - 5, 25, 1, STONE[2]); b.rect(CX + 7, GY - 5, 6, 6, STONE[0]); over(a, b)
        fork = new()
        for s in (-1, 1):
            for i in range(20):
                t = i / 19 * math.pi / 2
                fork.rect(CX + s * math.sin(t) * (rx + 7) - 1, y + 25 - (1 - math.cos(t)) * 25, 3, 3, (BROWN[1], IRON[2], GILT[1])[lv - 1])
        over(a, fork)
    if lv >= 2:
        # A hound's ears on the frame
        t = new()
        for s in (-1, 1):
            t.poly([(CX + s * 3, y - ry - 1), (CX + s * 11, y - ry - 11), (CX + s * 13, y - ry + 4)], rim[1])
        over(a, t)
    if lv == 3:
        for s in (-1, 1):
            glass(a, CX + s * 27, y + 6, 5, 7, rim, on, f)
    glass(a, CX, y, rx, ry, rim, on, f)
    if lv >= 2:
        s = new(); crest(s, CX, y + ry + 13); over(a, s)
    return a


# --------------------------------------------------------------------------
# Owl roost: as many owls as spiders it can watch.
# --------------------------------------------------------------------------
PLUME = ((c("6a4a3a"), c("9a7252"), c("c9a077")), (c("55607a"), c("8794ad"), c("c3cde0")), (c("a89c88"), c("ddd2bd"), c("fffaf0")))


def bird(a, x, y, coat, blink, tilt=0):
    """An owl whose claws are at (x, y)."""
    t = PLUME[coat]
    b = new()
    b.blob(x, y - 12, 9, 12, t); b.blob(x, y - 8, 6, 8, (CREAM3, CREAM2, CREAM))
    for s in (-1, 1):
        b.poly([(x + tilt + s * 3, y - 21), (x + tilt + s * 9, y - 29), (x + tilt + s * 9, y - 17)], t[1])
    b.outline()
    for yy in (y - 10, y - 7, y - 4):
        for dx in (-3, 1):
            b.rect(x + dx + yy % 2, yy, 2, 1, t[1])
    for s in (-1, 1):
        if blink:
            b.rect(x + tilt + s * 4 - 2, y - 17, 5, 2, t[0])
        else:
            b.blob(x + tilt + s * 4, y - 17, 4, 4, (GOLD, EMBER, WHITE)); b.rect(x + tilt + s * 4 - 1, y - 18, 2, 3, INK)
    b.poly([(x + tilt - 2, y - 15), (x + tilt + 2, y - 15), (x + tilt, y - 10)], ORANGE)
    a.paste(b, 0, 0)


## Claws of each owl. scripts/lantern/lantern_art.gd holds the same numbers.
PERCHES = (((46, 58),), ((29, 66), (60, 52)), ((25, 68), (45, 46), (66, 60)))


def owl(lv, f=0):
    a = new()
    p = new()
    beam(p, CX + 1, (58, 52, 46)[lv - 1], CX, GY - 4, (7, 8, 9)[lv - 1])
    p.line(CX - 1, 90, CX - 12, 82, BROWN[1], 3)
    for x, y in PERCHES[lv - 1]:
        if abs(x - CX) > 5:
            p.line(CX, y + 16, x, y + 2, BROWN[1], 4)
            p.rect(x - 7, y, 15, 3, BROWN[2])
    over(a, p)
    h = new(); h.blob(CX, 88, 3, 4, (INK, INK, c("33263d"))); a.paste(h, 0, 0)
    foot = new(); stones(foot, GY - 2, 10, 3, 6); over(a, foot)
    if lv >= 2:
        r = new()
        r.rect(CX - 5, 94, 11, 4, (BLUE[1], GOLD)[lv - 2]); r.rect(CX - 5, 94, 11, 1, (BLUE[2], GILT[2])[lv - 2]); over(a, r)
    for i, (x, y) in enumerate(PERCHES[lv - 1]):
        bird(a, x, y, i, f == 3 and i == 0 or f == 1 and i == 1, (0, 0, 1, 0)[(f + i) % 4])
    return a


# --------------------------------------------------------------------------
# Catapult: a stone in a cup. Bigger frame, bigger stone.
# --------------------------------------------------------------------------
def catapult(lv, f=0, swing=0.0, loaded=True):
    """`swing` runs from 0, pulled back, to 1, thrown."""
    a = new()
    half = (18, 21, 23)[lv - 1]
    up = (36, 40, 44)[lv - 1]
    trim = (CREAM3, IRON[2], GOLD)[lv - 1]
    px, py = CX + 4, GY - up
    fr = new()
    beam(fr, px - 13, GY - 11, px, py, 4); beam(fr, px + 12, GY - 11, px, py, 4, DARK); over(a, fr)
    ang = math.radians(222 + swing * 88)
    long, short = up * .82, 17
    tx, ty = px + math.cos(ang) * long, py + math.sin(ang) * long
    bx, by = px - math.cos(ang) * short, py - math.sin(ang) * short
    arm = new(); beam(arm, bx, by, tx, ty, 4, (BROWN[1], BROWN[2], CREAM2)); over(a, arm)
    w = new(); w.rect(bx - 6, by - 2, 13, 11, IRON[1]); w.rect(bx - 6, by - 2, 13, 2, IRON[2]); w.rect(bx - 6, by - 2, 3, 11, IRON[2]); over(a, w)
    if loaded:
        s = new(); r = (6, 7, 8)[lv - 1]
        s.blob(tx - 1, ty - r + 1, r, r * .9, STONE)
        if lv == 3:
            for d in range(5):
                t = math.pi + d * math.pi / 4
                s.rect(tx - 2 + math.cos(t) * (r + 1), ty - r + math.sin(t) * (r + 1), 3, 3, STONE[2])
        over(a, s)
    cup = new(); cup.rect(tx - 7, ty, 14, 4, trim); over(a, cup)
    pin = new(); pin.blob(px, py, 3.5, 3.5, (IRON, IRON, GILT)[lv - 1]); over(a, pin)
    deck = new(); plank(deck, CX - half - 2, GY - 13, half * 2 + 5, 7)
    for x in (-half + 2, half - 4):
        deck.rect(CX + x, GY - 13, 3, 7, trim)
    over(a, deck)
    for x in (-half + 5, half - 5):
        wh = new(); wh.blob(CX + x, GY - 5, 7, 7, BROWN); wh.blob(CX + x, GY - 5, 2.6, 2.6, (STONE, STONE, GILT)[lv - 1]); over(a, wh)
    if lv >= 2:
        s = new(); crest(s, CX, GY - 10); over(a, s)
    if lv == 3:
        fl = new(); pennant(fl, CX + half, GY - 42, f, 11); fl.rect(CX + half, GY - 28, 2, 16, BROWN[1]); over(a, fl)
    return a


# --------------------------------------------------------------------------
# Bell: a yard bell, then a chapel bell, then a belfry of three.
# --------------------------------------------------------------------------
def clang(a, x, y, size, lean):
    """A bell hanging from (x, y), swung `lean` pixels at the lip."""
    b = new()
    h = round(size * 1.7)
    b.rect(x - 1, y - 3, 3, 4, IRON[1])
    b.blob(x + lean * 1.3, y + h + 2, 2.6, 3, IRON)
    for k in range(h):
        t = k / (h - 1)
        w = size * (.42 + .22 * min(1, t * 4) + .36 * t ** 3)
        xx = x + lean * t
        b.rect(xx - w, y + k, w * 2 + 1, 1, GILT[1]); b.rect(xx - w + 1, y + k, max(1, w * .3), 1, GILT[2]); b.rect(xx + w * .45, y + k, w * .55 + 1, 1, GILT[0])
    b.rect(x + lean - size - 1, y + h - 1, size * 2 + 3, 2, GILT[2])
    over(a, b)


def bell(lv, f=0, lean=0):
    a = new()
    half = (13, 17, 20)[lv - 1]
    top = (56, 50, 46)[lv - 1]
    p = new()
    for s in (-1, 1):
        beam(p, CX + s * half, top, CX + s * (half + 2), GY - 3, 5, BROWN if lv < 3 else IRON)
    beam(p, CX - half, GY - 19, CX + half, GY - 19, 4, DARK)
    over(a, p)
    ft = new()
    for s in (-1, 1):
        ft.blob(CX + s * (half + 2), GY - 3, 6, 4, STONE)
    over(a, ft)
    if lv == 1:
        clang(a, CX, top + 6, 8, lean)
    elif lv == 2:
        clang(a, CX, top + 6, 11, lean)
    else:
        for s in (-1, 1):
            clang(a, CX + s * 12, top + 5, 5, -lean * .7)
        clang(a, CX, top + 9, 10, lean)
    r = new()
    n = (10, 14, 18)[lv - 1]
    for k in range(n):
        hw = (half + 6) * ((k + 1) / n) ** (1 if lv < 3 else 1.5) if lv > 1 else half * .5 + (half * .5 + 6) * k / n
        for x in range(int(-hw), int(hw) + 1):
            if lv == 3:
                col = (RED, CREAM)[int((x / hw + 1) * 3.49) % 2]
            else:
                col = (RED, c("9c3644"))[k % 4 == 3] if lv == 1 else (BLUE[1], BLUE[0])[k % 4 == 3]
            r.put(CX + x, top - n + k, col)
    r.rect(CX - half - 6, top, half * 2 + 13, 4, (BROWN[2], BROWN[2], GOLD)[lv - 1]); r.rect(CX - half - 6, top + 3, half * 2 + 13, 1, (BROWN[0], BROWN[0], GILT[0])[lv - 1])
    over(a, r)
    if lv == 2:
        s = new(); s.rect(CX - 1, top - n - 7, 3, 9, GOLD); s.rect(CX - 4, top - n - 5, 9, 3, GOLD); over(a, s)
    elif lv == 3:
        s = new(); pennant(s, CX, top - n - 11, f, 12); over(a, s)
    return a


def make():
    for lv in (1, 2, 3):
        for f in range(4):
            arrow(lv, f).save(f"towers/arrow_{lv}_{f}")
            brazier(lv, f).save(f"towers/brazier_{lv}_{f}")
            bramble(lv, f).save(f"towers/bramble_{lv}_{f}")
            lantern(lv, f).save(f"towers/lantern_{lv}_{f}")
            mirror(lv, f).save(f"towers/mirror_{lv}_{f}")
            owl(lv, f).save(f"towers/owl_{lv}_{f}")
            catapult(lv, f).save(f"towers/catapult_{lv}_{f}")
            bell(lv, f).save(f"towers/bell_{lv}_{f}")
        for f, (draw, bolt) in enumerate(((0, False), (.35, False), (.8, False))):
            arrow(lv, f, draw, bolt).save(f"towers/arrow_{lv}_shoot_{f}")
        for f, flare in enumerate((14, 8, 3)):
            brazier(lv, f, flare).save(f"towers/brazier_{lv}_shoot_{f}")
        for f, lash in enumerate((1, .7, .3)):
            bramble(lv, f, lash).save(f"towers/bramble_{lv}_shoot_{f}")
        for f, (swing, loaded) in enumerate(((1, False), (.6, False), (.25, False))):
            catapult(lv, f, swing, loaded).save(f"towers/catapult_{lv}_shoot_{f}")
        for f, lean in enumerate((6, -5, 3)):
            bell(lv, f, lean).save(f"towers/bell_{lv}_shoot_{f}")
        mirror(lv, on=True).save(f"towers/mirror_{lv}_on")
        brazier(lv, cold=True).save(f"towers/brazier_{lv}_cold")
        lantern(lv, cold=True).save(f"towers/lantern_{lv}_cold")


if __name__ == "__main__":
    make()
