class_name AtmosphereView
extends Node2D
## The air above the light mask: low sun at dusk and dawn, mist, dew, fireflies.
## It adds light only and never writes the mask (LightView owns that).
##
## The static functions are the one statement of how each phase is graded.
## `Main` applies `world_tint` to the world layer; `WorldView` reads
## `shadow_reach`. Everything is a pure function of game state, so nothing here
## touches the gameplay RNG.

## The last seconds of the day turn golden before dusk is called.
const GOLDEN_HOUR := 14.0
## Half-length of the longest cast shadow, in simulation units, before
## `WorldView.SHADOW_SIZE` scales it per object.
const SHADOW_MAX := 30.0

var game: Game

var _from_west: GradientTexture2D
var _from_east: GradientTexture2D


func _ready() -> void:
	scale = Vector2(WorldLayout.RENDER_SCALE, WorldLayout.RENDER_SCALE)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	_from_west = _ray(Vector2(0, 0.2), Vector2(1, 0.7))
	_from_east = _ray(Vector2(1, 0.2), Vector2(0, 0.7))


static func _ray(from: Vector2, to: Vector2) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.width = 120
	tex.height = 68
	tex.fill_from = from
	tex.fill_to = to
	return tex


## 0 through the day, rising to 1 as the golden hour ends.
static func golden(phase: String, time_left: float) -> float:
	return clampf(1.0 - time_left / GOLDEN_HOUR, 0.0, 1.0) if phase == "day" else 0.0


## Colour multiplier for the world layer. `progress` runs 0 to 1 through a dusk
## or a dawn and is the golden-hour amount by day.
static func world_tint(phase: String, progress: float, widow: bool = false) -> Color:
	match phase:
		"day":
			return Color.WHITE.lerp(Color(1.24, 1.1, 0.8), progress)
		"dusk":
			return Color(1.26, 1.1, 0.8).lerp(Color(1.06, 0.94, 1.4), progress)
		"night", "camp":
			return Color(0.98, 0.93, 1.16) if widow else Color(0.96, 0.99, 1.1)
		"dawn":
			return Color(1.0, 0.98, 1.3).lerp(Color(1.2, 1.12, 0.98), progress)
		_:
			return Color.WHITE


## Signed length of cast shadows. The evening sun is west, so they run east
## (positive); the morning sun is east, so they run west.
static func shadow_reach(phase: String, progress: float) -> float:
	match phase:
		"day":
			return SHADOW_MAX * 0.7 * progress
		"dusk":
			return SHADOW_MAX * (0.7 + 0.3 * progress)
		"dawn":
			return -SHADOW_MAX * (1.0 - 0.6 * progress)
		_:
			return 0.0


## How far through its phase the game is, in the terms the graders above take.
static func progress_of(g: Game) -> float:
	match g.phase:
		"day":
			return golden("day", g.phaseTime)
		"dusk":
			return clampf(1.0 - g.phaseTime / g.duskLength, 0.0, 1.0)
		"dawn":
			return clampf(1.0 - g.phaseTime / g.dawnLength, 0.0, 1.0)
		_:
			return 0.0


## True while the Widow is alive on the field.
static func widow_present(g: Game) -> bool:
	for e in g.enemies:
		if e.type == "boss" and not e.dead:
			return true
	return false


func _draw() -> void:
	if game == null:
		return
	var p := progress_of(game)
	var t := game.time
	match game.phase:
		"day":
			_sun(_from_west, Palette.C["gold2"], 0.22 * p)
		"dusk":
			_sun(_from_west, Palette.C["gold2"], 0.42 * (1.0 - p * 0.55))
			_sun(_from_east, Palette.C["purple3"], 0.2 + 0.2 * p)
			_fireflies(t, p)
		"dawn":
			_sun(_from_east, Palette.C["gold2"], 0.16 + 0.2 * p)
			_mist(t, 0.2 * (1.0 - p * 0.7))
			_dew(t)


func _sun(tex: Texture2D, color: Color, strength: float) -> void:
	if strength > 0.0:
		draw_texture_rect(tex, Rect2(0, 0, 480, 270), false, Color(color, strength))


func _mist(t: float, strength: float) -> void:
	var sky: Color = Palette.C["sky"]
	for i in range(9):
		var x := fmod(i * 137.0 + t * (3.0 + i % 3), 640.0) - 80.0
		var y := 34.0 + fmod(i * 61.0, 210.0)
		draw_texture_rect(ArtLibrary.glow(), Rect2(x - 95, y - 15, 190, 30), false,
			Color(sky, strength))


func _fireflies(t: float, p: float) -> void:
	for i in range(22):
		var x := fmod(i * 83.7, 460.0) + 10.0 + sin(t * 0.7 + i) * 7.0
		var y := fmod(i * 47.3, 225.0) + 28.0 + cos(t * 0.9 + i * 1.7) * 5.0
		var glow := clampf(sin(t * 2.2 + i * 2.1), 0.0, 1.0) * p
		if glow <= 0.05:
			continue
		var c: Color = Palette.C["green6"]
		draw_texture_rect(ArtLibrary.glow(), Rect2(x - 5, y - 5, 10, 10), false, Color(c, glow * 0.5))
		draw_rect(Rect2(x - 0.5, y - 0.5, 1, 1), Color(c, glow))


func _dew(t: float) -> void:
	for i in range(46):
		var glint := clampf(sin(t * 1.6 + i * 1.9), 0.0, 1.0)
		if glint > 0.3:
			draw_rect(Rect2(fmod(i * 71.3, 456.0) + 12.0, fmod(i * 39.7, 222.0) + 30.0, 0.5, 1.0),
				Color(Palette.C["tealGlow"], glint * 0.7))
