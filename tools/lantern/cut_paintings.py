#!/usr/bin/env python3
"""Cuts the painted sheets in art/forge/ into the game's sprites in assets/lantern/.

    python3 tools/lantern/cut_paintings.py [group ...]     (needs numpy and Pillow)

The sheets were painted by an image model over a guide made of the older sprites
(art/forge/prompts/*-ref.png), so each painted cell lies on the older sprite's
frame. This reads every game pixel back from the painting: the paint is reduced
to a small palette, then the colour that covers most of a pixel's square wins.
Nothing is blended, so edges stay hard and alpha is on or off.
"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "assets", "lantern")
SUB = 6     # samples per game pixel, each way


def sheet(name):
    return np.asarray(Image.open(os.path.join(ROOT, "art", "forge", name, "generated.png")).convert("RGB")).astype(np.int32)


def near(mask, r):
    m = mask.copy()
    for _ in range(r):
        n = m.copy()
        n[1:] |= m[:-1]; n[:-1] |= m[1:]; n[:, 1:] |= m[:, :-1]; n[:, :-1] |= m[:, 1:]
        m = n
    return m


def unkey(px):
    """The paint without its magenta: (rgb, solid). Fringe pixels lose their pink."""
    pink = np.minimum(px[..., 0], px[..., 2]) - px[..., 1]
    key = (pink > 120) & (np.abs(px[..., 0] - px[..., 2]) < 90)
    edge = near(key, 3) & ~key
    rgb = px.copy()
    drop = np.where(edge & (pink > 0), pink, 0)
    rgb[..., 0] -= drop * 3 // 4
    rgb[..., 2] -= drop * 3 // 4
    return np.clip(rgb, 0, 255), ~key


def read(px, x0, y0, step, w, h):
    """Samples of a w x h sprite whose pixels are `step` paint pixels wide."""
    o = (np.arange(max(w, h) * SUB) + .5) / SUB * step
    xs = np.clip((x0 + o[:w * SUB]).astype(int), 0, px.shape[1] - 1)
    ys = np.clip((y0 + o[:h * SUB]).astype(int), 0, px.shape[0] - 1)
    return px[np.ix_(ys, xs)]


def palette(samples, n):
    p = np.concatenate(samples)
    if len(p) > 250000:
        p = p[:: len(p) // 250000 + 1]
    im = Image.fromarray(p.astype(np.uint8)[None])
    q = im.quantize(n, method=Image.Quantize.MEDIANCUT, kmeans=4, dither=Image.Dither.NONE)
    return np.array(q.getpalette()[:n * 3]).reshape(-1, 3).astype(np.int32)


def index(rgb, pal):
    w = np.array([3, 4, 2])
    out = np.zeros(rgb.shape[:2], np.int32)
    for y in range(rgb.shape[0]):
        out[y] = (((rgb[y][:, None] - pal[None]) ** 2) * w).sum(-1).argmin(1)
    return out


def vote(rgb, solid, pal, cover=.5):
    h, w = solid.shape[0] // SUB, solid.shape[1] // SUB
    idx = index(rgb, pal)
    n = len(pal)
    cnt = np.zeros((h, w, n), np.int32)
    for k in range(n):
        cnt[..., k] = ((idx == k) & solid).reshape(h, SUB, w, SUB).sum((1, 3))
    # Red eyes and white glints are small: they win a pixel they cover by a third.
    r, g, b = pal.T
    small = ((r > 170) & (g < 110) & (b < 120)) | (pal.min(1) > 215)
    cnt[..., small] = cnt[..., small] * 2
    out = np.zeros((h, w, 4), np.uint8)
    full = solid.reshape(h, SUB, w, SUB).sum((1, 3)) >= SUB * SUB * cover
    out[..., :3] = pal[cnt.argmax(-1)]
    out[..., 3] = np.where(full, 255, 0)
    out[~full] = 0
    return out


def clean(a):
    """Drops specks: solid pixels with no solid neighbour."""
    s = a[..., 3] > 0
    n = np.zeros(s.shape, int)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dx or dy:
                n += np.roll(np.roll(s, dy, 0), dx, 1)
    a[s & (n == 0)] = 0
    return a


def rim(a, ink=(28, 20, 36), keep=95):
    """A closed dark outline: light pixels on the outer edge are toned down."""
    s = a[..., 3] > 0
    pad = np.pad(s, 1)
    out = s & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    lum = a[..., :3].astype(int) @ np.array([3, 5, 2]) // 10
    m = out & (lum > keep)
    a[m, :3] = (a[m, :3] * .45 + np.array(ink) * .55).astype(np.uint8)
    return a


def save(name, a):
    p = os.path.join(OUT, name + ".png")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    Image.fromarray(a).save(p)


def cut(px, cells, colours, outline=True, cover=.5):
    """cells: {name: (x0, y0, step, w, h)} read with one shared palette."""
    got = {}
    for name, (x0, y0, step, w, h) in cells.items():
        got[name] = unkey_cached(px, x0, y0, step, w, h)
    pal = palette([r[s] for r, s in got.values()], colours)
    return {n: (rim if outline else (lambda q: q))(clean(vote(r, s, pal, cover))) for n, (r, s) in got.items()}


_un = {}


def unkey_cached(px, x0, y0, step, w, h):
    k = id(px)
    if k not in _un:
        _un[k] = (px, *unkey(px))
    _, rgb, solid = _un[k]
    return read(rgb, x0, y0, step, w, h), read(solid, x0, y0, step, w, h)


def guide(px, ref_w, cols, rows, ref_h, k, z, w, h, top=None):
    """Where frame k of a guide sheet lies in the painting."""
    f = px.shape[1] / ref_w
    cw, ch = ref_w // cols, ref_h // rows
    x = k % cols * cw + (cw - w * z) // 2
    y = k // cols * ch + (top if top is not None else (ch - h * z) // 2)
    return x * f, y * f, z * f, w, h


def steady(frames, rows):
    """Moves each frame by whole pixels so that the rows of the body match the first."""
    a = frames[0].astype(int)
    out = [frames[0]]
    for b in frames[1:]:
        best = None
        for dy in range(-3, 4):
            for dx in range(-5, 6):
                s = np.roll(np.roll(b, dy, 0), dx, 1).astype(int)
                e = np.abs(s[rows] - a[rows]).sum() + 40 * (abs(dx) + abs(dy))
                if best is None or e < best[0]:
                    best = (e, dx, dy)
        out.append(np.roll(np.roll(b, best[2], 0), best[1], 1))
        print("    moved", best[1:])
    return out


def pip():
    px = sheet("pip-1")
    names = ["run_%d" % f for f in range(6)] + ["idle_0", "idle_1", "idle_3", "bite_0", "bite_1", "bite_2",
             "bite_3", "bark_0", "bark_1", "bark_2", "ko_0"]
    c = {n: guide(px, 1824, 6, 3, 1026, k, 3, 76, 48) for k, n in enumerate(names)}
    got = cut(px, c, 28)
    got["idle_2"] = got["idle_1"]
    for n, a in got.items():
        save("pip/" + n, a)


def visor(a):
    """The red slit is thinner than a game pixel, so it is put back by hand:
    into the longest dark row of the helmet."""
    v = lum(a)
    best = max(((v[y, x:x + 6].max(), y, x) for y in range(33, 39) for x in range(43, 50)), key=lambda q: -q[0])
    _, y, x = best
    a[y, x:x + 6] = (255, 84, 92, 255)
    a[y, x + 4] = (255, 190, 180, 255)


def spiders():
    """A fifth larger than the older sprites (68 x 54), which is close to the
    painting's own pixel, so little is lost."""
    px = sheet("spiders-a-1")
    for r, t in enumerate(("crawler", "runner", "armored", "weaver")):
        c = {f: guide(px, 1376, 4, 4, 1032, r * 4 + f, 5 / 1.2, 68, 54) for f in range(4)}
        got = cut(px, c, 20)
        for f, a in enumerate(steady([got[f] for f in range(4)], slice(0, 30))):
            if t == "armored":
                visor(a)
            save("spiders/%s_%d" % (t, f), a)


TOWERS = (("towers-a-1", ("arrow", "brazier", "lantern", "bramble")),
          ("towers-b-1", ("mirror", "owl", "catapult", "bell")))


def stills():
    got = {}
    for name, kinds in TOWERS:
        px = sheet(name)
        for c, t in enumerate(kinds):
            cells = {(t, l): guide(px, 1376, 4, 3, 768, (l - 1) * 4 + c, 2, 88, 120, 8) for l in (1, 2, 3)}
            got.update(cut(px, cells, 32))
    return got


# Where the moving parts of each painted defense are, by level: x0, x1, y0, y1.
FLAGS = {("arrow", 2): (10, 24, 39, 52), ("arrow", 3): (28, 43, 7, 20),
         ("catapult", 3): (42, 66, 45, 59), ("bell", 3): (31, 43, 18, 31)}
FLAME = {1: 69, 2: 65, 3: 57}      # the row its flame stands on
GLASS = {1: [(47, 61, 55, 67)], 2: [(23, 34, 53, 65), (57, 69, 53, 65)],
         3: [(36, 54, 25, 39), (17, 28, 49, 63), (59, 70, 49, 63)]}
MIRRORS = {1: [(44, 54, 12, 15)], 2: [(44, 53, 15, 18)], 3: [(44, 52, 16, 19), (17, 58, 7, 9), (71, 58, 7, 9)]}
OWLS = {1: [(45, 40)], 2: [(29, 50), (61, 36)], 3: [(25, 53), (45, 31), (67, 45)]}
BELLS = {1: (35, 54, 62, 84), 2: (31, 58, 57, 85), 3: (27, 62, 55, 83)}
INK = (28, 20, 36, 255)


def lum(a):
    return a[..., :3].astype(int) @ np.array([3, 5, 2]) // 10


def flutter(a, box, f):
    x0, x1, y0, y1 = box
    o = a.copy()
    red = (a[..., 0] > 120) & (a[..., 1] < 100) & (a[..., 3] > 0)
    for x in range(x0, x1):
        # The end of the cloth moves most, the end at the pole not at all.
        d = int(round(np.sin(f * np.pi / 2 + x * .5) * min(1.4, (x1 - x) / 6)))
        if red[y0:y1, x].any():
            o[y0:y1, x] = np.roll(a[y0:y1, x], d, 0)
    return o


def flame(a, base, tall, lean, f):
    """Redraws the fire above row `base`, `tall` times as high and bent sideways."""
    o = a.copy()
    fire = (a[..., 3] > 0)
    fire[base:] = False
    o[:base] = 0
    for y in range(base):
        up = base - y
        sy = int(round(base - up / tall))
        if not 0 <= sy < base:
            continue
        dx = int(round(lean * (up / 28) ** 1.4 + np.sin(up * .45 + f * 1.7) * min(1.0, up / 14)))
        row, on = np.roll(a[sy], dx, 0), np.roll(fire[sy], dx)
        o[y][on] = row[on]
    return o


def glow(a, boxes, k):
    o = a.astype(int)
    for x0, x1, y0, y1 in boxes:
        part = o[y0:y1, x0:x1]
        hot = lum(part) > 195
        part[hot, :3] += np.array([8, 14, 20]) * k
    return np.clip(o, 0, 255).astype(np.uint8)


def unlit(a, boxes):
    o = a.copy()
    for x0, x1, y0, y1 in boxes:
        part = o[y0:y1, x0:x1]
        v = lum(part)
        warm = (part[..., 3] > 0) & (v > 110)
        part[warm, :3] = np.array([46, 42, 68])
        part[(part[..., 3] > 0) & (v > 200), :3] = np.array([66, 62, 94])
    return o


def glass(a, l):
    ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    m = np.zeros(a.shape[:2], bool)
    for x, y, rx, ry in MIRRORS[l]:
        m |= ((xs - x) / rx) ** 2 + ((ys - y) / ry) ** 2 <= 1
    return m & (a[..., 2] > a[..., 0].astype(int)) & (lum(a) > 120)


def gleam(a, l, f):
    """A band of light that crosses the mirror."""
    o = a.astype(int)
    ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    band = np.abs((xs + ys) - (74 + f * 12)) < 3
    m = glass(a, l) & band
    if f:
        o[m, :3] += 34
    return np.clip(o, 0, 255).astype(np.uint8)


def gilt(a, l):
    """The mirror as it throws the light on."""
    o = a.copy()
    m = glass(a, l)
    v = np.clip((lum(a)[m] - 125) / 115, 0, 1)[:, None]
    o[m, :3] = np.array([236, 160, 58]) * (1 - v) + np.array([255, 246, 206]) * v
    return o


def owl(a, mids, shut):
    """Round eyes that read at game size; `shut` is the owl that blinks."""
    o = a.copy()
    for i, (x, y) in enumerate(mids):
        feather = np.median(a[y + 5:y + 12, x - 5:x + 6, :3].reshape(-1, 3), 0) * .72
        for ex in (x - 6, x + 2):
            if i == shut:
                o[y - 2:y + 2, ex:ex + 4, :3] = feather
                o[y, ex:ex + 4] = INK
            else:
                o[y - 2:y + 2, ex:ex + 4] = (255, 178, 62, 255)
                o[y - 2, ex] = (255, 226, 140, 255)
                o[y - 1:y + 1, ex + 1:ex + 3] = INK
    return o


def swing(a, box, amp):
    x0, x1, y0, y1 = box
    o = a.copy()
    o[y0:y1, x0:x1] = 0
    for y in range(y0, y1):
        d = int(round(amp * (y - y0) / (y1 - y0)))
        for x in range(x0, x1):
            if a[y, x, 3] and x0 - 4 <= x + d < x1 + 4:
                o[y, x + d] = a[y, x]
    return o


def sway(a, amp):
    o = np.zeros_like(a)
    for y in range(a.shape[0]):
        o[y] = np.roll(a[y], int(round(amp * max(0, 100 - y) / 40)), 0)
    return o


def crouch(a, k, wide):
    """The brambles as they lash out: lower and wider, on the same root."""
    o = np.zeros_like(a)
    for y in range(a.shape[0]):
        sy = y if y >= 104 else int(round(104 - (104 - y) / k))
        if sy < 0:
            continue
        for x in range(a.shape[1]):
            sx = x if y >= 104 else int(round(44 + (x - 44) / wide))
            o[y, x] = a[sy, sx]
    return o


def snap(a, like):
    """Every colour of `a` as the nearest colour of `like`."""
    pal = np.unique(like[like[..., 3] > 0][:, :3], axis=0).astype(np.int32)
    o = a.copy()
    o[..., :3] = pal[index(a[..., :3].astype(np.int32), pal)]
    o[a[..., 3] == 0] = 0
    return o


# The rows and columns of a tower that change when it shoots or goes out: x0, x1, y0, y1.
MOVES = {("arrow", 1): (0, 88, 0, 69), ("arrow", 2): (27, 88, 0, 65), ("arrow", 3): (29, 68, 39, 69),
         ("catapult", 1): (0, 88, 0, 97), ("catapult", 2): (0, 88, 0, 96), ("catapult", 3): (0, 88, 0, 96),
         ("brazier", 1): (0, 88, 0, 70), ("brazier", 2): (0, 88, 0, 67), ("brazier", 3): (0, 88, 0, 65)}


def fired(still):
    """The defenses that change shape. Only the moving part is taken from this
    painting; the rest stays the standing picture, so nothing else jumps."""
    px = sheet("states-1")
    got = {}
    for c, key in enumerate(("arrow", "catapult", "catapult_up", "brazier")):
        t = key.split("_")[0]
        new = cut(px, {l: guide(px, 1376, 4, 3, 768, (l - 1) * 4 + c, 2, 88, 120, 8) for l in (1, 2, 3)}, 32)
        for l, b in new.items():
            x0, x1, y0, y1 = MOVES[t, l]
            o = still[t, l].copy()
            b = b if t == "brazier" else snap(b, o)
            o[y0:y1, x0:x1] = b[y0:y1, x0:x1]
            got[key, l] = o
    return got


def towers():
    still = stills()
    shot = fired(still)
    for (t, l), a in still.items():
        put = lambda state, b: save("towers/%s_%d_%s" % (t, l, state), b)
        flag = lambda b, f: flutter(b, FLAGS[t, l], f) if (t, l) in FLAGS else b
        for f in range(4):
            b = flag(a, f)
            if t == "brazier":
                b = flame(a, FLAME[l], (1, 1.1, .88, 1.02)[f], (0, 2.5, -1, -2.5)[f], f)
            elif t == "lantern":
                b = glow(a, GLASS[l], (0, 1, 0, -1)[f])
            elif t == "mirror":
                b = gleam(a, l, f)
            elif t == "owl":
                b = owl(a, OWLS[l], {1: l - 1, 3: 0}.get(f, -1) if l > 1 else (0 if f == 3 else -1))
            elif t == "bramble":
                b = sway(a, (0, 1, 0, -1)[f])
            put(str(f), b)
        if t == "brazier":
            for f in range(3):
                put("shoot_%d" % f, flame(a, FLAME[l], (1.35, 1.22, .95)[f], (0, 2, -2)[f], f))
            put("cold", shot[t, l])
        elif t == "lantern":
            put("cold", unlit(a, GLASS[l]))
        elif t == "mirror":
            put("on", gilt(a, l))
        elif t == "bell":
            for f in range(3):
                put("shoot_%d" % f, flag(swing(a, BELLS[l], (7, -6, 3)[f]), f))
        elif t == "bramble":
            for f in range(3):
                put("shoot_%d" % f, crouch(a, (.68, .82, .94)[f], (1.14, 1.08, 1.03)[f]))
        elif t == "arrow":
            for f in range(3):
                put("shoot_%d" % f, flag(shot[t, l], f))
        elif t == "catapult":
            for f in range(3):
                put("shoot_%d" % f, flag(shot["catapult" if f == 0 else "catapult_up", l], f))


def ground():
    """The clearing, on the same pixel grid as everything that stands on it."""
    im = Image.fromarray(sheet("map-2").astype(np.uint8))
    a = np.asarray(im.resize((960, 540), Image.LANCZOS)).copy()
    # Build spots are kept free: grass from next to them covers a rock or two.
    ys, xs = np.mgrid[0:540, 0:960]
    for (x, y), (fx, fy), (rx, ry) in (((272, 92), (300, 152), (44, 18)), ((904, 182), (892, 134), (30, 16))):
        m = ((xs - x) / rx) ** 2 + ((ys - y) / ry) ** 2 + ((xs * 7 + ys * 13) % 11) * .03 < 1
        a[m] = a[ys[m] - y + fy, xs[m] - x + fx]
    q = Image.fromarray(a).quantize(96, method=Image.Quantize.MEDIANCUT, kmeans=4, dither=Image.Dither.NONE)
    q.convert("RGB").save(os.path.join(OUT, "clearing.png"))


def fit(px, solid, cell, w, h, tall, foot):
    """A cell whose painting is brought to `tall` pixels and stood on row `foot`."""
    x, y, cw, ch = cell
    yy, xx = np.where(clean_mask(solid[y:y + ch, x:x + cw]))
    step = (yy.max() - yy.min() + 1) / tall
    return x + (xx.min() + xx.max() + 1) / 2 - w / 2 * step, y + yy.max() + 1 - foot * step, step, w, h


def clean_mask(m):
    """Without stray paint: rows and columns need a few pixels to count."""
    m = m.copy()
    m[m.sum(1) < 4] = False
    m[:, m.sum(0) < 4] = False
    return m


def rest():
    """The spitter, the snuffer and the Widow."""
    px = sheet("spiders-b-1")
    big = {"spitter_%d" % f: guide(px, 1376, 4, 3, 1032, f, 5 / 1.2, 68, 54) for f in range(4)}
    big.update({"spitter_spit_%d" % f: guide(px, 1376, 4, 3, 1032, 8 + f, 5 / 1.2, 68, 54) for f in range(3)})
    got = cut(px, big, 28)
    got.update(cut(px, {"snuffer_%d" % f: guide(px, 1376, 4, 3, 1032, 4 + f, 5, 56, 44) for f in range(4)}, 20))
    for t in ("spitter", "snuffer"):
        for f, a in enumerate(steady([got["%s_%d" % (t, f)] for f in range(4)], slice(0, 26))):
            got["%s_%d" % (t, f)] = a
    cling = cut(px, {"c": guide(px, 1376, 4, 3, 1032, 11, 5, 56, 60)}, 20)["c"]
    got["snuffer_cling_0"] = cling
    # It strains: the bell sinks a pixel while the feet hold.
    b = cling.copy()
    b[1:40] = cling[:39]
    got["snuffer_cling_1"] = b
    for f in range(2):
        # The caught light, seen under the rim of the bell and between the legs.
        a = np.zeros((60, 56, 4), np.uint8)
        y = 39 + f
        a[y, 16:40] = (255, 210, 122, 255)
        for x, h in ((17, 3), (19, 5), (36, 5), (38, 3)):
            a[y + 1:y + 1 + h + (f if x % 2 else 0), x:x + 2] = (240, 182, 74, 255)
        got["snuffer_leak_%d" % f] = a
    px = sheet("items-1")
    solid = unkey(px)[1]
    cw, ch = px.shape[1] // 4, px.shape[0] // 3
    cells = {f: fit(px, solid, (cw * (f + 1), ch * 2, cw, ch), 120, 104, 87, 98) for f in range(3)}
    w = steady(list(cut(px, cells, 28).values()), slice(10, 60))
    for f, k in enumerate((0, 1, 2, 1)):
        got["boss_%d" % f] = w[k]
    for n, a in got.items():
        save("spiders/" + n, a)


def items():
    px = sheet("items-1")
    f = px.shape[1] / 1152
    at = lambda x, y, step, w, h, foot: ((x - w / 2 * step) * f, (y - foot * step) * f, step * f, w, h)
    for k, a in cut(px, {k: at(144 + 288 * k, 254, 3.34, 64, 60, 54) for k in range(4)}, 28, False).items():
        save("fire_%d" % k, a)
    for k, a in cut(px, {k: at((144, 430, 720)[k], 536, 5.9, 20, 22, 20) for k in range(3)}, 12, False).items():
        save("ember_%d" % k, a)
    save("stump", cut(px, {0: at(1008, 546, 4.4, 56, 32, 32)}, 24)[0])
    web = cut(px, {0: at(142, 737, 3.6, 72, 64, 32)}, 6, False, .3)[0]
    on = web[..., 3] > 0
    v = lum(web)[on]
    web[on, :3] = np.where((v > np.median(v))[:, None], (244, 244, 252), (190, 188, 214))
    save("web", web)


GROUPS = {"pip": pip, "spiders": spiders, "towers": towers, "ground": ground, "rest": rest, "items": items}

if __name__ == "__main__":
    for g in sys.argv[1:] or GROUPS:
        print(g)
        GROUPS[g]()
