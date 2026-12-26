#!/usr/bin/env python3
"""Generates the Lantern prototype's art into assets/lantern/.

    python3 tools/lantern/make_art.py        (needs numpy and Pillow)

The defenses are made by make_towers.py next to it.

Every sprite is drawn at one density: 1 art pixel = 1 render pixel at 960x540.
Shapes are lit from the upper left in three flat tones, then outlined in ink.
"""
import math, os, random
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "lantern")
W, H = 960, 540


def c(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


INK = c("171221")
CREAM, CREAM2, CREAM3 = c("f4e3c1"), c("e2cba0"), c("c4a878")
BROWN = (c("7e4f2f"), c("b0733f"), c("d79a5b"))
FUR = (c("d9b98a"), c("f4e3c1"), c("fff6e0"))
BLUE = (c("243252"), c("3d5c94"), c("6689c4"))
GOLD, EMBER, ORANGE, RED = c("f0b64a"), c("ffd27a"), c("ec7d3c"), c("d9514e")

# Lanes and build spots. scripts/lantern/lantern_map.gd holds the same numbers.
LANE_W = [(-20, 150), (130, 140), (208, 184), (200, 280), (120, 344), (148, 428),
          (280, 452), (412, 412), (464, 320), (572, 280), (680, 300), (806, 296)]
LANE_N = [(352, -20), (356, 88), (432, 168), (580, 156), (636, 84), (768, 80),
          (840, 148), (838, 262)]
SPOTS = [(140, 236), (290, 250), (228, 372), (370, 340), (506, 222), (566, 356),
         (656, 218), (706, 148), (284, 84), (700, 384), (906, 186)]
TENT, FIRE = (872, 306), (792, 366)


class Art:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def put(self, x, y, col):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x, :3] = col
            self.a[y, x, 3] = 255

    def rect(self, x, y, w, h, col):
        x, y = int(round(x)), int(round(y))
        x0, y0 = max(0, x), max(0, y)
        self.a[y0:max(y0, y + h), x0:max(x0, x + w), :3] = col
        self.a[y0:max(y0, y + h), x0:max(x0, x + w), 3] = 255

    def blob(self, cx, cy, rx, ry, tones, rough=0.0, rng=None, lift=0.0):
        """An ellipse shaded as a ball in three flat tones."""
        x0, x1 = max(0, int(cx - rx - 2)), min(self.w, int(cx + rx + 3))
        y0, y1 = max(0, int(cy - ry - 2)), min(self.h, int(cy + ry + 3))
        if x1 <= x0 or y1 <= y0:
            return
        ys, xs = np.mgrid[y0:y1, x0:x1]
        nx, ny = (xs - cx) / rx, (ys - cy) / ry
        r2 = nx * nx + ny * ny
        edge = np.ones_like(r2)
        if rough:
            ang = np.arctan2(ny, nx)
            ph = (rng or random).random() * 6.28
            edge = 1 + rough * (np.sin(ang * 7 + ph) * .6 + np.sin(ang * 13 + ph * 2) * .4)
        inside = r2 <= edge
        nz = np.sqrt(np.clip(1 - r2, 0, 1))
        lit = -nx * .5 - ny * .68 + nz * .52 + lift
        reg = self.a[y0:y1, x0:x1]
        for lo, col in ((-9, tones[0]), (.12, tones[1]), (.74, tones[2])):
            m = inside & (lit > lo)
            reg[m, :3] = col
            reg[m, 3] = 255

    def line(self, x0, y0, x1, y1, col, w=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            t = i / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            if w == 1:
                self.put(x, y, col)
            else:
                self.rect(x - w / 2 + .5, y - w / 2 + .5, w, w, col)

    def poly(self, pts, col):
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            xs = []
            for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
                if (ay <= y < by) or (by <= y < ay):
                    xs.append(ax + (y - ay) / (by - ay) * (bx - ax))
            xs.sort()
            for a, b in zip(xs[::2], xs[1::2]):
                self.rect(a, y, max(1, int(round(b)) - int(round(a))), 1, col)

    def outline(self, col=INK):
        op = self.a[..., 3] > 0
        g = np.zeros_like(op)
        g[1:] |= op[:-1]; g[:-1] |= op[1:]; g[:, 1:] |= op[:, :-1]; g[:, :-1] |= op[:, 1:]
        g &= ~op
        self.a[g, :3] = col
        self.a[g, 3] = 255
        return self

    def paste(self, o, x, y):
        x, y = int(x), int(y)
        x0, y0 = max(0, x), max(0, y)
        x1, y1 = min(self.w, x + o.w), min(self.h, y + o.h)
        if x1 <= x0 or y1 <= y0:
            return
        s = o.a[y0 - y:y1 - y, x0 - x:x1 - x]
        m = s[..., 3] > 0
        self.a[y0:y1, x0:x1][m] = s[m]

    def shade(self, cx, cy, rx, ry, k):
        ys, xs = np.mgrid[0:self.h, 0:self.w]
        m = ((xs - cx) / rx) ** 2 + ((ys - cy) / ry) ** 2 <= 1
        self.a[m, :3] = (self.a[m, :3] * k).astype(np.uint8)

    def save(self, name):
        p = os.path.join(OUT, name + ".png")
        os.makedirs(os.path.dirname(p), exist_ok=True)
        Image.fromarray(self.a).save(p)


# --------------------------------------------------------------------------
# Sir Pip: a four-legged dog who carries the lantern in his mouth
# --------------------------------------------------------------------------
DARK = (c("553420"), c("7e4f2f"), c("9a6338"))


def dog(legs=(0, 0, 0, 0), bob=0, head=(0, 0), tail=0.0, mouth=0, lantern=True,
        blink=False, lunge=0, ears=0):
    a = Art(76, 48)
    gy = 43
    bx, by = 28 + lunge, 28 + bob

    def leg(x, swing, tones, up=0):
        top = by + 5
        foot = x + swing
        a.line(x, top, (x + foot) / 2 + 1, (top + gy) / 2 - up, tones[1], 4)
        a.line((x + foot) / 2 + 1, (top + gy) / 2 - up, foot, gy - 2 - up, tones[1], 3)
        a.rect(foot - 1, gy - 2 - up, 5, 3, FUR[1] if tones is BROWN else FUR[0])

    # far legs
    leg(bx - 7, legs[1], DARK, max(0, abs(legs[1]) // 3))
    leg(bx + 10, legs[3], DARK, max(0, abs(legs[3]) // 3))
    # tail, a proud curl
    tx, ty = bx - 14, by - 3
    for i in range(12):
        t = i / 11
        ang = math.pi * (1.02 + .55 * t) + tail * t
        px, py = tx - 1 + math.cos(ang) * 9 * t * 1.1 , ty + math.sin(ang) * 13 * t
        a.blob(px, py, 3.4 - t * .8, 3.4 - t * .8, FUR if t > .72 else BROWN)
    # body
    a.blob(bx - 7, by, 9, 8, BROWN)
    a.blob(bx + 1, by, 12, 8, BROWN)
    a.blob(bx + 10, by - 1, 8, 9, BROWN)
    a.blob(bx + 12, by + 3, 6, 6, FUR)
    # knight's cape across the back, with a gold hem
    cape = [(bx - 11, by - 8), (bx + 10, by - 11), (bx + 12, by - 3), (bx + 4, by + 5), (bx - 12, by + 3)]
    a.poly(cape, BLUE[1])
    a.line(bx - 10, by - 7, bx + 9, by - 10, BLUE[2], 2)
    a.line(bx - 12, by + 3, bx + 4, by + 5, GOLD, 1)
    a.rect(bx - 3, by - 5, 2, 7, GOLD)
    a.rect(bx - 5, by - 3, 6, 2, GOLD)
    # near legs
    leg(bx - 9, legs[0], BROWN, max(0, abs(legs[0]) // 3))
    leg(bx + 9, legs[2], BROWN, max(0, abs(legs[2]) // 3))
    # head
    hx, hy = bx + 18 + head[0], by - 12 + head[1]
    a.blob(hx - 4, hy + 8, 6, 6, BROWN)
    a.rect(hx - 8, hy + 9, 11, 3, RED)
    a.rect(hx - 8, hy + 11, 11, 1, c("9c3644"))
    a.blob(hx, hy, 9, 8, BROWN)
    if mouth:
        a.blob(hx + 9, hy + 6, 5, 3, FUR)
        a.rect(hx + 5, hy + 3, 8, 3, c("672638"))
        a.rect(hx + 8, hy + 5, 4, 1, c("d9716e"))
        a.blob(hx + 9, hy + 1, 7, 3.2, FUR)
    else:
        a.blob(hx + 8, hy + 3, 7, 4.6, FUR)
        a.line(hx + 6, hy + 6, hx + 13, hy + 5, c("a8794a"))
    a.blob(hx + 2, hy + 4, 5, 4, FUR)
    a.rect(hx + 13, hy - 0, 3, 3, INK)
    a.put(hx + 13, hy, c("6b5878"))
    # eye with a brow mark
    if blink:
        a.rect(hx + 2, hy, 4, 1, INK)
    else:
        a.rect(hx + 3, hy - 2, 3, 4, INK)
        a.put(hx + 4, hy - 2, c("fbf6ea"))
    a.rect(hx + 2, hy - 5, 3, 1, FUR[1])
    # ears: one pricked, one flopped
    a.poly([(hx - 7, hy - 5), (hx - 6 - ears, hy - 15), (hx + 1, hy - 7)], BROWN[1])
    a.poly([(hx - 5, hy - 6), (hx - 5 - ears, hy - 12), (hx - 1, hy - 7)], c("d9918a"))
    a.blob(hx - 6, hy + 1 - ears, 3.4, 7, DARK)
    a.outline()
    if lantern:
        lx, ly = hx + 8, hy + 8
        l = Art(76, 48)
        l.rect(lx - 1, ly - 1, 2, 3, c("808b9e"))
        l.rect(lx - 3, ly + 2, 7, 2, c("5d6678"))
        l.rect(lx - 3, ly + 4, 7, 6, GOLD)
        l.rect(lx - 1, ly + 5, 3, 4, c("fff6e0"))
        l.rect(lx - 3, ly + 10, 7, 2, c("5d6678"))
        l.outline()
        a.paste(l, 0, 0)
    return a


def make_dog():
    for i, b in enumerate([0, 0, 1, 1]):
        dog(bob=b, head=(0, [0, 0, 0, 1][i]), tail=[0, .18, .3, .12][i], blink=i == 3).save(f"pip/idle_{i}")
    gait = [(9, -7, -8, 8), (4, -9, -3, 9), (-5, -3, 6, 3), (-9, 6, 9, -7), (-4, 9, 3, -9), (5, 3, -6, -3)]
    for i, g in enumerate(gait):
        dog(legs=g, bob=[0, -2, -1, 0, -2, -1][i], head=(1, [0, -1, 0, 0, -1, 0][i]), tail=[.1, .3, .4, .2, 0, 0][i], ears=[0, 2, 3, 0, 2, 3][i]).save(f"pip/run_{i}")
    bite = [(-3, 0, (-2, 0)), (6, 1, (4, 3)), (8, 1, (5, 4)), (3, 0, (2, 2))]
    for i, (lu, mo, hd) in enumerate(bite):
        dog(legs=(-lu, -lu, lu // 2, lu // 2), lunge=lu, mouth=mo, head=hd, lantern=False, tail=.4).save(f"pip/bite_{i}")
    for i in range(3):
        dog(bob=[1, -1, 0][i], head=[(-1, 0), (1, -4), (0, -2)][i], mouth=[0, 1, 1][i], lantern=False, ears=[0, 4, 2][i], tail=.5).save(f"pip/bark_{i}")
    # Knocked out: curled up asleep
    a = Art(76, 48)
    a.blob(28, 36, 17, 8, BROWN)
    a.blob(20, 34, 8, 6, BLUE)
    a.blob(42, 37, 8, 6, BROWN)
    a.blob(47, 39, 5, 3.4, FUR)
    a.rect(41, 37, 4, 1, INK)
    a.blob(37, 37, 3, 5, DARK)
    a.blob(24, 41, 13, 3, FUR)
    a.outline().save("pip/ko_0")


# --------------------------------------------------------------------------
# Spiders: each kind has its own silhouette, not only its own colour
# --------------------------------------------------------------------------
BELL = (c("211b33"), c("453b63"), c("b4b7dc"))


def cap(a, x, y, h=25, w=13, bend=0):
    """The bell of a candle snuffer, worn as a shell: `y` is its rim. The tip
    leans back by `bend`, with a ring to hold it by, so it is not a small pine."""
    for k in range(h):
        t = k / (h - 1)
        r = 2 + (w - 4) * t ** 1.25
        xx, yy = x - bend * (1 - t) ** 2, y - h + k
        a.rect(xx - r, yy, max(2, round(r * 2)), 1, BELL[1])
        a.rect(xx - r, yy, max(1, round(r * .4)), 1, BELL[2])
        a.rect(xx + r * .4, yy, max(1, round(r * .6)), 1, BELL[0])
    a.rect(x - w + 1, y, w * 2 - 2, 3, BELL[2]); a.rect(x - w + 1, y + 2, w * 2 - 2, 1, BELL[0])
    tx, ty = round(x - bend), y - h
    a.rect(tx - 3, ty - 5, 6, 6, BELL[2]); a.rect(tx - 1, ty - 3, 2, 2, INK)


def snuffer_cling(f):
    """Wrapped round a light: the bell pulled down over it, legs hugging it."""
    a = Art(56, 60)
    cx, gy = 28, 52
    for side in (-1, 1):
        for i, (out, knee, foot) in enumerate(((20, -17, -9), (17, -9, 0), (11, -3, 7))):
            out += f if i % 2 else 1 - f
            col = c("7a72a6") if side < 0 else BELL[1]
            a.line(cx + side * 5, gy - 11, cx + side * out, gy + knee, col, 2)
            a.line(cx + side * out, gy + knee, cx + side * (out - 5 - i), gy + foot, col, 2)
    cap(a, cx, gy - 14 + f, 26, 14, 3)
    a.blob(cx, gy - 9 + f, 6, 5, BELL)
    a.outline()
    for ex, ey in ((-4, -10), (2, -10), (-2, -7), (1, -7)):
        s = 2 if ey == -10 else 1
        a.rect(cx + ex, gy + ey + f, s, s, c("ff5a66"))
    return a


def snuffer_leak(f):
    """The caught light, seen under the rim of the bell and between the legs."""
    a = Art(56, 60)
    cx, y = 28, 52 - 11 + f
    a.rect(cx - 12, y, 24, 1, EMBER)
    for x, h in ((-11, 3), (-9, 5), (8, 5), (10, 3)):
        a.rect(cx + x, y + 1, 2, h + (f if x % 2 else 0), GOLD)
    return a


SIGNS = {
    "web": ("#......#......#", ".#.....#.....#.", "..#..#####..#..", "...##..#..##...", "..#.#..#..#.#..", "..#..#.#.#..#..",
            "..#...###...#..", "###############", "..#...###...#..", "..#..#.#.#..#..", "..#.#..#..#.#..", "...##..#..##...",
            "..#..#####..#..", ".#.....#.....#.", "#......#......#"),
    "bell": ("......vvv......", "......v.v......", "......vvv......", "......vvv......", ".....vvvvv.....", ".....vvvvv.....",
             "....vvvvvvv....", "...vvvvvvvvv...", "..vvvvvvvvvvv..", ".vvvvvvvvvvvvv.", "...............", ".....g.o.g.....",
             "......ooo......", "......oeo......", "......ooo......"),
    "out": (".......w.......", "......w........", "......w........", ".......w.......", "........w......", "........w......",
            ".......w.......", ".......k.......", ".......k.......", ".....ccccc.....", ".....ccccc.....", ".....ccccc.....",
            ".....ccccc.....", ".....ccccc.....", "...kkkkkkkkk..."),
    # A shut eye: something is in reach, but the tower cannot see it.
    "blind": ("...............", "...............", "...............", "...............", "##...........##", ".##.........##.",
              "..###.....###..", "...#########...", "..#..#####..#..", ".#....#.#....#.", "......#.#......", ".....#...#.....",
              "...............", "...............", "..............."),
}


def sign(kind):
    """What is wrong with a post: webbed, being smothered, or gone out."""
    a = Art(16, 16)
    col = {"#": c("e4dff0"), "v": BELL[2], "g": GOLD, "o": ORANGE, "e": EMBER, "w": c("c9c3d6"), "k": c("8a7a90"), "c": CREAM3}
    for y, row in enumerate(SIGNS[kind]):
        for x, ch in enumerate(row):
            if ch != ".":
                a.put(x, y, col[ch])
    return a


def spider(kind, f):
    big = kind == "boss"
    a = Art(120, 92) if big else Art(56, 44)
    cx, gy = (58, 80) if big else (27, 38)
    ph = f / 4 * math.tau
    spec = {
        #            tones, abdomen(x,y,rx,ry), head(x,y,rx,ry), leg reach, knee, thickness, legs colour
        "crawler": ((c("553568"), c("8c57a3"), c("c08bd0")), (-6, -12, 9, 8), (6, -11, 6, 5), 15, 10, 2, c("8c57a3")),
        "runner": ((c("2b6b66"), c("49a898"), c("a4ecd4")), (-5, -17, 7, 4), (4, -17, 4, 3.4), 22, 17, 1, c("49a898")),
        "armored": ((c("424958"), c("76829a"), c("b9c4d6")), (-3, -14, 14, 12), (11, -8, 5, 4), 14, 5, 3, c("5d6678")),
        "weaver": ((c("7c8a3a"), c("b9c85a"), c("eef3a4")), (-8, -20, 9, 13), (5, -11, 5, 4.4), 15, 11, 2, c("8a9742")),
        "snuffer": (BELL, (-7, -15, 9, 9), (9, -9, 5, 4.4), 23, 13, 2, c("7a72a6")),
        "boss": ((c("4b1a30"), c("8a2f45"), c("cf5a62")), (-17, -34, 26, 23), (18, -26, 14, 12), 44, 34, 4, c("672638")),
    }[kind]
    tones, ab, hd, reach, knee, th, lc = spec
    base = gy - (26 if big else 10)
    for side in (0, 1):
        for i in range(4):
            sx = cx + (i - 1.5) * (7 if big else 3)
            d = (i - 1.5) / 1.5
            sw = math.sin(ph + i * 1.7 + side * math.pi) * (5 if big else 2.4)
            lift = max(0, math.cos(ph + i * 1.7 + side * math.pi)) * (4 if big else 2)
            fx = cx + d * reach + sw + (2 if side else -1)
            kx = cx + d * reach * .72 + sw * .5
            ky = base - knee + (3 if side else 0)
            col = tuple(int(v * (.62 if side == 0 else 1)) for v in lc)
            a.line(sx, base, kx, ky, col, th)
            a.line(kx, ky, fx, gy - lift - (2 if side == 0 else 0), col, max(1, th - 1))
    bob = round(math.sin(ph) * 1)
    a.blob(cx + ab[0], gy + ab[1] + bob, ab[2], ab[3], tones)
    ax, ay = cx + ab[0], gy + ab[1] + bob
    if kind == "crawler":
        a.rect(ax - 2, ay - 5, 4, 2, tones[2]); a.rect(ax - 1, ay - 2, 2, 2, tones[0]); a.rect(ax - 3, ay + 1, 6, 1, tones[0])
    if kind == "runner":
        for k in (-4, 0, 4):
            a.rect(ax + k, ay - 3, 1, 6, tones[0])
    if kind == "armored":
        for k in (-9, -3, 3):
            for y in range(-11, 9):
                if ((k + abs(y) * .15) / 14) ** 2 + (y / 12) ** 2 < .9:
                    a.put(ax + k + abs(y) * .25, ay + y, tones[0])
        a.rect(ax - 12, ay + 7, 24, 2, c("aab4c6"))
        for k in (-8, 0, 7):
            a.rect(ax + k, ay - 14 + abs(k) // 3, 2, 4, c("dfe6f0"))
    if kind == "weaver":
        for k in range(3):
            a.rect(ax - 6 + k, ay - 5 + k * 5, 12 - k * 2, 1, tones[0])
        a.rect(ax - 1, ay - 9, 2, 3, c("fbffd8"))
        a.rect(ax - 10, ay + 9, 3, 3, c("fbf6ea"))
    if kind == "snuffer":
        cap(a, ax, ay + 9, 23, 11, 5)
        # Two near legs arch in front of the bell, or it would hide them all.
        for i, kx, fx in ((0, -15, -21), (1, -3, -8)):
            sw = math.sin(ph + i * 1.7 + math.pi) * 2.4
            a.line(cx - 2, gy - 9, cx + kx + sw * .5, gy - 19 + i * 3, lc, 2)
            a.line(cx + kx + sw * .5, gy - 19 + i * 3, cx + fx + sw, gy - 1, lc, 2)
    if big:
        a.rect(ax - 6, ay - 6, 12, 3, GOLD); a.rect(ax - 6, ay + 7, 12, 3, GOLD)
        for k in range(4):
            a.rect(ax - 5 + k, ay - 3 + k, 10 - 2 * k, 1, GOLD); a.rect(ax - 5 + k, ay + 6 - k, 10 - 2 * k, 1, GOLD)
    hx, hy = cx + hd[0], gy + hd[1] + bob
    a.blob(hx, hy, hd[2], hd[3], tones)
    if big:
        a.line(hx + 6, hy + 8, hx + 11, hy + 17, c("e2cba0"), 3); a.line(hx + 1, hy + 10, hx + 4, hy + 18, c("e2cba0"), 3)
        a.poly([(hx - 12, hy - 9), (hx - 13, hy - 22), (hx - 6, hy - 15), (hx - 1, hy - 25), (hx + 4, hy - 15), (hx + 11, hy - 21), (hx + 10, hy - 8)], GOLD)
        a.rect(hx - 12, hy - 11, 23, 3, c("c98836")); a.rect(hx - 2, hy - 15, 3, 3, RED)
    else:
        a.rect(hx + hd[2] - 2, hy + 3, 2, 3, c("e2cba0"))
    a.outline()
    e = c("ff5a66")
    if big:
        for ex, ey, s in ((4, -4, 4), (-3, -4, 3), (8, 1, 3), (1, 2, 2)):
            a.rect(hx + ex, hy + ey, s, s, e)
    else:
        a.rect(hx + 1, hy - 2, 2, 2, e); a.rect(hx - 2, hy - 2, 2, 2, e)
        if kind == "snuffer":
            a.rect(hx + 1, hy + 1, 1, 1, e); a.rect(hx - 1, hy + 1, 1, 1, e)
    return a


# --------------------------------------------------------------------------
# Props
# --------------------------------------------------------------------------
def tree(rng, kind):
    if kind == "pine":
        a = Art(76, 118)
        a.rect(35, 92, 6, 20, c("5c3e27")); a.rect(35, 92, 2, 20, c("7e5735"))
        t = (c("1f4038"), c("2d5a49"), c("44775a"))
        for k in range(4):
            y, hw = 100 - k * 21, 32 - k * 6
            for r in range(32):
                w = hw * (r / 31) ** .9
                jag = (r % 5 == 4) * 2
                a.rect(38 - w - jag, y - 32 + r, int(w * 2 + jag * 2) + 1, 1, t[1])
                a.rect(38 + w * .15, y - 32 + r, int(w * .85 + jag) + 1, 1, t[0])
                if r % 6 < 3:
                    a.rect(38 - w * .8, y - 32 + r, int(w * .45), 1, t[2])
        return a.outline()
    pal = {"oak": (c("2a5140"), c("3f7050"), c("63955f")),
           "gold": (c("7a4a2c"), c("b87738"), c("e2a94e")),
           "moss": (c("33553a"), c("517b45"), c("80a558"))}[kind]
    a = Art(100, 112)
    a.poly([(44, 70), (57, 70), (60, 106), (40, 106)], c("5c3e27"))
    a.rect(44, 70, 4, 36, c("8a6340")); a.rect(38, 103, 25, 3, c("5c3e27"))
    puffs = [(50, 62, 34, 20), (28, 50, 21, 18), (73, 51, 20, 18), (50, 34, 26, 21), (36, 27, 14, 12), (63, 25, 15, 13)]
    for (x, y, rx, ry) in puffs:
        a.blob(x + rng.uniform(-2, 2), y + rng.uniform(-2, 2), rx, ry, pal, .07, rng, -.06)
    for _ in range(46):
        x, y = rng.randrange(12, 88), rng.randrange(12, 76)
        if a.a[y, x, 3]:
            a.rect(x, y, 3, 1, pal[2] if y < 46 else pal[0]); a.put(x + 1, y - 1, pal[2] if y < 46 else pal[0])
    return a.outline(c("14241f"))


def bush(rng, berries=False):
    a = Art(48, 34)
    p = (c("2a5140"), c("447552"), c("6da267"))
    for x, y, r in ((14, 21, 11), (32, 21, 12), (23, 15, 12)):
        a.blob(x, y, r, r * .85, p, .06, rng)
    if berries:
        for _ in range(7):
            x, y = rng.randrange(10, 38), rng.randrange(9, 26)
            a.rect(x, y, 3, 3, RED); a.put(x, y, c("ffb0a8"))
    return a.outline(c("14241f"))


def rock(rng, w=30, h=20):
    a = Art(w + 6, h + 6)
    p = (c("4c5666"), c("7a8698"), c("b4becb"))
    a.blob(w * .5 + 2, h * .62 + 2, w * .48, h * .5, p, .05, rng); a.blob(w * .34 + 2, h * .45 + 2, w * .28, h * .4, p, .05, rng)
    a.rect(w * .5, h * .72, 6, 2, c("6d8f55")); a.rect(w * .2, h * .8, 5, 2, c("6d8f55"))
    return a.outline()


def tent():
    a = Art(150, 140)
    a.poly([(76, 14), (138, 122), (14, 122)], CREAM2)
    a.poly([(76, 14), (14, 122), (50, 122)], CREAM)
    a.poly([(76, 14), (138, 122), (112, 122)], CREAM3)
    for y in (96, 104):
        for x in range(150):
            if a.a[y, x, 3]:
                a.rect(x, y, 1, 5, BLUE[1] if x < 112 else BLUE[0])
    a.poly([(76, 46), (100, 122), (52, 122)], c("33263d"))
    a.poly([(76, 46), (54, 122), (44, 122)], c("fff6e0"))
    a.poly([(76, 46), (108, 122), (98, 122)], c("d8bd8c"))
    # Sir Rowan asleep: blanket, beard, nightcap
    a.blob(76, 116, 22, 9, BLUE); a.blob(66, 107, 7, 6, (c("d0906c"), c("eab38c"), c("fbd3ae")))
    a.rect(60, 110, 11, 4, c("fbf6ea")); a.poly([(60, 104), (66, 94), (73, 104)], RED); a.rect(59, 103, 15, 2, c("fbf6ea"))
    a.rect(63, 107, 3, 1, INK); a.rect(68, 107, 3, 1, INK)
    a.rect(75, 4, 3, 14, c("7e5735")); a.poly([(78, 4), (98, 9), (78, 15)], RED)
    a.line(14, 122, 3, 130, c("a8794a"), 2); a.line(138, 122, 147, 130, c("a8794a"), 2)
    return a.outline()


def fire(f):
    a = Art(64, 60)
    for i in range(9):
        t = i / 8 * math.pi * 2
        a.blob(32 + math.cos(t) * 22, 47 + math.sin(t) * 8, 5, 4, (c("424958"), c("76829a"), c("aab4c6")))
    a.line(18, 48, 44, 40, c("7e5735"), 5); a.line(46, 48, 20, 40, c("5c3e27"), 5)
    a.outline()
    s = [0, 3, -2, 2][f]
    for (col, w, h, dx) in ((RED, 13, 34, 0), (ORANGE, 11, 28, s * .6), (GOLD, 8, 19, -s * .5), (c("fff3c4"), 4, 10, 0)):
        h += [0, 3, -2, 1][f]
        for y in range(int(h)):
            t = y / h
            hw = w * math.sin(min(1, (1 - t) * 1.25 + .0) * math.pi * .5) * (1 - t * .55)
            xo = math.sin(t * 4 + f * 1.6) * 3 * t + dx * t
            a.rect(32 + xo - hw, 47 - y, int(hw * 2) + 1, 1, col)
    return a


def stump():
    a = Art(56, 32)
    a.blob(28, 19, 22, 9, (c("4a3626"), c("6e5138"), c("86653f")))
    a.blob(28, 14, 20, 8, (c("a8794a"), c("c99b66"), c("e0b984")))
    for r in (13, 7):
        for i in range(60):
            t = i / 60 * math.tau
            a.put(28 + math.cos(t) * r, 14 + math.sin(t) * r * .4, c("8f6a42"))
    return a.outline()


def ember(f):
    a = Art(20, 22)
    a.blob(10, 13, 5 + (f % 2), 6, (c("b8502f"), ORANGE, GOLD)); a.blob(10, 14, 2.6, 3, (GOLD, EMBER, c("fff6e0")))
    a.rect(9 + [0, 1, -1][f], 5, 2, 3, ORANGE)
    return a.outline(c("672638"))


def web():
    a = Art(72, 64)
    w = c("e4dff0")
    for i in range(8):
        t = i / 8 * math.tau + .2
        a.line(36, 32, 36 + math.cos(t) * 32, 32 + math.sin(t) * 28, w)
    for r in (.35, .65, .95):
        for i in range(8):
            t0, t1 = i / 8 * math.tau + .2, (i + 1) / 8 * math.tau + .2
            a.line(36 + math.cos(t0) * 32 * r, 32 + math.sin(t0) * 28 * r, 36 + math.cos(t1) * 32 * r, 32 + math.sin(t1) * 28 * r, w)
    return a


# --------------------------------------------------------------------------
# The clearing
# --------------------------------------------------------------------------
def spline(pts, n=24):
    p = [pts[0]] + pts + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n
            out.append(tuple(.5 * (2 * p[i][d] + (p[i + 1][d] - p[i - 1][d]) * t
                       + (2 * p[i - 1][d] - 5 * p[i][d] + 4 * p[i + 1][d] - p[i + 2][d]) * t * t
                       + (-p[i - 1][d] + 3 * p[i][d] - 3 * p[i + 1][d] + p[i + 2][d]) * t ** 3) for d in (0, 1)))
    return out + [pts[-1]]


def smooth_noise(rng, scale):
    g = rng.random((H // scale + 3, W // scale + 3))
    ys, xs = np.mgrid[0:H, 0:W] / scale
    yi, xi = ys.astype(int), xs.astype(int)
    fy, fx = ys - yi, xs - xi
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (g[yi, xi] * (1 - fx) + g[yi, xi + 1] * fx) * (1 - fy) + (g[yi + 1, xi] * (1 - fx) + g[yi + 1, xi + 1] * fx) * fy


def background():
    rng = random.Random(7)
    nrng = np.random.default_rng(7)
    a = Art(W, H)
    ys, xs = np.mgrid[0:H, 0:W]
    n = smooth_noise(nrng, 70) * .65 + smooth_noise(nrng, 22) * .35
    # Large quiet patches of grass, so small moving things stand out on top
    g = [c("4a7a4d"), c("538654"), c("5f945b")]
    a.a[..., :3] = g[1]; a.a[..., 3] = 255
    a.a[n < .43, :3] = g[0]; a.a[n > .6, :3] = g[2]
    dist = np.full((H, W), 1e9)
    lanes = [spline(LANE_W), spline(LANE_N)]
    for ln in lanes:
        for x, y in ln[::2]:
            x0, x1, y0, y1 = max(0, int(x - 50)), max(0, int(x + 50)), max(0, int(y - 50)), max(0, int(y + 50))
            r = dist[y0:y1, x0:x1]
            np.minimum(r, np.hypot(xs[y0:y1, x0:x1] - x, ys[y0:y1, x0:x1] - y), out=r)
    camp = np.hypot((xs - 826) / 1.3, ys - 330) - 62
    dist = np.minimum(dist, np.maximum(camp, 0))
    d = dist + (smooth_noise(nrng, 9) - .5) * 9
    a.a[d < 25, :3] = c("3c5f3e")
    a.a[d < 21, :3] = c("a07a50")
    a.a[d < 17, :3] = c("bd9565")
    a.a[(d < 17) & (smooth_noise(nrng, 14) > .66), :3] = c("cba676")
    clear = lambda x, y, m: 0 <= x < W and 0 <= y < H and dist[int(y), int(x)] > m and all(math.hypot(x - sx, y - sy) > m + 6 for sx, sy in SPOTS)
    for _ in range(260):
        x, y = rng.randrange(W), rng.randrange(H)
        if clear(x, y, 28):
            k = rng.random()
            if k < .8:
                for dx, h in ((-3, 4), (0, 7), (3, 5)):
                    a.line(x, y, x + dx, y - h, c("7bb069"))
            else:
                col = rng.choice([c("f4e3c1"), c("f0b64a"), c("c693cf")])
                a.rect(x, y - 5, 1, 5, c("3c5f3e")); a.rect(x - 1, y - 7, 3, 3, col); a.put(x, y - 6, c("fff6e0"))
    # Props, sorted by foot so they overlap correctly. The forest closes in at the rim only.
    props = []
    def add(o, x, y, sh):
        props.append((y, x, o, sh))
    tries = 0
    placed = []
    while len(placed) < 74 and tries < 9000:
        tries += 1
        x, y = rng.randrange(-20, W + 20), rng.randrange(20, H + 74)
        edge = min(x, W - x, y - 34, H - y + 34)
        if edge > 40 + 30 * rng.random():
            continue
        if any(math.hypot(x - p, (y - q) * 1.5) < 44 for p, q in placed):
            continue
        # canopy must not cover a lane or a stump
        if any(math.hypot(x - lx, (y - 58) - ly) < 62 for ln in lanes for lx, ly in ln[::4]) or any(math.hypot(x - sx, y - 50 - sy) < 66 for sx, sy in SPOTS):
            continue
        if math.hypot(x - 872, y - 40 - 290) < 122 or math.hypot(x - 792, y - 40 - 366) < 80:
            continue
        placed.append((x, y))
        kind = rng.choice(["oak", "oak", "pine", "pine", "pine", "moss", "gold"] if rng.random() < .55 else ["oak", "pine", "moss"])
        add(tree(rng, kind), x, y, 30)
    for (x, y, kind) in ((64, 262, "oak"), (505, 494, "moss"), (300, 175, "pine"), (560, 62, "gold"), (610, 455, "pine"), (452, 86, "pine"), (60, 500, "oak")):
        add(tree(rng, kind), x, y, 30)
    for _ in range(400):
        if len(props) > len(placed) + 30:
            break
        x, y = rng.randrange(20, W - 20), rng.randrange(40, H - 10)
        if clear(x, y - 8, 44) and all(math.hypot(x - p[1], y - p[0]) > 40 for p in props) and math.hypot(x - 872, y - 290) > 100:
            add(bush(rng, rng.random() < .3) if rng.random() < .6 else rock(rng, rng.randrange(20, 34), rng.randrange(14, 22)), x, y, 15)
    add(tent(), TENT[0], TENT[1] + 6, 0)
    add(rock(rng, 26, 16), 742, 400, 14)
    shadow = Art(W, H)
    for y, x, o, sh in sorted(props, key=lambda p: p[0]):
        if sh:
            x0, x1, y0, y1 = max(0, x - sh), min(W, x + sh), max(0, y - 9), min(H, y + 7)
            if x1 > x0 and y1 > y0:
                yy, xx = np.mgrid[y0:y1, x0:x1]
                m = ((xx - x) / sh) ** 2 + ((yy - y + 1) / 7) ** 2 <= 1
                reg = a.a[y0:y1, x0:x1]
                reg[m, :3] = (reg[m, :3] * .72).astype(np.uint8)
        foot = 4
        if o.h == 112: foot = 6
        if o.h == 118: foot = 6
        if o.h == 140: foot = 12
        a.paste(o, x - o.w // 2, y - o.h + foot)
    a.save("clearing")


if __name__ == "__main__":
    make_dog()
    for k in ("crawler", "runner", "armored", "weaver", "snuffer", "boss"):
        for f in range(4):
            spider(k, f).save(f"spiders/{k}_{f}")
    for f in range(2):
        snuffer_cling(f).save(f"spiders/snuffer_cling_{f}")
        snuffer_leak(f).save(f"spiders/snuffer_leak_{f}")
    for k in SIGNS:
        sign(k).save(f"sign_{k}")
    for f in range(4):
        fire(f).save(f"fire_{f}")
    for f in range(3):
        ember(f).save(f"ember_{f}")
    stump().save("stump"); web().save("web")
    background()
