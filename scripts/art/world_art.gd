class_name WorldArt
extends RefCounted
## Native-density ground and vegetation. Everything here is authored in render
## pixels (one pixel is one screen pixel on the 960x540 surface), so the world
## matches the Aseprite actors instead of being drawn at half density.
##
## Light falls from the upper left. Shading is posterised onto palette ramps.

const W := WorldLayout.RENDER_W
const H := WorldLayout.RENDER_H

## Shared canvas and ground anchor of every baked prop of a kind.
const TREE_SIZE := Vector2i(112, 120)
const TREE_ANCHOR := Vector2i(56, 110)
const BUSH_SIZE := Vector2i(56, 44)
const BUSH_ANCHOR := Vector2i(28, 38)
const ROCK_SIZE := Vector2i(48, 34)
const ROCK_ANCHOR := Vector2i(24, 28)

const SPECIES := 4
const OAK := 0
const BIRCH := 1
const PINE := 2
const ELDER := 3

## Outline first, then shadow to light. The treeline takes the dark ramp so it
## stays the quietest area on screen and gatherable trees stand out from it.
const RAMP_NEAR := ["green0", "green2", "green3", "green4", "green5"]
const RAMP_FAR := ["green0", "green1", "green2", "green2", "green3"]
const RAMP_GOLD := ["green0", "green2", "green3", "moss", "green6"]

const CLEARING := Rect2(296, 180, 376, 264)
const PATH_HALF_WIDTH := 13.0

## The ground is the same for every seed (the lanes never move), so it is
## computed once per process and copied into each world bake.
static var _ground: PackedByteArray
static var _is_dirt: PackedByteArray


# --------------------------------------------------------------------------
# Ground
# --------------------------------------------------------------------------

## The finished ground layer as RGBA8 bytes for a 960x540 surface.
static func ground() -> PackedByteArray:
	if _ground.is_empty():
		_build_ground()
	return _ground


## True when the render pixel is worn earth rather than grass.
static func is_dirt(x: int, y: int) -> bool:
	if _is_dirt.is_empty():
		_build_ground()
	return x >= 0 and y >= 0 and x < W and y < H and _is_dirt[y * W + x] == 1


static func _noise_bytes(noise_seed: int, frequency: float) -> PackedByteArray:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = 3
	return noise.get_image(W, H).get_data()


static func _build_ground() -> void:
	var broad := _noise_bytes(41, 0.011)
	var fine := _noise_bytes(97, 0.045)
	var c := Palette.C
	var grass_dark: int = c.green1.lerp(c.green0, 0.55).to_abgr32()
	var grass: int = c.green1.to_abgr32()
	var grass_mid: int = c.green1.lerp(c.green2, 0.45).to_abgr32()
	var grass_light: int = c.green1.lerp(c.green2, 0.85).to_abgr32()
	var dirt_rim: int = c.dirt0.to_abgr32()
	var dirt_low: int = c.dirt1.to_abgr32()
	var dirt: int = c.dirt1.lerp(c.dirt2, 0.6).to_abgr32()
	var dirt_mid: int = c.dirt2.to_abgr32()
	var dirt_high: int = c.dirt2.lerp(c.dirt3, 0.55).to_abgr32()

	var out := PackedInt32Array()
	out.resize(W * H)
	_is_dirt = PackedByteArray()
	_is_dirt.resize(W * H)
	for i in range(W * H):
		var v := broad[i] * 2 + fine[i]
		out[i] = grass_dark if v < 270 else (grass if v < 420 \
			else (grass_mid if v < 520 else grass_light))

	# How far inside worn earth each pixel sits, in pixels. Paths first.
	var depth := PackedFloat32Array()
	depth.resize(W * H)
	depth.fill(-99.0)
	for lane in WorldLayout.LANES:
		for k in range(lane.size() - 1):
			_stamp_path(depth, lane[k] * WorldLayout.RENDER_SCALE,
				lane[k + 1] * WorldLayout.RENDER_SCALE)
	var centre := CLEARING.get_center()
	var half := CLEARING.size / 2.0
	for y in range(int(CLEARING.position.y) - 12, int(CLEARING.end.y) + 12):
		var ny := (y - centre.y) / half.y
		for x in range(int(CLEARING.position.x) - 12, int(CLEARING.end.x) + 12):
			var nx := (x - centre.x) / half.x
			var inside := (1.0 - sqrt(nx * nx + ny * ny)) * half.y
			var i := y * W + x
			if inside > depth[i]:
				depth[i] = inside

	for i in range(W * H):
		if depth[i] < -12.0:
			continue
		var d := depth[i] + (fine[i] - 128) * 0.075
		if d <= 0.0:
			continue
		_is_dirt[i] = 1
		if d < 2.0:
			out[i] = dirt_rim
		elif d < 6.0:
			out[i] = dirt_low
		else:
			# Trodden middles are lighter than the edges.
			var v := fine[i] + broad[i] * 0.5 + minf(d, 60.0) * 0.6
			out[i] = dirt_low if v < 135.0 else (dirt if v < 195.0 \
				else (dirt_mid if v < 255.0 else dirt_high))
	_ground = out.to_byte_array()


static func _stamp_path(depth: PackedFloat32Array, a: Vector2, b: Vector2) -> void:
	var reach := PATH_HALF_WIDTH + 12.0
	var ab := b - a
	var len2 := maxf(1.0, ab.length_squared())
	for y in range(maxi(0, int(minf(a.y, b.y) - reach)), mini(H, int(maxf(a.y, b.y) + reach))):
		for x in range(maxi(0, int(minf(a.x, b.x) - reach)), mini(W, int(maxf(a.x, b.x) + reach))):
			var t := clampf(((x - a.x) * ab.x + (y - a.y) * ab.y) / len2, 0.0, 1.0)
			var dx := x - a.x - ab.x * t
			var dy := y - a.y - ab.y * t
			var d := PATH_HALF_WIDTH - sqrt(dx * dx + dy * dy)
			var i := y * W + x
			if d > depth[i]:
				depth[i] = d


## Seeded dressing on top of the ground: grass tufts, ferns, flowers, pebbles.
static func scatter(s: PixelSurface, rng: Rng32) -> void:
	var c := Palette.C
	for _i in range(150):
		# Tufts grow in patches, never as an even speckle.
		var px := rng.next_float() * W
		var py := rng.next_float() * H
		for _k in range(2 + int(rng.next_float() * 4)):
			var x := int(px + (rng.next_float() - 0.5) * 34)
			var y := int(py + (rng.next_float() - 0.5) * 18)
			if not is_dirt(x, y):
				_tuft(s, x, y, c.green2, c.green3)
	# Grass leaning over the clearing's rim breaks the outline.
	var centre := CLEARING.get_center()
	for i in range(110):
		var a := (i + rng.next_float()) / 110.0 * Util.TAU
		var reach := 1.0 + rng.next_float() * 0.05
		_tuft(s, int(centre.x + cos(a) * CLEARING.size.x * 0.5 * reach),
			int(centre.y + sin(a) * CLEARING.size.y * 0.5 * reach) + 2, c.green2, c.green4)
	for _i in range(26):
		var x := int(rng.next_float() * W)
		var y := int(rng.next_float() * H)
		if not is_dirt(x, y):
			_fern(s, x, y)
	for _i in range(16):
		var px := rng.next_float() * W
		var py := rng.next_float() * H
		var petal: Color = [c.cream2, c.gold2, c.purple4][int(rng.next_float() * 3)]
		for _k in range(3 + int(rng.next_float() * 3)):
			var x := int(px + (rng.next_float() - 0.5) * 26)
			var y := int(py + (rng.next_float() - 0.5) * 14)
			if not is_dirt(x, y):
				s.px(x, y - 1, 1, 4, c.green3)
				s.px(x - 1, y - 3, 3, 1, petal)
				s.px(x, y - 4, 1, 3, petal)
	for _i in range(420):
		var x := int(rng.next_float() * W)
		var y := int(rng.next_float() * H)
		if is_dirt(x, y) and is_dirt(x + 4, y + 2):
			s.px(x, y, 4, 3, c.dirt0)
			s.px(x, y - 1, 3, 3, c.stone1)
			s.px(x, y - 1, 2, 1, c.stone2)


static func _tuft(s: PixelSurface, x: int, y: int, low: Color, high: Color) -> void:
	s.px(x - 3, y - 2, 1, 2, low)
	s.px(x - 2, y - 1, 5, 1, low)
	s.px(x - 1, y - 5, 1, 5, low)
	s.px(x + 1, y - 4, 1, 4, high)
	s.px(x + 3, y - 3, 1, 2, high)
	s.px(x, y - 6, 1, 3, high)


static func _fern(s: PixelSurface, x: int, y: int) -> void:
	var c := Palette.C
	for side: int in [-1, 1]:
		for i in range(8):
			var fx: int = x + side * (i + 1)
			var fy := y - 6 + absi(i - 3)
			s.px(fx, fy, 1, 1, c.green4)
			if i % 2 == 0:
				s.px(fx, fy + 1, 1, 2, c.green3)
	s.line(x, y, x, y - 9, c.green3)
	s.px(x, y - 10, 1, 2, c.fern)


# --------------------------------------------------------------------------
# Vegetation and rock
# --------------------------------------------------------------------------

## One tree on the shared `TREE_SIZE` canvas, standing on `TREE_ANCHOR`.
## `species` picks the silhouette: round oak, slim birch, pine or broad elder.
static func tree(species: int, size: float, ramp: Array, seed_value: int = 1) -> PixelSurface:
	var s := PixelSurface.new(TREE_SIZE.x, TREE_SIZE.y)
	var c := Palette.C
	var gx := float(TREE_ANCHOR.x)
	var gy := float(TREE_ANCHOR.y)
	s.alpha = 0.3
	s.ellipse(gx, gy, (18.0 if species == BIRCH else 27.0) * size, 8.0 * size, c.black)
	s.alpha = 1.0

	var trunk_h := {OAK: 40.0, BIRCH: 48.0, PINE: 18.0, ELDER: 40.0}[species] * size as float
	var trunk_w := {OAK: 9.0, BIRCH: 5.0, PINE: 7.0, ELDER: 12.0}[species] * size as float
	var bark: Array = [c.brown0, c.brown1, c.brown2]
	if species == BIRCH:
		# Pale bark only up close; in the treeline it would out-shine the camp.
		bark = [c.stone1, c.cream3, c.cream2] if ramp == RAMP_NEAR else [c.stone0, c.stone1, c.stone2]
	for i in range(int(trunk_h)):
		# The base flares into roots.
		var w := roundf(trunk_w + maxf(0.0, 6.0 - i) * (0.6 if species == BIRCH else 1.4))
		var left := gx - floorf(w / 2.0)
		s.px(left - 1, gy - i, w + 2, 1, c.ink)
		s.px(left, gy - i, w, 1, bark[0])
		s.px(left, gy - i, ceilf(w * 0.65), 1, bark[1])
		s.px(left + 1, gy - i, maxf(1.0, floorf(w * 0.2)), 1, bark[2])
		if species == BIRCH and i % 9 == 4:
			s.px(left, gy - i, ceilf(w * 0.6), 2, c.ink3)

	if species == PINE:
		_pine_needles(s, gx, gy, size, ramp, seed_value)
	else:
		var blobs := {
			OAK: [[-17, -52, 19], [17, -54, 20], [0, -70, 23], [-1, -48, 22]],
			BIRCH: [[-5, -56, 14], [6, -66, 14], [-3, -80, 14], [2, -92, 9]],
			ELDER: [[-29, -44, 16], [28, -47, 17], [-15, -60, 19], [14, -63, 20], [0, -47, 18]],
		}[species] as Array
		_leaf_mass(s, gx, gy, size, blobs, ramp, seed_value)
	return s


## A berry bush, with or without fruit.
static func bush(berries: bool, seed_value: int) -> PixelSurface:
	var s := PixelSurface.new(BUSH_SIZE.x, BUSH_SIZE.y)
	var c := Palette.C
	s.alpha = 0.28
	s.ellipse(BUSH_ANCHOR.x, BUSH_ANCHOR.y, 21, 5, c.black)
	s.alpha = 1.0
	_leaf_mass(s, BUSH_ANCHOR.x, BUSH_ANCHOR.y, 1.0,
		[[-11, -11, 11], [11, -12, 12], [0, -19, 13], [0, -9, 10]], RAMP_NEAR, seed_value)
	if berries:
		# Three-lobe clusters keep the read when hue is lost.
		var rng := Rng32.new(seed_value * 23 + 3)
		for spot in [[-13, -13], [-2, -21], [10, -16], [1, -9], [15, -8]]:
			var x: float = BUSH_ANCHOR.x + spot[0] + roundf(rng.next_float() * 2)
			var y: float = BUSH_ANCHOR.y + spot[1] + roundf(rng.next_float() * 2)
			for lobe in [[0, 0], [3, 1], [1, 3]]:
				s.px(x + lobe[0] - 1, y + lobe[1] - 1, 4, 4, c.red3)
			for lobe in [[0, 0], [3, 1], [1, 3]]:
				s.px(x + lobe[0], y + lobe[1], 2, 2, c.red)
				s.px(x + lobe[0], y + lobe[1], 1, 1, c.eyeGlow)
	return s


## A faceted boulder. `small` is the half-mined size.
static func rock(small: bool, seed_value: int) -> PixelSurface:
	var s := PixelSurface.new(ROCK_SIZE.x, ROCK_SIZE.y)
	var c := Palette.C
	var gx := ROCK_ANCHOR.x
	var gy := ROCK_ANCHOR.y
	var size := 0.72 if small else 1.0
	var rng := Rng32.new(seed_value * 51 + 7)
	var lean := (rng.next_float() - 0.5) * 8.0
	s.alpha = 0.3
	s.ellipse(gx, gy, 20 * size, 5 * size, c.black)
	s.alpha = 1.0
	var tall := int(21 * size)
	for i in range(tall):
		var up := float(i) / tall
		var half := roundf(17.0 * size * sqrt(1.0 - up * up * 0.82))
		var cx := roundf(gx + lean * up)
		var y := gy + 2 - i
		var top := i == tall - 1
		s.px(cx - half - 1, y, half * 2 + 2, 1, c.ink)
		if top:
			continue
		# Three planes: lit top, mid face, shadowed right side.
		var ridge := roundf(half * (0.35 - up * 0.5))
		s.px(cx - half, y, half * 2, 1, c.stone1)
		s.px(cx - half, y, half + ridge, 1, c.stone2)
		if up > 0.55:
			s.px(cx - half, y, half * 1.35, 1, c.stone3)
		if up > 0.82:
			s.px(cx - half + 1, y, half * 0.8, 1, c.stone4)
	s.line(gx - 5, gy - 9 * size, gx - 1, gy - 3, c.stone0)
	s.line(gx - 1, gy - 3, gx - 3, gy + 1, c.stone0)
	for _i in range(5):
		s.px(gx - 13 * size + rng.next_float() * 22 * size, gy - 1 - rng.next_float() * 3, 3, 1, c.moss)
	return s


## Shades a union of blobs as one leafy body: clumped edges, light from the
## upper left, one ink-dark outline round the whole mass.
static func _leaf_mass(s: PixelSurface, gx: float, gy: float, size: float, blobs: Array,
		ramp: Array, seed_value: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value * 131 + 17
	noise.frequency = 0.17
	noise.fractal_octaves = 2
	var colors: Array[Color] = []
	for key in ramp:
		colors.append(Palette.C[key])
	var top := 0.0
	var bottom := -999.0
	for b in blobs:
		top = minf(top, (b[1] - b[2]) * size)
		bottom = maxf(bottom, (b[1] + b[2]) * size)

	var level := PackedByteArray()
	level.resize(s.width * s.height)
	for y in range(1, s.height - 1):
		for x in range(1, s.width - 1):
			var n := noise.get_noise_2d(x, y)
			var best := 0.0
			var light := 0.0
			for b in blobs:
				var r: float = b[2] * size * (1.0 + n * 0.28)
				var dx: float = (x - gx - b[0] * size) / r
				var dy: float = (y - gy - b[1] * size) / r
				var inside := 1.0 - dx * dx - dy * dy
				if inside > best:
					best = inside
					light = -dx * 0.45 - dy * 0.75
			if best <= 0.0:
				continue
			var fall := (y - gy - top) / maxf(1.0, bottom - top)
			var v := light + n * 0.75 + 0.3 - fall * 0.65
			level[y * s.width + x] = 2 if v < -0.12 else (3 if v < 0.32 else (4 if v < 0.72 else 5))
	_paint_levels(s, level, colors)


## One unbroken vertical mass, needle-edged. No tiers: courses mean "built"
## (art bible section 3), and that is how a pine differs from a tower at night.
static func _pine_needles(s: PixelSurface, gx: float, gy: float, size: float, ramp: Array,
		seed_value: int) -> void:
	var colors: Array[Color] = []
	for key in ramp:
		colors.append(Palette.C[key])
	var noise := FastNoiseLite.new()
	noise.seed = seed_value * 977 + 13
	noise.frequency = 0.13
	noise.fractal_octaves = 3
	var level := PackedByteArray()
	level.resize(s.width * s.height)
	var height := int(88 * size)
	for i in range(height):
		var y := int(gy) - 12 - height + i
		if y < 1:
			continue
		var along := float(i) / height
		var half := (2.0 + along * 20.0) * size
		# Each side frays on its own, so needles never line up into a course.
		var fray := 9.0 * size * (0.3 + along)
		var left := maxi(0, int(half + noise.get_noise_2d(i * 2.2, 0.0) * fray))
		var right := maxi(0, int(half + noise.get_noise_2d(i * 2.2, 500.0) * fray))
		for dx in range(-left, right + 1):
			var side := dx / maxf(1.0, half)
			# Long vertical clumps: sampled three times finer across than down.
			var clump := noise.get_noise_2d(dx * 2.4, i * 0.8 + 900.0)
			var v := 0.22 - side * 0.5 + clump * 1.1 - along * 0.2
			level[y * s.width + int(gx) + dx] = \
				2 if v < -0.2 else (3 if v < 0.22 else (4 if v < 0.62 else 5))
	_paint_levels(s, level, colors)


## Writes `level` (0 empty, 2..5 ramp steps) and outlines the filled area.
static func _paint_levels(s: PixelSurface, level: PackedByteArray, colors: Array[Color]) -> void:
	var w := s.width
	for y in range(1, s.height - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if level[i] > 0:
				s.px(x, y, 1, 1, colors[level[i] - 1])
			elif level[i - 1] > 0 or level[i + 1] > 0 or level[i - w] > 0 or level[i + w] > 0:
				s.px(x, y, 1, 1, colors[0])
