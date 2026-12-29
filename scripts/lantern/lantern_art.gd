class_name LanternArt
extends RefCounted
## Loads the lantern game's sprites and their white hit-flash copies once.

const DIR := "res://assets/lantern/"
const SPIDER_FOOT := {"boss": Vector2(58, 94), "snuffer": Vector2(27, 38)}
const CLING_FOOT := Vector2(28, 52)
const FACES := {"crawler": Vector2(10, -14), "runner": Vector2(5, -22), "armored": Vector2(15, -11),
	"weaver": Vector2(8, -12), "spitter": Vector2(8, -15), "snuffer": Vector2(9, -9), "boss": Vector2(18, -35)}
const TOWER_FOOT := Vector2(44, 110)
## The row of each level's picture where the bowl starts and the flame ends.
const BRAZIER_RIM: Array[int] = [69, 65, 64]
## Seconds each of the three pictures after a shot is shown.
const SHOT_FRAME := 0.09
## Between the eyes of each owl, by level, from the foot.
const OWL_EYES := [[Vector2(1, -70)], [Vector2(-15, -60), Vector2(17, -74)], [Vector2(-19, -57), Vector2(1, -79), Vector2(23, -65)]]
## What each kind shows in the dark: squares of light, measured from its face.
## They differ in shape and number, so a spider can be told apart before it is lit.
const EYES := {
	"crawler": [Rect2(-4, -1, 3, 3), Rect2(2, -1, 3, 3)],
	"runner": [Rect2(-8, 0, 5, 2), Rect2(3, 0, 5, 2)],
	"armored": [Rect2(-6, 0, 12, 3)],
	"weaver": [Rect2(-1, -5, 3, 3), Rect2(-5, 1, 3, 3), Rect2(3, 1, 3, 3)],
	"spitter": [Rect2(-1, -3, 6, 6), Rect2(-6, 0, 2, 2)],
	"snuffer": [Rect2(-4, -3, 3, 3), Rect2(2, -3, 3, 3), Rect2(-3, 2, 2, 2), Rect2(2, 2, 2, 2)],
	"boss": [Rect2(-7, -4, 5, 5), Rect2(2, -5, 6, 6), Rect2(-3, 3, 3, 3), Rect2(4, 3, 4, 4)],
}
## A spitter is half way up until this many seconds of its wind-up are left.
const REAR_UP := 0.65

static var _cache: Dictionary = {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load(DIR + name + ".png")
	return _cache[name]


static func white(name: String) -> Texture2D:
	var key := name + "#"
	if not _cache.has(key):
		var img: Image = tex(name).get_image().duplicate()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				img.set_pixel(x, y, Color(1, 1, 1, 1.0 if img.get_pixel(x, y).a > 0.0 else 0.0))
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## The upper edges of a picture in white, for a thin line of moonlight on it.
static func rim(name: String) -> Texture2D:
	var key := name + "^"
	if not _cache.has(key):
		var img: Image = tex(name).get_image().duplicate()
		img.convert(Image.FORMAT_RGBA8)
		var edge := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.0 and (y == 0 or img.get_pixel(x, y - 1).a == 0.0 or x == 0 or img.get_pixel(x - 1, y).a == 0.0):
					edge.set_pixel(x, y, Color.WHITE)
		_cache[key] = ImageTexture.create_from_image(edge)
	return _cache[key]


## Draws `name` with `foot` of the picture on `at`, mirrored about the foot.
static func stamp(ci: CanvasItem, t: Texture2D, at: Vector2, foot: Vector2, flip := false, tint := Color.WHITE) -> void:
	at = at.round()
	if flip:
		ci.draw_set_transform(at, 0.0, Vector2(-1, 1))
	else:
		ci.draw_set_transform(at)
	ci.draw_texture(t, -foot, tint)
	ci.draw_set_transform(Vector2.ZERO)


static func shadow(ci: CanvasItem, at: Vector2, rx: float, ry: float) -> void:
	ci.draw_set_transform(at.round(), 0.0, Vector2(1.0, ry / rx))
	ci.draw_circle(Vector2.ZERO, rx, Color(0.05, 0.08, 0.1, 0.32))
	ci.draw_set_transform(Vector2.ZERO)


static func pip_frame(p: LanternGame.Pip) -> String:
	if p.ko > 0.0:
		return "pip/ko_0"
	if p.bite_time > 0.0:
		return "pip/bite_%d" % clampi(int((0.26 - p.bite_time) / 0.065), 0, 3)
	if p.bark_time > 0.0:
		return "pip/bark_%d" % clampi(int((0.45 - p.bark_time) / 0.15), 0, 2)
	if p.moving:
		return "pip/run_%d" % (int(p.clock * 13.0) % 6)
	return "pip/idle_%d" % [0, 0, 1, 2, 2, 1, 0, 3][int(p.clock * 4.0) % 8]


## The spot of the picture that stands on the spider's position.
static func foe_foot(f: LanternGame.Foe) -> Vector2:
	return CLING_FOOT if f.clinging else SPIDER_FOOT.get(f.type, Vector2(33, 46))


## Where the eyes are, from the feet. They rise with a spitter that rears back.
static func face(f: LanternGame.Foe) -> Vector2:
	if f.clinging:
		return Vector2(0, -9)
	if f.windup > 0.0:
		return Vector2(8, -25) if f.windup > REAR_UP else Vector2(7, -33)
	return FACES[f.type]


static func foe_frame(f: LanternGame.Foe, t: float) -> String:
	if f.clinging:
		return "spiders/snuffer_cling_%d" % (int(t * 3.0 + f.seed) % 2)
	if f.lunge > 0.0:
		return "spiders/spitter_spit_2"
	if f.windup > 0.0:
		return "spiders/spitter_spit_%d" % (0 if f.windup > REAR_UP else 1)
	var rate := {"runner": 16.0, "armored": 6.0, "spitter": 8.0, "boss": 5.0}.get(f.type, 10.0) as float
	return "spiders/%s_%d" % [f.type, 0 if f.stun > 0.0 else int(t * rate + f.seed) % 4]


static func tower_frame(p: LanternGame.Post, t: float) -> String:
	var name := "towers/%s_%d_" % [p.type, p.level]
	if p.smother >= 0.5:
		return name + "cold"
	if p.beaming:
		return name + "on"
	if p.since_shot < SHOT_FRAME * 3.0:
		return name + "shoot_%d" % int(p.since_shot / SHOT_FRAME)
	# Webbed towers hold still.
	return name + str(0 if p.web > 0.0 else int(t * (4.0 if p.type in ["bramble", "lantern"] else 8.0) + p.pos.x) % 4)
