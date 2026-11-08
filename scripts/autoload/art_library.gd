extends Node
## Loads the Aseprite-made sprites in assets/sprites and caches them. Sprites
## are authored at native 2x for the 960x540 render surface; gameplay still
## works in 480x270 simulation units.
## Props, the world background and the UI icons are still generated in code.
##
## Rebuild the sprite files with ./tools/aseprite/build.sh

const SPRITE_DIR := "res://assets/sprites/"

## Ground point of each tower sprite inside its canvas.
const TOWER_ANCHORS := {
	"arrow": Vector2(32, 78),
	"bramble": Vector2(32, 44),
	"brazier": Vector2(32, 68),
}

## Ground point of Sir Rowan inside his sprite canvas (native 2x pixels).
const ROWAN_ANCHOR := Vector2(24, 52)

var art: ArtBuilder

var dog_idle: Texture2D
var rabbit: Texture2D
var rabbit_white: Texture2D

## type -> Array[Texture2D]
var spiders: Dictionary = {}
var icons: Dictionary = {}

var _dog: Dictionary = {}
var _dog_white: Dictionary = {}
var _spiders_white: Dictionary = {}
var _towers: Dictionary = {}
## Rowan's sequences are optional: the procedural drawing is a fallback.
var _rowan: Dictionary = {}

var _vignette: Texture2D = null
var _glow: Texture2D = null


func _ready() -> void:
	art = ArtBuilder.new()

	_dog["idle"] = _seq("dog/idle_")
	_dog["run"] = _seq("dog/run_")
	for k in _dog:
		_dog_white[k] = _whites(_dog[k])
	dog_idle = _dog["idle"][0]

	rabbit = _seq("rabbit/idle_")[0]
	rabbit_white = _white(rabbit)

	for type in ["crawler", "runner", "armored", "boss"]:
		spiders[type] = _seq("spiders/%s_" % type)
		_spiders_white[type] = _whites(spiders[type])

	icons = art.make_all_icons()


func bake_world(seed_value: int) -> Texture2D:
	return art.bake_world_background(seed_value)


func dog_frame(moving: bool, frame: int) -> Texture2D:
	var frames: Array = _dog["run" if moving else "idle"]
	return frames[frame % frames.size()]


func dog_frame_white(moving: bool, frame: int) -> Texture2D:
	var frames: Array = _dog_white["run" if moving else "idle"]
	return frames[frame % frames.size()]


func spider(type: String, frame: int) -> Texture2D:
	var frames: Array = spiders.get(type, spiders["crawler"])
	return frames[frame % frames.size()]


func spider_white(type: String, frame: int) -> Texture2D:
	var frames: Array = _spiders_white.get(type, _spiders_white["crawler"])
	return frames[frame % frames.size()]


func tower_frames(type: String, level: int) -> Array[Texture2D]:
	var key := "%s%d" % [type, level]
	if not _towers.has(key):
		_towers[key] = _seq("tower_%s/lv%d_" % [type, level])
	var frames: Array[Texture2D] = _towers[key]
	return frames


## Sir Rowan's frames for a named sequence (idle, walk, work, asleep, carry).
## Returns an empty array when the sprite is missing so the caller can fall back
## to the procedural drawing.
func rowan_frames(state: String) -> Array[Texture2D]:
	if not _rowan.has(state):
		_rowan[state] = _seq_optional("rowan/%s_" % state)
	var frames: Array[Texture2D] = _rowan[state]
	return frames


## Screen vignette used by the title and end screens (480x270; FxView stretches
## it to the 2x render surface).
func vignette() -> Texture2D:
	if _vignette != null:
		return _vignette
	var img := Image.create_empty(480, 270, false, Image.FORMAT_RGBA8)
	var data := img.get_data()
	for y in range(270):
		for x in range(480):
			var d := sqrt(pow(x - 240.0, 2) + pow(y - 130.0, 2))
			var t := clampf((d - 70.0) / (280.0 - 70.0), 0.0, 1.0)
			var i := (y * 480 + x) * 4
			data[i] = 5
			data[i + 1] = 4
			data[i + 2] = 10
			data[i + 3] = int(round(0.75 * t * 255.0))
	img.set_data(480, 270, false, Image.FORMAT_RGBA8, data)
	_vignette = ImageTexture.create_from_image(img)
	return _vignette


## Soft radial white mask, tinted per light for the warm fire glow.
func glow() -> Texture2D:
	if _glow != null:
		return _glow
	var size := 96
	var radius := 47.0
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var data := img.get_data()
	var center := size / 2.0
	for y in range(size):
		for x in range(size):
			var d := sqrt(pow(x - center + 0.5, 2) + pow(y - center + 0.5, 2))
			var t := clampf(1.0 - d / radius, 0.0, 1.0)
			var i := (y * size + x) * 4
			data[i] = 255
			data[i + 1] = 255
			data[i + 2] = 255
			data[i + 3] = int(round(t * t * 255.0))
	img.set_data(size, size, false, Image.FORMAT_RGBA8, data)
	_glow = ImageTexture.create_from_image(img)
	return _glow


# --------------------------------------------------------------------------
# Sprite file loading
# --------------------------------------------------------------------------

## Loads prefix0.png, prefix1.png, ... until the sequence stops.
func _seq(prefix: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(64):
		var path := "%s%s%d.png" % [SPRITE_DIR, prefix, i]
		if not ResourceLoader.exists(path):
			break
		out.append(load(path))
	assert(not out.is_empty(), "missing sprite sequence: " + prefix)
	return out


## Same as `_seq` but tolerates a missing sequence: optional art must not crash
## the game, and the caller draws procedural art instead.
func _seq_optional(prefix: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for i in range(64):
		var path := "%s%s%d.png" % [SPRITE_DIR, prefix, i]
		if not ResourceLoader.exists(path):
			break
		out.append(load(path))
	return out


func _whites(texs: Array[Texture2D]) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in texs:
		out.append(_white(t))
	return out


## Solid-white copy, used for the hit flash.
func _white(tex: Texture2D) -> Texture2D:
	var img := tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)
