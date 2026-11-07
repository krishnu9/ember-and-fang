class_name ArtBuilder
extends RefCounted
## Ports the original `art.js` routines off the Canvas2D context and onto
## PixelSurface, producing runtime textures for Sprite2D / AnimatedSprite2D.
##
## Every function here mirrors the original drawing code, so the look stays
## identical without shipping a single image asset.

var C: Dictionary = Palette.C


# ==========================================================================
# Baking helpers
# ==========================================================================

func _bake(w: int, h: int, ox: int, oy: int, painter: Callable) -> Dictionary:
	var surf := PixelSurface.new(w, h)
	surf.translate(ox, oy)
	painter.call(surf)
	return {
		"texture": surf.to_texture(),
		"offset": Vector2(-ox, -oy),
		"size": Vector2(w, h),
	}


func _frames(count: int) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(count):
		out.append(null)
	return out


static func _silhouette(surf: PixelSurface) -> ImageTexture:
	var img := surf.to_image()
	# Image.set_pixel is only used once at boot for tiny sprites.
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)


# ==========================================================================
# Row-map sprites (dog, spiders, rabbit)
# ==========================================================================

func make_sprite(rows: Array, colors: Dictionary) -> Dictionary:
	var w := 0
	for r in rows:
		w = maxi(w, String(r).length())
	var h := rows.size()
	var surf := PixelSurface.new(w, h)
	for y in range(h):
		var row: String = rows[y]
		for x in range(row.length()):
			var ch := row[x]
			if colors.has(ch):
				surf.px(x, y, 1, 1, colors[ch])
	return {
		"texture": surf.to_texture(),
		"white": _silhouette(surf),
		"width": w,
		"height": h,
		"offset": Vector2(-w / 2, -h),
	}


const DOG_COLORS := {
	"o": "ink", "h": "stone4", "s": "stone3", "d": "stone1", "f": "cream",
	"F": "cream2", "e": "ink", "n": "ink", "t": "red", "c": "blue2", "C": "blue1",
	"b": "brown1", "g": "gold",
}

const DOG_BASE := [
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
]

const DOG_RUN := [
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
]

const SPIDER_BASE := {
	"o": "ink", "p": "purple3", "P": "purple4", "R": "eye", "L": "purple1",
}

const SPIDER_A := [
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
]

const SPIDER_B := [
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
]

const RABBIT_ROWS := [
	"..o...o..",
	".oFo.oFo.",
	".oFo.oFo.",
	".oFoooFo.",
	"oFffffffo",
	"oFfefefFo",
	"oFffffffo",
	".offfffo.",
]


func _palette(keys: Dictionary) -> Dictionary:
	var d := {}
	for k in keys.keys():
		d[k] = C[keys[k]]
	return d


func dog_frames() -> Dictionary:
	var colors := _palette(DOG_COLORS)
	var idle := make_sprite(DOG_BASE, colors)
	var run := make_sprite(DOG_RUN, colors)
	idle["offset"] = Vector2(-8, -16)
	run["offset"] = Vector2(-8, -16)
	return {"idle": idle, "run": run}


func spider_frames() -> Dictionary:
	var out := {}
	var palettes := {
		"crawler": {"p": "purple3", "P": "purple4", "R": "eye"},
		"runner": {"p": "teal2", "P": "teal", "R": "ember"},
		"armored": {"p": "stone2", "P": "stone4", "R": "eye"},
		"boss": {"p": "#6b2f43", "P": "#a34d5b", "R": "ember"},
	}
	for type in palettes.keys():
		var colors := {"o": C.ink, "L": C.purple1}
		for key in palettes[type].keys():
			var v = palettes[type][key]
			colors[key] = Color(v) if String(v).begins_with("#") else C[v]
		var a := make_sprite(SPIDER_A, colors)
		var b := make_sprite(SPIDER_B, colors)
		a["offset"] = Vector2(-6, -10)
		b["offset"] = Vector2(-6, -10)
		out[type] = [a, b]
	return out


func rabbit_frames() -> Dictionary:
	var colors := {"o": C.ink, "F": C.cream3, "f": C.cream, "e": C.ink, "n": C.red}
	var s := make_sprite(RABBIT_ROWS, colors)
	s["offset"] = Vector2(-4, -8)
	return s


# ==========================================================================
# Props
# ==========================================================================

func draw_tree(s, x: float, y: float, sc: float = 1.0, variant: int = 1, opts: Dictionary = {}) -> void:
	var rng := Rng32.new(variant * 977 + 13)
	var golden: bool = opts.get("golden", false)
	s.push()
	s.translate(roundf(x), roundf(y))

	s.alpha = 0.28
	s.ellipse(0, 0, 14 * sc, 5 * sc, C.black)
	s.alpha = 1.0

	# Trunk
	var tw := maxi(3, roundi(5 * sc))
	s.px(-floori(tw / 2.0), -18 * sc, tw, 18 * sc, C.brown0)
	s.px(-floori(tw / 2.0) + 1, -17 * sc, maxi(1, tw - 2), 17 * sc, C.brown1)
	s.px(-floori(tw / 2.0) + 2, -16 * sc, 1, 15 * sc, C.brown2)
	s.line(-tw, -2 * sc, -tw - 3 * sc, 0, C.brown0)
	s.line(tw, -2 * sc, tw + 3 * sc, 0, C.brown0)

	# [dx, dy, radius]
	var blobs := [
		[-9.0, -27.0, 10.0],
		[9.0, -28.0, 11.0],
		[0.0, -36.0, 12.0],
		[-1.0, -24.0, 12.0],
	]
	var base: Color = Color("#4c5a2c") if golden else C.green2
	var mid: Color = Color("#68702e") if golden else C.green3
	var hi: Color = Color("#8f8a3c") if golden else C.green4
	var hi2: Color = Color("#b5a44c") if golden else C.green5

	for b in blobs:
		s.circle(b[0] * sc, b[1] * sc, roundf((b[2] + 1.2) * sc), C.green0)
	for b in blobs:
		s.circle(b[0] * sc, b[1] * sc, roundf(b[2] * sc), base)
	for b in blobs:
		s.circle((b[0] - 2) * sc, (b[1] - 2) * sc, roundf(b[2] * 0.78 * sc), mid)
	for b in blobs.slice(0, 3):
		s.circle((b[0] - 4) * sc, (b[1] - 5) * sc, roundf(b[2] * 0.42 * sc), hi)
	for _i in range(ceili(16.0 * sc)):
		var bx := (rng.next_float() * 2 - 1) * 16 * sc
		var by := -24 * sc + rng.next_float() * 20 * sc
		s.px(bx, by, 1, 1, hi2 if rng.next_float() < 0.5 else C.green1)
	for _i in range(12):
		s.px((rng.next_float() * 2 - 1) * 15 * sc, (-14 + rng.next_float() * 4) * sc, 1, 1, C.green1)
	if variant % 3 == 0:
		s.line(8 * sc, -18 * sc, 9 * sc, -10 * sc, C.green1)
		s.px(9 * sc, -10 * sc, 2, 1, C.green4)
	if opts.get("mushrooms", false):
		s.px(-7, -1, 1, 2, C.cream2)
		s.px(-8, -2, 3, 1, C.teal2)
		s.px(-7, -3, 1, 1, C.tealGlow)
	s.pop()


func draw_pine(s, x: float, y: float, sc: float = 1.0, _variant: int = 1) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	s.alpha = 0.25
	s.ellipse(0, 0, 11 * sc, 4 * sc, C.black)
	s.alpha = 1.0
	s.px(-1, -8 * sc, 3, 8 * sc, C.brown1)
	for tier in range(4):
		var ty := -34 * sc + tier * 7 * sc
		var half := roundf((4 + tier * 3.4) * sc)
		var rows_f := 8.0 * sc
		var rows := ceili(rows_f)
		for row in range(rows):
			var w := roundf((float(row + 1) / rows_f) * half)
			s.px(-w, ty + row, w * 2 + 1, 1, C.green1)
		for row in range(1, rows):
			var w := roundf((float(row + 1) / rows_f) * (half - 1))
			s.px(-w + 1, ty + row, w * 2 - 1, 1, C.green2 if tier % 2 else C.green3)
		for i in range(4):
			s.px(-half * 0.5 + i * 2 * sc, ty + 2 + i, 1, 1, C.green4)
	s.px(0, -36 * sc, 1, 2, C.green2)
	s.pop()


func draw_rock(s, x: float, y: float, sc: float = 1.0, variant: int = 1) -> void:
	var rng := Rng32.new(variant * 51 + 7)
	s.push()
	s.translate(roundf(x), roundf(y))
	s.alpha = 0.25
	s.ellipse(0, 0, 9 * sc, 3 * sc, C.black)
	s.alpha = 1.0
	var rows := [3, 6, 8, 9, 9, 8, 6, 3]
	var h := rows.size()
	for i in range(h):
		var w := roundf(rows[i] * sc)
		s.px(-w, -h * sc + i * sc, w * 2, sc, C.stone0)
	for i in range(1, h):
		var w := roundf((rows[i] - 1) * sc)
		s.px(-w, -h * sc + i * sc, w * 2, sc, C.stone2)
	for i in range(1, h - 2):
		var w := roundf((rows[i] - 3) * sc)
		s.px(-w - 2, -h * sc + i * sc, w, sc, C.stone3)
	for _i in range(5):
		s.px((rng.next_float() * 10 - 5) * sc, (-4 + rng.next_float() * 4) * sc, 1, 1, C.moss)
	s.px(-3 * sc, -h * sc + 2, 2, 1, C.stone4)
	s.pop()


func draw_bush(s, x: float, y: float, berries: bool = true, variant: int = 1) -> void:
	var rng := Rng32.new(variant * 23 + 3)
	s.push()
	s.translate(roundf(x), roundf(y))
	s.alpha = 0.2
	s.ellipse(0, 0, 10, 3, C.black)
	s.alpha = 1.0
	var blobs := [
		[-6.0, -7.0, 6.0],
		[5.0, -8.0, 7.0],
		[0.0, -11.0, 6.0],
	]
	for b in blobs:
		s.circle(b[0], b[1], b[2] + 1, C.green0)
	for b in blobs:
		s.circle(b[0], b[1], b[2], C.green2)
	for b in blobs:
		s.circle(b[0] - 1, b[1] - 1, b[2] - 2, C.green3)
	for _i in range(6):
		s.px(-10 + rng.next_float() * 20, -12 + rng.next_float() * 6, 1, 1, C.green5)
	if berries:
		for _i in range(5):
			var bx := -7 + rng.next_float() * 15
			var by := -10 + rng.next_float() * 7
			s.px(bx, by, 2, 2, C.red2)
			s.px(bx, by, 1, 1, C.red)
	s.pop()


func draw_herb(s, x: float, y: float, t: float = 0.0) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	var pulse := 0.5 + 0.5 * sin(t * 3 + x * 0.1)
	s.alpha = 0.18 + pulse * 0.16
	s.circle(0, -7, 8, C.tealGlow)
	s.alpha = 1.0
	s.line(0, 0, 0, -8, C.teal2)
	s.line(0, -3, -4, -6, C.teal2)
	s.line(0, -4, 4, -7, C.teal2)
	s.px(-1, -10, 3, 3, C.teal)
	s.px(0, -10, 1, 1, C.tealGlow)
	s.px(-5, -7, 2, 2, C.teal2)
	s.px(4, -8, 2, 2, C.teal2)
	s.px(-1, -11, 1, 1, C.white)
	s.pop()


func draw_tent(s, x: float, y: float, t: float = 0.0, sleeping: bool = true) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	s.alpha = 0.32
	s.ellipse(0, 0, 32, 6, C.black)
	s.alpha = 1.0

	s.line(-26, -7, -38, 3, C.cream3)
	s.line(26, -7, 39, 3, C.cream3)
	s.px(-39, 3, 3, 2, C.brown1)
	s.px(37, 3, 3, 2, C.brown1)

	var height := 46.0
	var half := 29.0
	for row in range(int(height)):
		var w := maxi(1, roundf((float(row + 1) / height) * half))
		var yy := -height + row
		s.px(-w, yy, w * 2, 1, C.cream2)
		s.px(-w, yy, maxi(1, roundf(w * 0.6)), 1, C.cream)
		s.px(w - maxi(1, roundf(w * 0.3)), yy, maxi(1, roundf(w * 0.3)), 1, C.cream3)
		s.px(-w, yy, 1, 1, C.brown1)
		s.px(w - 1, yy, 1, 1, C.brown1)
	for row in range(int(height - 3), int(height)):
		var w := maxi(1, roundf((float(row + 1) / height) * half))
		s.px(-w + 1, -height + row, w * 2 - 2, 1, C.green4 if row == height - 3 else C.green3)
	for row in range(9, 12):
		var w := maxi(1, roundf((float(row + 1) / height) * half))
		s.px(-w + 2, -height + row, w * 2 - 4, 1, C.green3)
	for i in range(6):
		var row := 16 + (i % 2) * 3
		var w := roundf((float(row + 1) / height) * half)
		s.px(-w + 3 + i * 4, -height + row, 1, 1, C.cream3)
	s.px(-3, -34, 7, 1, C.green3)
	s.px(-2, -33, 2, 1, C.green4)
	s.px(1, -33, 2, 1, C.green4)
	s.px(0, -35, 1, 1, C.green4)

	for row in range(20, int(height)):
		var w := maxi(1, roundf((float(row - 20) / (height - 20) * 8)) + 1)
		s.px(-w, -height + row, w * 2, 1, C.ink2)
	for row in range(34, int(height)):
		var w := maxi(1, roundf((float(row - 34) / (height - 34) * 5)) + 1)
		s.px(-w, -height + row, w * 2, 1, C.brown0)
	s.px(-2, -9, 4, 2, C.gold3)
	s.px(-1, -9, 2, 1, C.gold)
	for row in range(22, int(height)):
		var w := roundf((float(row - 22) / (height - 22) * 3)) + 1
		s.px(-8 - w, -height + row, 2, 1, C.cream3)
	s.line(-8, -22, -4, -17, C.brown1)

	if sleeping:
		s.px(-4, -14, 8, 4, C.stone2)
		s.px(-3, -15, 7, 2, C.stone3)
		s.px(-3, -13, 7, 1, C.ink)
		s.px(1, -13, 1, 1, C.stone4)
		s.px(-5, -10, 10, 2, C.cream3)
		s.px(-4, -10, 8, 1, C.red2)
		var zf := int(floor(t * 1.2)) % 3
		var zz := -22 - zf * 4
		s.px(-13, zz, 4, 1, C.cream2)
		s.px(-11, zz + 1, 2, 1, C.cream2)
		s.px(-13, zz + 2, 4, 1, C.cream2)
		s.px(-6, -26 - ((zf + 1) % 3) * 4, 3, 1, C.cream2)

	s.px(0, -height - 1, 1, 5, C.brown1)
	s.px(1, -height - 1, 6, 4, C.red2)
	s.px(1, -height - 1, 4, 1, C.red)
	s.px(2, -height, 2, 1, C.cream3)

	s.px(24, -27, 1, 7, C.brown0)
	s.px(21, -21, 7, 6, C.ink)
	s.px(22, -20, 5, 4, C.gold3)
	s.px(23, -20, 3, 3, C.gold)
	s.px(24, -19, 1, 2, C.ember)
	s.alpha = 0.25
	s.circle(24, -18, 8, C.gold)
	s.alpha = 1.0
	s.pop()


func draw_flame(s, x: float, y: float, t: float, level: int = 0) -> void:
	var h := 10 + level * 2
	s.push()
	s.translate(roundf(x), roundf(y))
	var flick := sin(t * 13) * 1.5 + sin(t * 21.7) * 0.8
	for i in range(h):
		var prog := float(i) / h
		var w := maxi(0, roundf((1.0 - prog) * (5 + level) + sin(t * 9 + i) * 0.8))
		if w <= 0:
			continue
		s.px(-w + flick * 0.4, -i - 2, w * 2, 1, C.orange if i > h * 0.55 else C.orange2)
	for i in range(h - 3):
		var prog := float(i) / (h - 3)
		var w := maxi(0, roundf((1.0 - prog) * 3.2))
		if w <= 0:
			continue
		s.px(-w, -i - 3, w * 2, 1, C.gold)
	s.px(-1, -4, 2, 3, C.ember)
	var spark_phase := fmod(t * 0.8, 1.0)
	s.px(2, -roundf(h * 0.5) - spark_phase * 10, 1, 1, C.ember)
	s.px(-2, -roundf(h * 0.7) - fmod(spark_phase + 0.5, 1.0) * 8, 1, 1, C.gold)
	s.pop()


func draw_campfire(s, x: float, y: float, t: float, level: int = 0) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	var stones := [
		[-11.0, 1.0], [-7.0, 4.0], [-1.0, 5.0], [5.0, 4.0],
		[10.0, 1.0], [7.0, -2.0], [1.0, -3.0], [-6.0, -2.0],
	]
	for st in stones:
		s.px(st[0] - 2, st[1] - 1, 4, 3, C.stone0)
		s.px(st[0] - 1, st[1] - 2, 3, 3, C.stone2)
		s.px(st[0], st[1] - 2, 1, 1, C.stone3)
	s.line(-6, 1, 5, -2, C.brown0, 2)
	s.line(-5, -2, 6, 1, C.brown1, 2)
	s.line(-3, 0, -1, 0, C.brown2, 1)
	s.px(-1, -1, 2, 2, C.ink)
	draw_flame(s, 0, 0, t, level)
	s.pop()


func draw_pad(s, x: float, y: float, t: float, near: bool = false, empty: bool = true) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	var pulse := 0.5 + 0.5 * sin(t * 2.2 + x)

	s.alpha = 0.45
	s.ellipse(0, 2, 16, 6, C.black)
	s.alpha = 1.0

	s.ellipse(0, 1, 15, 6, C.dirt0)
	s.ellipse(0, 0, 15, 6, C.stone0)
	s.ellipse(0, 0, 14, 5, C.stone1)
	s.ellipse(0, 0, 12, 4, C.dirt1)
	s.ellipse(0, -1, 10, 3, C.dirt2)

	for i in range(10):
		var a := (float(i) / 10.0) * Util.TAU + 0.16
		var sx := roundf(cos(a) * 12.5) - 1
		var sy := roundf(sin(a) * 4.5)
		var w := 3 if i % 3 == 0 else 2
		s.px(sx, sy, w, 1, C.stone2)
		s.px(sx, sy, w - 1, 1, C.stone3)
		if i % 2 == 0:
			s.px(sx, sy + 1, w, 1, C.stone0)

	if empty:
		s.alpha = 0.3 + pulse * 0.25
		for yy in range(-3, 4):
			var w := floori(8 * sqrt(maxf(0.0, 1.0 - (yy * yy) / 9.0)))
			s.px(-w, yy, 1, 1, C.gold3)
			s.px(w, yy, 1, 1, C.gold3)
		s.alpha = 0.45 + pulse * 0.35
		for i in range(8):
			var a := t * 0.3 + (float(i) / 8.0) * Util.TAU
			s.px(roundf(cos(a) * 8), roundf(sin(a) * 3), 1, 1, C.gold2)
		s.alpha = 1.0

		# Build sign
		s.px(6, -15, 3, 16, C.brown0)
		s.px(6, -15, 2, 15, C.brown2)
		s.px(7, -14, 1, 13, C.brown3)
		s.px(4, 0, 7, 2, C.brown0)
		s.px(-4, -23, 15, 9, C.brown0)
		s.px(-3, -23, 13, 1, C.brown3)
		s.px(-3, -22, 13, 7, C.brown1)
		s.px(-2, -21, 11, 5, C.dirt3)
		s.px(-2, -21, 11, 1, C.dirt5)
		s.px(-2, -17, 11, 1, C.dirt0)
		s.px(-2, -21, 11, 1, C.gold3)
		s.px(-2, -17, 11, 1, C.gold3)
		s.px(-2, -21, 1, 5, C.gold3)
		s.px(8, -21, 1, 5, C.gold3)
		s.px(0, -21, 6, 2, C.gold)
		s.px(0, -21, 6, 1, C.ember)
		s.px(2, -19, 1, 3, C.gold2)

	if near:
		s.alpha = 0.5 + pulse * 0.35
		s.ellipse(0, 0, 16, 7, C.gold)
		s.alpha = 1.0
	s.pop()


func draw_tower(s, tower_type: String, level: int, t: float, flash: bool = false, phase: float = 0.0) -> void:
	s.push()
	s.alpha = 0.3
	s.ellipse(0, 2, 11, 4, C.black)
	s.alpha = 1.0

	if tower_type == "arrow":
		var h := 22 + level * 3
		s.px(-2, -h, 4, h, C.brown0)
		s.px(-1, -h + 1, 2, h - 1, C.brown2)
		s.px(-1, -h + 1, 1, h - 1, C.brown3)
		s.line(-2, -h + 6, 2, -h + 2, C.brown1)
		s.px(-8, -h - 3, 16, 3, C.brown0)
		s.px(-7, -h - 4, 14, 3, C.brown2)
		s.px(-7, -h - 4, 14, 1, C.brown3)
		for i in range(3):
			s.px(-8, -h - 4 + i * 2, 1, 2, C.brown1)
		s.px(-5, -h - 8, 10, 5, C.brown0)
		s.px(-4, -h - 8, 8, 4, C.brown2)
		s.px(-2, -h - 9, 4, 2, C.brown3)
		s.px(-6, -h - 6, 12, 1, C.brown1)
		s.px(0, -h - 9, 1, 6, C.stone3)
		s.px(-2, -h - 7, 9, 1, C.cream2)
		s.px(6, -h - 8, 2, 3, C.stone3)
		for i in range(level):
			s.px(-4 + i * 4, -h - 1, 2, 2, C.gold)
		s.px(5, -h - 13, 1, 6, C.brown0)
		var flap := 0 if sin(t * 4) > 0 else 1
		s.px(6, -h - 13 + flap, 5, 2, C.red2)
		s.px(6, -h - 13 + flap, 3, 1, C.red)
		if flash:
			s.px(4, -h - 6, 3, 1, C.ember)
			s.px(6, -h - 7, 1, 3, C.ember)
	elif tower_type == "bramble":
		var sc := 1 + level * 0.08
		s.scale(sc, sc)
		var rng := Rng32.new(31)
		for i in range(9):
			var a := (float(i) / 9.0) * Util.TAU
			var r := 6 + rng.next_float() * 5
			s.line(0, 0, cos(a) * r, sin(a) * r * 0.5 - 3, C.green1)
		s.ellipse(0, -1, 10, 5, C.green0)
		s.ellipse(0, -2, 8, 4, C.green2)
		s.ellipse(-2, -3, 5, 3, C.green3)
		for _i in range(8):
			var a := rng.next_float() * Util.TAU
			var r := 5 + rng.next_float() * 5
			var tx := cos(a) * r
			var ty := sin(a) * r * 0.5 - 4
			s.line(tx, ty, tx + cos(a) * 4, ty - 2 - rng.next_float() * 2, C.stone3)
			s.px(tx + cos(a) * 4, ty - 2, 1, 1, C.cream3)
		var pulse := 0.4 + 0.3 * sin(t * 2.4)
		s.alpha = pulse
		for i in range(3):
			var a := t * 0.6 + (float(i) / 3.0) * Util.TAU
			s.px(cos(a) * 9, sin(a) * 4 - 4, 2, 2, C.purple4)
		s.alpha = 1.0
		for i in range(level):
			s.px(-4 + i * 4, 0, 2, 1, C.gold)
	elif tower_type == "brazier":
		var h := 13 + level * 2
		s.line(-5, 0, -2, -h + 2, C.stone1, 2)
		s.line(5, 0, 2, -h + 2, C.stone1, 2)
		s.line(0, 1, 0, -h + 2, C.stone1)
		s.px(-7, -h, 14, 4, C.stone0)
		s.px(-6, -h - 1, 12, 4, C.stone2)
		s.px(-6, -h - 1, 12, 1, C.stone3)
		s.px(-4, -h - 2, 8, 1, C.ink)
		s.px(-4, -h - 1, 8, 1, C.orange2)
		s.px(-2, -h - 1, 4, 1, C.gold)
		draw_flame(s, 0, -h - 1, t + phase, level + 1)
		for i in range(level):
			s.px(-4 + i * 4, 5, 2, 2, C.gold)
	s.pop()


func draw_pickup(s, kind: String, x: float, y: float) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	s.alpha = 0.25
	s.ellipse(0, 5, 4, 2, C.black)
	s.alpha = 1.0
	match kind:
		"meat":
			s.px(-2, -4, 4, 4, C.brown1)
			s.px(-1, -3, 2, 2, C.brown2)
			s.px(2, 0, 3, 2, C.cream2)
			s.px(4, 1, 2, 1, C.cream)
			s.px(-2, -4, 1, 1, C.cream3)
		"berry":
			s.px(-2, -2, 2, 2, C.red)
			s.px(1, -1, 2, 2, C.red2)
			s.px(0, -4, 3, 2, C.green4)
		"herb":
			s.px(0, -4, 1, 5, C.teal2)
			s.px(-2, -3, 2, 1, C.teal)
			s.px(1, -4, 2, 1, C.tealGlow)
		"stone":
			s.px(-3, -2, 6, 4, C.stone0)
			s.px(-2, -3, 4, 3, C.stone2)
			s.px(-1, -3, 2, 1, C.stone3)
	s.pop()


## Draw a resource node at its current state (mirrors world.js drawNode).
func draw_node(s, type: String, x: float, y: float, variant: int, charges: int, shake: float, t: float, near: bool) -> void:
	var shake_x := roundf(sin(shake * 70.0) * 2.0) if shake > 0.0 else 0.0
	x += shake_x
	var depleted := charges <= 0
	match type:
		"wood":
			if depleted:
				# Stump
				s.px(x - 4, y - 6, 8, 6, C.brown0)
				s.px(x - 3, y - 6, 6, 5, C.brown1)
				s.px(x - 3, y - 6, 5, 2, C.brown3)
				s.px(x - 1, y - 5, 2, 1, C.brown1)
			else:
				draw_tree(s, x, y, 1.0 if charges >= 3 else 0.9, variant, {"mushrooms": variant % 2 == 0})
		"stone":
			if depleted:
				s.px(x - 5, y - 3, 10, 3, C.stone1)
				s.px(x - 4, y - 3, 7, 2, C.stone2)
			else:
				draw_rock(s, x, y, 1.0 if charges >= 2 else 0.75, variant)
		"berries":
			draw_bush(s, x, y, not depleted, variant)
		"herbs":
			if depleted:
				s.line(x, y, x, y - 3, C.green1)
				s.line(x, y, x - 3, y - 2, C.green1)
			else:
				draw_herb(s, x, y, t)
	if near and not depleted:
		var pulse := 0.5 + 0.5 * sin(t * 6.0)
		s.alpha = 0.4 + pulse * 0.4
		s.circle(x, y - 14, 2, C.cream)
		s.alpha = 1.0


func draw_tent_node(s, x: float, y: float, t: float) -> void:
	draw_tent(s, x, y, t, true)


func draw_projectile_arrow(s) -> void:
	s.push()
	s.px(-4, 0, 6, 1, C.cream2)
	s.px(2, -1, 2, 3, C.stone3)
	s.px(-5, -1, 2, 1, C.red2)
	s.px(-5, 1, 2, 1, C.red2)
	s.pop()


func draw_fireball(s, t: float) -> void:
	var p := sin(t * 20) * 0.5 + 1.0
	s.alpha = 0.35
	s.circle(0, 0, 5 * p, C.orange)
	s.alpha = 1.0
	s.circle(0, 0, 3, C.orange2)
	s.circle(0, 0, 2, C.gold)
	s.px(-1, -1, 2, 2, C.ember)


# ==========================================================================
# Icons
# ==========================================================================

const ICONS := {
	"wood": {"p": "brown0", "b": "brown2", "B": "brown3",
		"rows": [".......", "..ppp..", ".pbbbB.", "pbBBbbp", "pbBBbbp", ".pbbbB.", "..ppp.."]},
	"stone": {"p": "stone0", "b": "stone2", "B": "stone3",
		"rows": [".......", "..ppp..", ".pbBBp.", "pbBBbbp", "pbbbbbp", ".pbbbp.", "..ppp.."]},
	"berries": {"p": "ink", "r": "red", "R": "red2", "g": "green4", "G": "green5",
		"rows": ["...g...", "..gGg..", "...g...", "..ppp..", ".prRrp.", "prRrRrp", ".ppppp."]},
	"herbs": {"p": "teal2", "t": "teal", "T": "tealGlow", "s": "green4",
		"rows": ["...T...", "..tTt..", ".stTts.", "..sts..", "...s...", "...s...", "..sss.."]},
	"meat": {"p": "ink", "b": "brown1", "B": "brown3", "w": "cream2", "W": "cream",
		"rows": [".......", "..ppp..", ".pbBbp.", "pbWBBbp", ".pbBbp.", "..ppp..", "......."]},
	"heart": {"p": "ink", "r": "red", "R": "red",
		"rows": [".......", ".pp.pp.", "prrprrp", "prrrrrp", ".prrrp.", "..prp..", "...p..."]},
	"heartEmpty": {"p": "ink3", "r": "red3", "R": "red3",
		"rows": [".......", ".pp.pp.", "prrprrp", "prrrrrp", ".prrrp.", "..prp..", "...p..."]},
	"sword": {"p": "ink", "w": "stone4", "W": "white", "g": "gold",
		"rows": [".....p.", "....pwp", "...pwp.", "..pwp..", ".pwp...", "pgwp...", "pp....."]},
	"shield": {"p": "ink", "s": "stone2", "S": "stone3", "g": "gold",
		"rows": [".ppppp.", "psSSSsp", "psSgSsp", "psSSSsp", ".psSsp.", "..psp..", "...p..."]},
	"fire": {"p": "orange2", "o": "orange", "g": "gold", "e": "ember",
		"rows": ["...p...", "..pop..", ".pogop.", ".pogep.", "ppogopp", ".pooop.", "..ppp.."]},
	"sun": {"g": "gold", "e": "ember",
		"rows": ["...g...", ".g.e.g.", "..eee..", "geeeegg", "..eee..", ".g.e.g.", "...g..."]},
	"moon": {"c": "cream2", "C": "cream", "k": "cream3",
		"rows": ["..CCC..", ".CCCCC.", "CCCCCCC", "CCkCCCC", "CCCCCCC", ".CCCCC.", "..CCC.."]},
	"clock": {"p": "cream3", "c": "cream", "k": "ink",
		"rows": ["..ppp..", ".pcccp.", "pcckccp", "pcckccp", "pcckkcp", ".pcccp.", "..ppp.."]},
	"skull": {"p": "ink", "b": "cream2", "k": "ink",
		"rows": ["..ppp..", ".pbbbp.", "pbkbkbp", "pbbbbbp", ".pbpbp.", "..p.p..", "......."]},
	"paw": {"p": "cream2",
		"rows": [".......", ".p.p.p.", "..p.p..", ".ppppp.", "ppppppp", "ppppppp", ".ppppp."]},
	"bag": {"p": "ink", "b": "brown2", "B": "brown3", "g": "gold",
		"rows": ["..ppp..", ".p.g.p.", "pbbbbbp", "pbBBbbp", "pbBBbbp", "pbbbbbp", ".ppppp."]},
}


func make_icon(name: String) -> ImageTexture:
	var def: Dictionary = ICONS.get(name, {})
	if def.is_empty():
		return null
	var surf := PixelSurface.new(7, 7)
	var rows: Array = def["rows"]
	for y in range(7):
		var row: String = rows[y] if y < rows.size() else ""
		for x in range(row.length()):
			var ch := row[x]
			if def.has(ch):
				surf.px(x, y, 1, 1, C[def[ch]])
	return surf.to_texture()


func make_all_icons() -> Dictionary:
	var out := {}
	for name in ICONS.keys():
		out[name] = make_icon(name)
	return out


# ==========================================================================
# Effects / overlays
# ==========================================================================

func bake_ring() -> ImageTexture:
	var surf := PixelSurface.new(64, 64)
	var steps := 48
	for i in range(steps):
		var a := (float(i) / steps) * Util.TAU
		surf.px(32 + cos(a) * 30, 32 + sin(a) * 25.5, 1, 1, Color.WHITE)
	return surf.to_texture()


func bake_slash() -> ImageTexture:
	var surf := PixelSurface.new(48, 48)
	for i in range(-5, 6):
		var ang := i * 0.13
		var r := 16.0 + absf(float(i)) * 0.8
		surf.px(24 + cos(ang) * r, 24 + sin(ang) * r, 2 if i == 0 else 1, 2 if i == 0 else 1, Color.WHITE)
	return surf.to_texture()


func bake_vignette() -> ImageTexture:
	var surf := PixelSurface.new(480, 270)
	for y in range(270):
		for x in range(480):
			var d := sqrt(pow(x - 240.0, 2) + pow(y - 130.0, 2))
			var t := clampf((d - 70.0) / (280.0 - 70.0), 0.0, 1.0)
			if t <= 0.0:
				continue
			surf.px(x, y, 1, 1, Color(5.0 / 255.0, 4.0 / 255.0, 10.0 / 255.0, 0.75 * t))
	return surf.to_texture()


# ==========================================================================
# Scaled prop bakes
# ==========================================================================

func bake_tree(variant: int, sc: float, golden: bool, mushrooms: bool) -> Dictionary:
	return _bake(96, 112, 48, 92, func(s: PixelSurface) -> void:
		draw_tree(s, 0, 0, sc, variant, {"golden": golden, "mushrooms": mushrooms}))


func bake_pine(variant: int, sc: float) -> Dictionary:
	return _bake(96, 112, 48, 92, func(s: PixelSurface) -> void:
		draw_pine(s, 0, 0, sc, variant))


func bake_rock(variant: int, sc: float) -> Dictionary:
	return _bake(64, 64, 32, 44, func(s: PixelSurface) -> void:
		draw_rock(s, 0, 0, sc, variant))


func bake_bush(variant: int, berries: bool) -> Dictionary:
	return _bake(64, 64, 32, 48, func(s: PixelSurface) -> void:
		draw_bush(s, 0, 0, berries, variant))


func bake_herb_frames(count: int = 8) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(count):
		var t := float(i) / count * 2.0
		var d := _bake(48, 48, 24, 36, func(s: PixelSurface) -> void:
			draw_herb(s, 0, 0, t))
		out.append(d["texture"])
	return out


func bake_tent_frames() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(3):
		var t := float(i) / 1.2
		var d := _bake(128, 112, 64, 92, func(s: PixelSurface) -> void:
			draw_tent(s, 0, 0, t, true))
		out.append(d["texture"])
	return out


func bake_campfire_frames(level: int, count: int = 24) -> Dictionary:
	var frames: Array[Texture2D] = []
	var offset := Vector2(-32, -48)
	for i in range(count):
		var t := float(i) / 20.0
		var d := _bake(64, 64, 32, 48, func(s: PixelSurface) -> void:
			draw_campfire(s, 0, 0, t, level))
		frames.append(d["texture"])
		offset = d["offset"]
	return {"frames": frames, "offset": offset}


func bake_pad_frames(near: bool, count: int = 8) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(count):
		var t := float(i) / count * 2.85
		var d := _bake(64, 72, 32, 52, func(s: PixelSurface) -> void:
			draw_pad(s, 240, 0, t, near, true))
		out.append(d["texture"])
	return out


func bake_pad_built() -> Dictionary:
	return _bake(64, 72, 32, 52, func(s: PixelSurface) -> void:
		draw_pad(s, 240, 0, 0.0, false, false))


func bake_tower_arrow(level: int) -> Dictionary:
	var frames: Array[Texture2D] = []
	var offset := Vector2.ZERO
	for flap in range(2):
		var t := 0.4 if flap == 0 else 0.0
		var d := _bake(64, 96, 32, 78, func(s: PixelSurface) -> void:
			draw_tower(s, "arrow", level, t, false))
		frames.append(d["texture"])
		offset = d["offset"]
	return {"frames": frames, "offset": offset}


func bake_tower_bramble(level: int, count: int = 8) -> Dictionary:
	var frames: Array[Texture2D] = []
	var offset := Vector2(-32, -44)
	for i in range(count):
		var t := float(i) / count * 2.6
		var d := _bake(64, 64, 32, 44, func(s: PixelSurface) -> void:
			draw_tower(s, "bramble", level, t, false))
		frames.append(d["texture"])
		offset = d["offset"]
	return {"frames": frames, "offset": offset}


func bake_tower_brazier(level: int, count: int = 24) -> Dictionary:
	var frames: Array[Texture2D] = []
	var offset := Vector2(-32, -64)
	for i in range(count):
		var t := float(i) / 20.0
		var d := _bake(64, 88, 32, 68, func(s: PixelSurface) -> void:
			draw_tower(s, "brazier", level, t, false))
		frames.append(d["texture"])
		offset = d["offset"]
	return {"frames": frames, "offset": offset}


func bake_pickup(kind: String) -> Dictionary:
	return _bake(32, 32, 16, 22, func(s: PixelSurface) -> void:
		draw_pickup(s, kind, 0, 0))


func bake_arrow_projectile() -> Dictionary:
	return _bake(16, 16, 8, 8, func(s: PixelSurface) -> void:
		draw_projectile_arrow(s))


func bake_fireball_frames(count: int = 4) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(count):
		var t := float(i) / count * 0.3
		var d := _bake(24, 24, 12, 12, func(s: PixelSurface) -> void:
			draw_fireball(s, t))
		out.append(d["texture"])
	return out


# ==========================================================================
# World background
# ==========================================================================

func _draw_clearing(s: PixelSurface, rng: Rng32) -> void:
	var cx := 242.0
	var cy := 156.0
	var rx := 94.0
	var ry := 66.0
	for y in range(-int(ry), int(ry) + 1):
		var w := floori(rx * sqrt(maxf(0.0, 1.0 - (y * y) / (ry * ry))))
		var edge := absf(float(y)) / ry
		for x in range(-w, w + 1):
			var edge_x := absf(float(x)) / maxf(1.0, w)
			if edge_x > 0.82 and rng.next_float() < 0.55:
				continue
			if edge > 0.84 and rng.next_float() < 0.5:
				continue
			# Canvas2D's nested ternaries call rng twice; keep the same stream.
			var col: Color = C.dirt1
			if rng.next_float() >= 0.22:
				col = C.dirt2 if rng.next_float() < 0.5 else C.dirt3
			s.px(cx + x, cy + y, 1, 1, col)
	for _i in range(90):
		var a := rng.next_float() * Util.TAU
		var r := 22 + rng.next_float() * 34
		s.px(cx + cos(a) * r * 1.2, cy + sin(a) * r * 0.8, 2 if rng.next_float() < 0.3 else 1, 1, C.dirt1)
	for _i in range(46):
		var a := rng.next_float() * Util.TAU
		var r := rng.next_float() * 85
		s.px(cx + cos(a) * r, cy + sin(a) * r * 0.65, 1, 1, C.stone2 if rng.next_float() < 0.4 else C.dirt4)


func _draw_path(s: PixelSurface, points: Array, rng: Rng32) -> void:
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var ln := Util.dist(a.x, a.y, b.x, b.y)
		var steps := ceili(ln / 3.0)
		for step in range(steps + 1):
			var t := float(step) / steps
			var x: float = a.x + (b.x - a.x) * t
			var y: float = a.y + (b.y - a.y) * t
			var w := 7 + sin(t * 9 + i) * 2
			for _k in range(5):
				var ox := (rng.next_float() * 2 - 1) * w
				var oy := (rng.next_float() * 2 - 1) * (w * 0.45)
				var col: Color = C.dirt2
				if rng.next_float() >= 0.3:
					col = C.dirt3 if rng.next_float() < 0.5 else C.dirt4
				s.px(x + ox, y + oy, 2 if rng.next_float() < 0.15 else 1, 1, col)


func _draw_log_seat(s: PixelSurface, x: float, y: float, flip: float = 1.0) -> void:
	s.px(x - 9, y - 3, 18, 5, C.brown0)
	s.px(x - 9, y - 3, 18, 1, C.brown3)
	s.px(x - 8, y - 2, 16, 2, C.brown2)
	s.px(x - 9, y + 1, 18, 2, C.brown1)
	s.px(x + flip * 7, y - 2, 3, 3, C.brown3)
	s.px(x + flip * 8, y - 1, 1, 1, C.brown0)


func _draw_camp_details(s: PixelSurface, rng: Rng32) -> void:
	_draw_log_seat(s, 206, 174, 1)
	_draw_log_seat(s, 284, 170, -1)
	for i in range(3):
		s.line(164, 130 - i * 3, 176, 128 - i * 3, C.brown1, 2)
		s.px(165, 129 - i * 3, 2, 1, C.brown3)
		s.px(174, 128 - i * 3, 2, 1, C.brown3)
	s.px(228, 150, 8, 4, C.ink2)
	s.px(229, 149, 6, 3, C.stone2)
	s.px(230, 149, 4, 1, C.stone3)
	s.px(230, 151, 3, 1, C.cream)
	s.px(233, 151, 2, 1, C.cream)
	s.px(152, 162, 4, 6, C.stone1)
	s.px(153, 161, 3, 5, C.stone2)
	s.px(153, 162, 1, 3, C.stone3)
	for _i in range(26):
		var a := rng.next_float() * Util.TAU
		var r := 74 + rng.next_float() * 46
		var x := 242 + cos(a) * r
		var y := 156 + sin(a) * r * 0.65
		if y < 30 or y > 248 or x < 24 or x > 456:
			continue
		if rng.next_float() < 0.55:
			var color: Color = C.cream
			if rng.next_float() >= 0.5:
				color = C.gold if rng.next_float() < 0.5 else C.purple4
			s.px(x, y, 1, 1, color)
			s.px(x + 1, y + 1, 1, 1, C.green4)
			if rng.next_float() < 0.4:
				s.px(x + 2, y, 1, 1, color)
		else:
			s.line(x, y, x - 3, y - 4, C.fern)
			s.line(x, y, x + 3, y - 4, C.fern)
			s.line(x, y, x, y - 5, C.green5)


func _draw_trees_and_edge(s: PixelSurface, rng: Rng32) -> void:
	var gates := [
		Vector2(240, 0),
		Vector2(480, 150),
		Vector2(240, 270),
		Vector2(0, 150),
	]

	var blocked := func(x: float, y: float) -> bool:
		for gate in gates:
			if Util.dist(gate.x, gate.y, x, y) < 44:
				return true
		return false

	var add_tree := func(x: float, y: float, sc: float, variant: int, golden: bool = false) -> void:
		if blocked.call(x, y):
			return
		if rng.next_float() < 0.3:
			draw_pine(s, x, y, sc * 0.9, variant)
		else:
			draw_tree(s, x, y, sc, variant, {"golden": golden, "mushrooms": rng.next_float() < 0.15})

	var x := -14.0
	while x < 500.0:
		add_tree.call(x, 20 + rng.next_float() * 14, 0.85 + rng.next_float() * 0.3, int(rng.next_float() * 9), rng.next_float() < 0.12)
		add_tree.call(x + 12, 34 + rng.next_float() * 10, 0.7 + rng.next_float() * 0.25, int(rng.next_float() * 9))
		x += 26 + rng.next_float() * 10

	x = -14.0
	while x < 500.0:
		add_tree.call(x, 262 + rng.next_float() * 14, 0.9 + rng.next_float() * 0.3, int(rng.next_float() * 9), rng.next_float() < 0.1)
		x += 28 + rng.next_float() * 12

	var y := 26.0
	while y < 260.0:
		add_tree.call(-8 + rng.next_float() * 12, y, 0.9 + rng.next_float() * 0.35, int(rng.next_float() * 9), rng.next_float() < 0.08)
		add_tree.call(488 + rng.next_float() * 10, y, 0.9 + rng.next_float() * 0.35, int(rng.next_float() * 9), rng.next_float() < 0.08)
		y += 28 + rng.next_float() * 10

	for _i in range(20):
		var side := int(rng.next_float() * 4)
		var dx := 0.0
		var dy := 0.0
		if side == 0:
			dx = rng.next_float() * 480
			dy = 10 + rng.next_float() * 10
		elif side == 1:
			dx = rng.next_float() * 480
			dy = 258 + rng.next_float() * 12
		elif side == 2:
			dx = 2 + rng.next_float() * 10
			dy = 30 + rng.next_float() * 210
		else:
			dx = 468 + rng.next_float() * 10
			dy = 30 + rng.next_float() * 210
		if blocked.call(dx, dy):
			continue
		draw_tree(s, dx, dy, 0.75 + rng.next_float() * 0.2, int(rng.next_float() * 9))


func _draw_gate_marks(s: PixelSurface, rng: Rng32) -> void:
	for gate in [[240.0, 18.0], [240.0, 254.0], [18.0, 150.0], [462.0, 150.0]]:
		var gx: float = gate[0]
		var gy: float = gate[1]
		for _i in range(14):
			s.px(gx - 8 + rng.next_float() * 16, gy - 4 + rng.next_float() * 8, 1, 1, C.dirt1)
		s.px(gx - 12, gy - 5, 3, 2, C.stone1)
		s.px(gx + 10, gy + 3, 3, 2, C.stone1)


func build_world_surface(seed_value: int) -> PixelSurface:
	var rng := Rng32.new(seed_value)
	var s := PixelSurface.new(480, 270)
	s.clear(C.green1)

	for _i in range(2600):
		var x := rng.next_float() * 480
		var y := rng.next_float() * 270
		var r := rng.next_float()
		var color: Color = C.green2 if r < 0.5 else (C.green3 if r < 0.8 else C.green4)
		s.px(x, y, 2 if rng.next_float() < 0.16 else 1, 1, color)
	for _i in range(22):
		var x := rng.next_float() * 480
		var y := rng.next_float() * 270
		var rx := 8 + rng.next_float() * 22
		var ry := 4 + rng.next_float() * 10
		for _k in range(24):
			var a := rng.next_float() * Util.TAU
			var rr := rng.next_float()
			s.px(x + cos(a) * rx * rr, y + sin(a) * ry * rr, 1, 1, C.green0)
	for _i in range(60):
		var x := 20 + rng.next_float() * 440
		var y := 30 + rng.next_float() * 210
		s.px(x, y, 2 if rng.next_float() < 0.4 else 1, 1, C.dirt4 if rng.next_float() < 0.5 else C.gold3)

	_draw_clearing(s, rng)
	for lane in WorldLayout.LANES:
		_draw_path(s, lane, rng)

	for _i in range(18):
		var a := rng.next_float() * Util.TAU
		var r := 20 + rng.next_float() * 80
		var x := 242 + cos(a) * r
		var y := 156 + sin(a) * r * 0.65
		if rng.next_float() < 0.5:
			s.px(x, y, 2, 1, C.stone2)
			s.px(x, y, 1, 1, C.stone3)
		else:
			s.line(x, y, x + 3, y + 1, C.brown1)
			s.line(x + 3, y + 1, x + 5, y, C.brown1)

	_draw_camp_details(s, rng)
	# Gate marks use Math.random() in the original, so they must not consume
	# the seeded stream; use a separate deterministic RNG instead.
	_draw_gate_marks(s, Rng32.new(seed_value * 31 + 7))
	_draw_trees_and_edge(s, rng)
	return s


func bake_world_background(seed_value: int) -> ImageTexture:
	return build_world_surface(seed_value).to_texture()
