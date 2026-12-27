extends Node
## Loads the Aseprite-made sprites in assets/sprites and caches them. Sprites
## are authored at native 2x for the 960x540 render surface; gameplay still
## works in 480x270 simulation units.
## Props, the world background and the UI icons are still generated in code.
##
## Rebuild the sprite files with ./tools/aseprite/build.sh

const SPRITE_DIR := "res://assets/sprites/"
## Simulation units to native-2x render pixels (TR-sprite-library-012).
const RENDER_SCALE := 2

## The seven dog sequences are required as a set; `_seq` stops at the first gap
## in silence, so the counts are the guard against a short sequence.
const DOG_FRAME_COUNTS := {
	"idle": 4, "run": 6, "attack": 6, "hurt": 4,
	"bark": 4, "eat": 4, "ko": 6,
}

## Sir Rowan's ground point, already in native 2x pixels. It is the one anchor
## that `anchor_render()` copies instead of doubling (TR-sprite-library-013).
const ROWAN_ANCHOR := Vector2(24, 52)

## Enemy types with no sheet of their own: they reuse the crawler frames with a
## palette swap, so each reads apart on the board. `from`/`to` are Palette keys,
## index for index. The spitter is venom green, the splitter ember orange.
const RECOLORED_SPIDERS := {
	"spitter": { "from": ["purple3", "purple4"], "to": ["green4", "green6"] },
	"splitter": { "from": ["purple3", "purple4"], "to": ["orange2", "orange"] },
}

## One row of the sprite registry. System 20 owns the table. Five fields only.
class SpriteRecord:
	enum Role { ACTOR, PROP }

	## Pixel count from the texture's left and top edges to the anchor point.
	## It is a length, not a pixel index, so `x == size.x` is the right edge.
	var anchor: Vector2i
	## Authoring-time texture size in render pixels; it must equal the texture.
	var size: Vector2i
	## Which pass the sprite joins. Stored, never inferred from the id.
	var role: Role = Role.PROP
	## True when a PROP joins the sorted pass at rank 2.
	var occludes: bool = false
	## 0-based position among PROP rows, or -1 for an ACTOR.
	var prop_index: int = -1

	func _init(p_anchor: Vector2i, p_size: Vector2i, p_role: Role,
			p_occludes: bool = false, p_prop_index: int = -1) -> void:
		anchor = p_anchor
		size = p_size
		role = p_role
		occludes = p_occludes
		prop_index = p_prop_index


## The one sprite registry: sprite id -> SpriteRecord.
var records: Dictionary = {}

## Simulation-unit view of the tower anchors, derived from `records` at load.
## It exists only for callers not yet moved to `anchor_of()`.
var TOWER_ANCHORS: Dictionary = {}

var art: ArtBuilder

var dog_idle: Texture2D
var rabbit: Texture2D
var rabbit_white: Texture2D

## type -> Array[Texture2D]
var spiders: Dictionary = {}
var icons: Dictionary = {}

var _dog: Dictionary = {}
var _dog_white: Dictionary = {}
## Boot cost of the eager dog loads and white copies, in microseconds.
var _dog_white_usec: int = 0
var _spiders_white: Dictionary = {}
var _towers: Dictionary = {}
## Rowan's sequences are optional: the procedural drawing is a fallback.
var _rowan: Dictionary = {}

var _vignette: Texture2D = null
var _glow: Texture2D = null


func _ready() -> void:
	art = ArtBuilder.new()
	_build_registry()

	var t0 := Time.get_ticks_usec()
	for state in DOG_FRAME_COUNTS:
		_dog[state] = _seq("dog/%s_" % state)
		assert(_dog[state].size() == DOG_FRAME_COUNTS[state],
			"dog/%s: %d frames, expected %d" % [
				state, _dog[state].size(), DOG_FRAME_COUNTS[state]])
	# The three states that can be on screen during a hit flash build their white
	# copies at boot; `ko` never flashes, and the action poses build lazily.
	for state in ["idle", "run", "hurt"]:
		_dog_white[state] = _whites(_dog[state])
	dog_idle = _dog["idle"][0]
	_dog_white_usec = Time.get_ticks_usec() - t0

	rabbit = _seq("rabbit/idle_")[0]
	rabbit_white = _white(rabbit)

	for type in ["crawler", "runner", "armored", "boss"]:
		spiders[type] = _seq("spiders/%s_" % type)
		_spiders_white[type] = _whites(spiders[type])
	# Spitter and splitter shipped as data before the Aseprite pass and have no
	# sheet of their own; derive them from the crawler so they still draw.
	for type in RECOLORED_SPIDERS:
		var spec: Dictionary = RECOLORED_SPIDERS[type]
		var remap := {}
		for i in spec["from"].size():
			remap[Palette.C[spec["from"][i]]] = Palette.C[spec["to"][i]]
		spiders[type] = _recolored(spiders["crawler"], remap)
		_spiders_white[type] = _whites(spiders[type])

	icons = art.make_all_icons()

	for failure in validate_all():
		push_error(failure)


## Converts a simulation size to its native-2x render size (TR-sprite-library-012).
static func render_size(sim_w: int, sim_h: int) -> Vector2i:
	return Vector2i(RENDER_SCALE * sim_w, RENDER_SCALE * sim_h)


## Converts a simulation-unit anchor to an integer render-pixel anchor
## (TR-sprite-library-013). Rowan is already native 2x, so it passes through
## `Vector2i(ROWAN_ANCHOR)` instead of this function.
static func anchor_render(sim_anchor: Vector2) -> Vector2i:
	return Vector2i(RENDER_SCALE * int(sim_anchor.x), RENDER_SCALE * int(sim_anchor.y))


## The anchor for `sprite_id`, in render pixels. A missing record calls
## `push_error` and the caller skips the sprite: there is no default anchor.
func anchor_of(sprite_id: String) -> Vector2i:
	if not records.has(sprite_id):
		push_error("ArtLibrary: no sprite record for '%s'" % sprite_id)
		return Vector2i.ZERO
	return (records[sprite_id] as SpriteRecord).anchor


## Walks every record and returns its failures. A record with no loaded texture
## is reported here; every other rule is delegated to `validate_record()`. The
## caller reports each failure; no `assert()` is used on the release path.
func validate_all() -> Array[String]:
	var failures: Array[String] = []
	for sprite_id in records:
		var record: SpriteRecord = records[sprite_id]
		var texture := _texture_for(sprite_id)
		if texture == null:
			failures.append("%s: no texture loaded" % sprite_id)
			continue
		failures.append_array(validate_record(
			sprite_id, record, Vector2i(texture.get_size())))
	return failures


## Checks one record against the rejection table and returns its failure
## strings: a size that differs from the loaded texture, an anchor outside
## `[0, w] x [0, h]`, and a symmetric anchor on an odd width. `record.size` is
## the authority for `w`, so a fixture needs no texture to exercise the rules.
static func validate_record(sprite_id: String, record: SpriteRecord,
		texture_size: Vector2i) -> Array[String]:
	var failures: Array[String] = []
	if record.size != texture_size:
		failures.append("%s: size %s != texture %s" % [
			sprite_id, record.size, texture_size])
	if record.anchor.x < 0 or record.anchor.x > record.size.x \
			or record.anchor.y < 0 or record.anchor.y > record.size.y:
		failures.append("%s: anchor %s outside [0, %d] x [0, %d]" % [
			sprite_id, record.anchor, record.size.x, record.size.y])
	if record.size.x % 2 == 1 and record.anchor.x == record.size.x / 2:
		failures.append("%s: symmetric anchor %d on odd width %d" % [
			sprite_id, record.anchor.x, record.size.x])
	return failures


## Assigns `prop_index` in table order: a PROP gets the count of PROP rows that
## precede it, an ACTOR gets -1. Assigned once at load; the registry is fixed
## after that, so the value holds for the run (TR-sprite-library-015).
static func assign_prop_indices(table: Dictionary) -> void:
	var count := 0
	for sprite_id in table:
		var record: SpriteRecord = table[sprite_id]
		if record.role == SpriteRecord.Role.PROP:
			record.prop_index = count
			count += 1
		else:
			record.prop_index = -1


## Fills the one registry. Every vendored sprite is an ACTOR; the native-density
## vegetation and rocks from `WorldArt` are PROPs.
func _build_registry() -> void:
	records = {
		"tower_arrow": _actor(anchor_render(Vector2(32, 78)), render_size(64, 96)),
		"tower_bramble": _actor(anchor_render(Vector2(32, 44)), render_size(64, 64)),
		"tower_brazier": _actor(anchor_render(Vector2(32, 68)), render_size(64, 88)),
		"rowan": _actor(Vector2i(ROWAN_ANCHOR), render_size(24, 28)),
		"dog": _actor(anchor_render(Vector2(10, 24)), render_size(20, 24)),
		"crawler": _actor(anchor_render(Vector2(6, 10)), render_size(12, 10)),
		"runner": _actor(anchor_render(Vector2(6, 10)), render_size(12, 10)),
		"armored": _actor(anchor_render(Vector2(6, 10)), render_size(12, 10)),
		"spitter": _actor(anchor_render(Vector2(6, 10)), render_size(12, 10)),
		"splitter": _actor(anchor_render(Vector2(6, 10)), render_size(12, 10)),
		"boss": _actor(anchor_render(Vector2(12, 20)), render_size(24, 20)),
		# The measured opaque centre is 8.5, so the integer anchor is 9 (TR-014).
		"rabbit": _actor(Vector2i(9, 16), render_size(9, 8)),
		"tree": _prop(WorldArt.TREE_ANCHOR, WorldArt.TREE_SIZE),
		"bush": _prop(WorldArt.BUSH_ANCHOR, WorldArt.BUSH_SIZE),
		"rock": _prop(WorldArt.ROCK_ANCHOR, WorldArt.ROCK_SIZE),
	}
	assign_prop_indices(records)
	_build_tower_anchors()


func _prop(anchor: Vector2i, size: Vector2i) -> SpriteRecord:
	return SpriteRecord.new(anchor, size, SpriteRecord.Role.PROP, true)


func _actor(anchor: Vector2i, size: Vector2i) -> SpriteRecord:
	return SpriteRecord.new(anchor, size, SpriteRecord.Role.ACTOR)


## Rebuilds the derived simulation-unit tower view. `records` stays the source.
func _build_tower_anchors() -> void:
	TOWER_ANCHORS.clear()
	for sprite_id in records:
		if not sprite_id.begins_with("tower_"):
			continue
		var record: SpriteRecord = records[sprite_id]
		TOWER_ANCHORS[sprite_id.trim_prefix("tower_")] = \
			Vector2(record.anchor) / float(RENDER_SCALE)


## Maps a registry id to the texture its `size` promises. Used by validation.
func _texture_for(sprite_id: String) -> Texture2D:
	if sprite_id == "dog":
		return dog_idle
	if sprite_id == "rabbit":
		return rabbit
	if sprite_id == "rowan":
		var idle := rowan_frames("idle")
		return idle[0] if not idle.is_empty() else null
	if sprite_id.begins_with("tower_"):
		var frames := tower_frames(sprite_id.trim_prefix("tower_"), 1)
		return frames[0] if not frames.is_empty() else null
	for type in NODE_PROPS:
		if NODE_PROPS[type] == sprite_id:
			return node_sprite(type, 1, 3)
	return spider(sprite_id, 0)


## The registry id of a standing gathering node's sprite.
const NODE_PROPS := {"wood": "tree", "berries": "bush", "stone": "rock"}

var _props: Dictionary = {}


## The baked sprite for a gathering node, or null when `ArtBuilder.draw_node`
## draws it instead (herbs, stumps, rubble). Each look is baked once.
func node_sprite(type: String, variant: int, charges: int) -> Texture2D:
	if not NODE_PROPS.has(type) or (charges <= 0 and type != "berries"):
		return null
	# A part-gathered tree or rock is drawn smaller; a bush only loses its fruit.
	var full: bool = charges >= {"wood": 3, "stone": 2, "berries": 1}[type]
	var key := [type, variant, full]
	if not _props.has(key):
		var surface: PixelSurface
		match type:
			"wood":
				surface = WorldArt.tree(variant % WorldArt.SPECIES, 1.0 if full else 0.88,
					WorldArt.RAMP_NEAR, variant)
			"stone":
				surface = WorldArt.rock(not full, variant)
			_:
				surface = WorldArt.bush(full, variant)
		_props[key] = surface.to_texture()
	return _props[key]


func bake_world(seed_value: int) -> Texture2D:
	return art.bake_world_background(seed_value)


func dog_frames(state: String) -> Array[Texture2D]:
	if not _dog.has(state):
		push_error("ArtLibrary: no dog sequence '%s'" % state)
		var idle: Array[Texture2D] = _dog["idle"]
		return idle
	var frames: Array[Texture2D] = _dog[state]
	return frames


func dog_frame(state: String, frame: int) -> Texture2D:
	var frames := dog_frames(state)
	return frames[frame % frames.size()]


func dog_frame_white(state: String, frame: int) -> Texture2D:
	if not _dog_white.has(state):
		if state == "ko" or not _dog.has(state):
			return dog_frame(state, frame)
		_dog_white[state] = _whites(_dog[state])
	var frames: Array = _dog_white[state]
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


## Palette-swaps every frame. Used for enemy variants that share the crawler
## sheet; alpha and silhouette are untouched, only the listed colours change.
func _recolored(frames: Array[Texture2D], remap: Dictionary) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for tex in frames:
		var img := tex.get_image()
		img.convert(Image.FORMAT_RGBA8)
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var from := img.get_pixel(x, y)
				for key in remap:
					if from.is_equal_approx(key):
						img.set_pixel(x, y, Color(remap[key], from.a))
						break
		out.append(ImageTexture.create_from_image(img))
	return out


func _whites(texs: Array[Texture2D]) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in texs:
		out.append(_white(t))
	return out


var _rims: Dictionary = {}


## The night read of a spider: its lit upper outline and its eyes, on nothing
## else. Drawn above the darkness mask so a threat is a shape before it is a
## colour. The Widow's edge is purple, every other spider's is moon blue.
func spider_rim(type: String, frame: int) -> Texture2D:
	var key := [type, frame]
	if not _rims.has(key):
		_rims[key] = _rim(spider(type, frame),
			Palette.C["purple5"] if type == "boss" else Palette.C["blue4"])
	return _rims[key]


func _rim(tex: Texture2D, edge: Color) -> Texture2D:
	var img: Image = tex.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	var out := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			if c.is_equal_approx(Palette.C["eye"]) or c.is_equal_approx(Palette.C["eyeGlow"]):
				out.set_pixel(x, y, c)
			elif y == 0 or img.get_pixel(x, y - 1).a <= 0.0:
				out.set_pixel(x, y, edge)
	return ImageTexture.create_from_image(out)


## Solid-white copy, used for the hit flash. The image is duplicated first:
## `get_image()` may hand back the texture's own image, and a white copy must
## never repaint the art it copies.
func _white(tex: Texture2D) -> Texture2D:
	var img: Image = tex.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)
