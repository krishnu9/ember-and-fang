class_name ArtBuilder
extends RefCounted
## Ports the original `art.js` routines off the Canvas2D context and onto
## PixelSurface, producing runtime textures for Sprite2D / AnimatedSprite2D.
##
## Every function here mirrors the original drawing code, so the look stays
## identical without shipping a single image asset.

var C: Dictionary = Palette.C

## Render-pixel scale applied to 480x270 authoring coordinates as they are written.
const RS := WorldLayout.RENDER_SCALE


## Converts an authoring coordinate to render pixels before it reaches the surface.
## The value is rounded in simulation units first, which is where the retired
## `scale()` transform rounded it, so the baked picture stays identical.
static func _r(v: float) -> float:
	return RS * roundf(v)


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


# ==========================================================================
# Props
# ==========================================================================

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


func draw_tent(s, x: float, y: float, t: float = 0.0, sleeping: bool = true, level: int = 0) -> void:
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

	if level >= 1:
		# Reinforced ridge: crossed poles over the roof, capped in gold.
		s.line(-24, -14, 20, -34, C.brown1, 2)
		s.line(24, -14, -20, -34, C.brown1, 2)
		s.px(-26, -31, 2, 3, C.gold2)
		s.px(24, -31, 2, 3, C.gold2)
		for i in range(3):
			s.px(-6 + i * 6, -22 - i * 2, 2, 2, C.stone3)
	if level >= 2:
		# Fur trim along the base and the opening, and a gold finial.
		s.px(-27, -4, 54, 3, C.cream3)
		s.px(-25, -5, 50, 2, C.cream2)
		for i in range(7):
			s.px(-24 + i * 8, -6, 2, 2, C.cream)
		s.px(-9, -20, 2, 6, C.cream3)
		s.px(7, -20, 2, 6, C.cream3)
		s.px(-2, -49, 5, 3, C.gold2)
		s.px(-1, -50, 3, 2, C.gold)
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

	if level >= 1:
		# Sharpened stakes ring the fire once the camp has been stoked.
		for i in range(10):
			var a := (float(i) / 10.0) * Util.TAU + 0.3
			var sx := cos(a) * 15.0
			var sy := sin(a) * 6.0 + 1.0
			s.px(sx - 2, sy - 3, 3, 3, C.brown1 if i % 2 == 0 else C.brown2)
			s.px(sx, sy - 4, 2, 3, C.brown4 if i % 2 == 0 else C.brown3)
	if level >= 2:
		# Pennants flank the firepit.
		for side in [-1, 1]:
			var pole_x: float = side * 22.0
			s.px(pole_x, -30, 1, 30, C.brown0)
			s.px(pole_x + (1.0 if side > 0 else -8.0), -30, 7, 4, C.blue2)
			s.px(pole_x + (1.0 if side > 0 else -8.0), -30, 7, 1, C.blue3)
	if level >= 3:
		# A carved totem watches over the camp.
		s.px(-4, -44, 8, 28, C.brown1)
		s.px(-3, -44, 6, 28, C.brown2)
		s.px(-5, -44, 10, 5, C.brown0)
		s.px(-4, -43, 8, 3, C.blue2)
		s.px(-2, -42, 2, 2, C.ink)
		s.px(1, -42, 2, 2, C.gold)
		s.px(-6, -36, 12, 3, C.stone2)
		s.px(-5, -35, 10, 1, C.stone3)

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


## A pulsing gold ring on ground the player may build on. `under` marks the spot
## beneath the dog, drawn brighter and filled so the choice reads at a glance.
func draw_build_marker(s, x: float, y: float, t: float, under: bool = false) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	var pulse := 0.5 + 0.5 * sin(t * 3.0 + x * 0.17)
	if under:
		s.alpha = 0.28 + pulse * 0.2
		s.ellipse(0, 0, 11, 4, C.gold)
	s.alpha = (0.8 if under else 0.5) + pulse * 0.2
	for i in range(20):
		var a := (float(i) / 20.0) * Util.TAU
		s.px(roundf(cos(a) * 9.0), roundf(sin(a) * 3.8), 1, 1,
			C.cream if under else C.gold)
	# A small core keeps a lone marker readable against the forest floor.
	s.alpha = 0.45 + pulse * 0.3
	s.px(-1, -1, 3, 2, C.cream3 if under else C.gold2)
	s.alpha = 1.0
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
		"wood":
			s.px(-4, -2, 8, 3, C.brown0)
			s.px(-4, -2, 8, 1, C.brown2)
			s.px(-1, -2, 2, 3, C.brown3)
			s.px(-4, -3, 2, 1, C.brown3)
	s.pop()


## Draw a resource node at its current state (mirrors world.js drawNode).
## Ground ring on the node the dog can interact with. A ring of dots fills with
## gather progress, so a tap visibly commits and decorative trees stay unmarked.
func draw_gather_ring(s, x: float, y: float, t: float, progress: float = 0.0) -> void:
	s.push()
	s.translate(roundf(x), roundf(y))
	var lit := int(ceil(clampf(progress, 0.0, 1.0) * 12.0))
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	for i in range(12):
		var a := (float(i) / 12.0) * Util.TAU
		var rx := roundf(cos(a) * 11.0)
		var ry := roundf(sin(a) * 4.0)
		if i < lit:
			s.px(rx, ry, 1, 1, C.cream)
		else:
			s.alpha = 0.3 + pulse * 0.25
			s.px(rx, ry, 1, 1, C.gold2)
	s.alpha = 1.0
	s.pop()


## Draws the parts of a gathering node that are not baked sprites: stumps,
## rubble, the animated herb and the hover pip. `ArtLibrary.node_sprite` owns the
## standing trees, rocks and bushes.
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
		"stone":
			if depleted:
				s.px(x - 5, y - 3, 10, 3, C.stone1)
				s.px(x - 4, y - 3, 7, 2, C.stone2)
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


func draw_tent_node(s, x: float, y: float, t: float, level: int = 0) -> void:
	draw_tent(s, x, y, t, true, level)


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

func bake_herb_frames(count: int = 8) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(count):
		var t := float(i) / count * 2.0
		var d := _bake(48, 48, 24, 36, func(s: PixelSurface) -> void:
			draw_herb(s, 0, 0, t))
		out.append(d["texture"])
	return out


func bake_tent_frames(level: int = 0) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(3):
		var t := float(i) / 1.2
		var d := _bake(128, 112, 64, 92, func(s: PixelSurface) -> void:
			draw_tent(s, 0, 0, t, true, level))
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

func _draw_log_seat(s: PixelSurface, x: float, y: float, flip: float = 1.0) -> void:
	s.px(_r(x - 9), _r(y - 3), _r(18), _r(5), C.brown0)
	s.px(_r(x - 9), _r(y - 3), _r(18), _r(1), C.brown3)
	s.px(_r(x - 8), _r(y - 2), _r(16), _r(2), C.brown2)
	s.px(_r(x - 9), _r(y + 1), _r(18), _r(2), C.brown1)
	s.px(_r(x + flip * 7), _r(y - 2), _r(3), _r(3), C.brown3)
	s.px(_r(x + flip * 8), _r(y - 1), _r(1), _r(1), C.brown0)


func _draw_camp_details(s: PixelSurface) -> void:
	_draw_log_seat(s, 206, 174, 1)
	_draw_log_seat(s, 284, 170, -1)
	for i in range(3):
		s.line(_r(164), _r(130 - i * 3), _r(176), _r(128 - i * 3), C.brown1, _r(2))
		s.px(_r(165), _r(129 - i * 3), _r(2), _r(1), C.brown3)
		s.px(_r(174), _r(128 - i * 3), _r(2), _r(1), C.brown3)
	s.px(_r(228), _r(150), _r(8), _r(4), C.ink2)
	s.px(_r(229), _r(149), _r(6), _r(3), C.stone2)
	s.px(_r(230), _r(149), _r(4), _r(1), C.stone3)
	s.px(_r(230), _r(151), _r(3), _r(1), C.cream)
	s.px(_r(233), _r(151), _r(2), _r(1), C.cream)
	s.px(_r(152), _r(162), _r(4), _r(6), C.stone1)
	s.px(_r(153), _r(161), _r(3), _r(5), C.stone2)
	s.px(_r(153), _r(162), _r(1), _r(3), C.stone3)


## Dark treeline round the map edge, thinned at the gates. Painted back to front
## so nearer trees overlap farther ones.
func _draw_treeline(s: PixelSurface, rng: Rng32) -> void:
	var gates := [Vector2(240, 0), Vector2(480, 150), Vector2(240, 270), Vector2(0, 150)]
	# [x, y] ground points in simulation units.
	var spots: Array = []
	var x := -14.0
	while x < 500.0:
		spots.append([x, 18 + rng.next_float() * 12])
		spots.append([x + 13, 33 + rng.next_float() * 9])
		x += 25 + rng.next_float() * 9
	x = -14.0
	while x < 500.0:
		spots.append([x, 264 + rng.next_float() * 12])
		spots.append([x + 14, 280 + rng.next_float() * 10])
		x += 27 + rng.next_float() * 11
	var y := 40.0
	while y < 262.0:
		spots.append([-6 + rng.next_float() * 12, y])
		spots.append([476 + rng.next_float() * 12, y])
		y += 22 + rng.next_float() * 9
	spots.sort_custom(func(a, b) -> bool: return a[1] < b[1])

	var canvas := s.to_image()
	for spot in spots:
		var ground := Vector2(spot[0], spot[1])
		# Draw the variety before the gate test, so a gate never shifts the rest.
		var roll := rng.next_float()
		var small := rng.next_float() < 0.45
		var golden := rng.next_float() < 0.05
		if gates.any(func(gate: Vector2) -> bool: return gate.distance_to(ground) < 40.0):
			continue
		var species := WorldArt.PINE if roll < 0.4 else (WorldArt.OAK if roll < 0.66 \
			else (WorldArt.ELDER if roll < 0.88 else WorldArt.BIRCH))
		var img := _treeline_image(species, small, golden and species != WorldArt.PINE)
		canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i(ground * RS) - WorldArt.TREE_ANCHOR)
	s.data = canvas.get_data()


## Treeline sprites repeat across every bake, so each is painted once.
static var _treeline_cache: Dictionary = {}


func _treeline_image(species: int, small: bool, golden: bool) -> Image:
	var key := [species, small, golden]
	if not _treeline_cache.has(key):
		_treeline_cache[key] = WorldArt.tree(species, 0.84 if small else 1.0,
			WorldArt.RAMP_GOLD if golden else WorldArt.RAMP_FAR, species * 5 + int(small)).to_image()
	return _treeline_cache[key]


## The whole static world at 960x540: ground, dressing, camp furniture, trees.
func build_world_surface(seed_value: int) -> PixelSurface:
	var rng := Rng32.new(seed_value)
	var s := PixelSurface.new(WorldLayout.RENDER_W, WorldLayout.RENDER_H)
	s.data = WorldArt.ground().duplicate()
	WorldArt.scatter(s, rng)
	_draw_camp_details(s)
	_draw_treeline(s, rng)
	return s


func bake_world_background(seed_value: int) -> ImageTexture:
	return build_world_surface(seed_value).to_texture()
