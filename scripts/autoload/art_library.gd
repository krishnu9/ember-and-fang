extends Node
## Bakes and caches every generated texture the game needs.
##
## Boot-time work is limited to the small sprites/icons; the world background
## is baked per-run, and the full-screen vignette/glow masks are made on first
## use.

var art: ArtBuilder

var dog_idle: Texture2D
var dog_run: Texture2D
var dog_idle_white: Texture2D
var dog_run_white: Texture2D

## type -> [ {texture, white}, {texture, white} ]
var spiders: Dictionary = {}
var rabbit: Texture2D
var rabbit_white: Texture2D
var icons: Dictionary = {}

var _vignette: Texture2D = null
var _glow: Texture2D = null


func _ready() -> void:
	art = ArtBuilder.new()
	var dog := art.dog_frames()
	dog_idle = dog["idle"]["texture"]
	dog_idle_white = dog["idle"]["white"]
	dog_run = dog["run"]["texture"]
	dog_run_white = dog["run"]["white"]

	spiders = art.spider_frames()

	var bunny := art.rabbit_frames()
	rabbit = bunny["texture"]
	rabbit_white = bunny["white"]

	icons = art.make_all_icons()


func bake_world(seed_value: int) -> Texture2D:
	return art.bake_world_background(seed_value)


func spider(type: String, frame: int) -> Texture2D:
	var frames: Array = spiders.get(type, spiders["crawler"])
	var entry: Dictionary = frames[frame % frames.size()]
	return entry["texture"]


func spider_white(type: String, frame: int) -> Texture2D:
	var frames: Array = spiders.get(type, spiders["crawler"])
	var entry: Dictionary = frames[frame % frames.size()]
	return entry["white"]


## Screen vignette used by the title and end screens.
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
