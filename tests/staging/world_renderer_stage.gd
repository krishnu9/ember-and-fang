extends Node2D
## Staging harness for the world renderer (Story 001). The static providers
## below feed the unit tests; this node draws the selected one, so a fixture is
## both tested and looked at without a second copy.

## Name of the fixture this node draws. One of the four `fixture_*` functions.
@export var fixture_name: String = "fixture_depth"

var entries: Array = []


## AC-1: six entries at `y = 200`, distinct in rank, x and id. The `id` is the
## last key, so only an exact tie on the first three reaches it.
static func fixture_tied_y() -> Array:
	return [
		WorldView.DepthEntry.new(200.0, WorldView.RANK_BY_KIND["pickup"], 100.0, 0),
		WorldView.DepthEntry.new(200.0, WorldView.RANK_BY_KIND["node"], 140.0, 1),
		WorldView.DepthEntry.new(200.0, WorldView.RANK_BY_KIND["prop"], 180.0, 2),
		WorldView.DepthEntry.new(200.0, WorldView.RANK_BY_KIND["critter"], 220.0, 3),
		WorldView.DepthEntry.new(200.0, WorldView.RANK_BY_KIND["enemy"], 260.0, 4),
		WorldView.DepthEntry.new(200.0, WorldView.RANK_BY_KIND["dog"], 300.0, 5),
	]


## AC-2 and AC-14: spider at `y = 190` (rank 8), dog at `y = 200` (rank 9),
## prop at `y = 210` (rank 2). The sorted order is spider, dog, prop.
static func fixture_depth() -> Array:
	return [
		WorldView.DepthEntry.new(190.0, WorldView.RANK_BY_KIND["enemy"], 100.0, 0),
		WorldView.DepthEntry.new(200.0, WorldView.RANK_BY_KIND["dog"], 240.0, 1),
		WorldView.DepthEntry.new(210.0, WorldView.RANK_BY_KIND["prop"], 320.0, 2),
	]


## Story 002's buffer bound: exactly 115 entries, one per kind plus repeats.
## Every id is unique, so every `(rank, id)` pair is unique.
static func fixture_full_buffer() -> Array:
	var kinds: Array = WorldView.RANK_BY_KIND.keys()
	var out: Array = []
	for i in 115:
		var kind: String = kinds[i % kinds.size()]
		out.append(WorldView.DepthEntry.new(float(i), WorldView.RANK_BY_KIND[kind],
			float(i), i))
	return out


## Title phase: nodes, tent, fire and a critter. No dog entry and no rowan
## entry, which matches `WorldView._draw()` while the title runs.
static func fixture_title() -> Array:
	return [
		WorldView.DepthEntry.new(150.0, WorldView.RANK_BY_KIND["node"], 120.0, 0),
		WorldView.DepthEntry.new(180.0, WorldView.RANK_BY_KIND["tent"], 160.0, 1),
		WorldView.DepthEntry.new(185.0, WorldView.RANK_BY_KIND["fire"], 200.0, 2),
		WorldView.DepthEntry.new(170.0, WorldView.RANK_BY_KIND["critter"], 260.0, 3),
	]


## Paths to write, one PNG per comma-separated entry. The captures are taken one
## second apart from the same sorted frame, for AC-14.
var _capture_paths: PackedStringArray = PackedStringArray()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage-capture="):
			_capture_paths = arg.substr(16).split(",", false)
	match fixture_name:
		"fixture_tied_y":
			entries = fixture_tied_y()
		"fixture_depth":
			entries = fixture_depth()
		"fixture_full_buffer":
			entries = fixture_full_buffer()
		"fixture_title":
			entries = fixture_title()
	entries.sort_custom(Callable(WorldView, "depth_before"))
	if not _capture_paths.is_empty():
		_capture_and_quit()


## Draws every entry as a full-width band centred on its `y`, so neighbouring
## bands overlap. The band drawn last covers the others at the overlap, which
## makes the sort order visible on a still.
func _draw() -> void:
	var font := ThemeDB.fallback_font
	var index := 0
	for entry in entries:
		var top: float = entry.y * WorldLayout.RENDER_SCALE - 30.0
		var color := Color.from_hsv(float(entry.rank) / 10.0, 0.7, 0.9, 0.85)
		draw_rect(Rect2(0.0, top, 960.0, 60.0), color)
		draw_rect(Rect2(0.0, top, 960.0, 60.0), Color.WHITE, false, 1.0)
		draw_string(font, Vector2(16.0, top + 38.0),
			"%d  rank %d  x %.0f  id %d" % [index, entry.rank, entry.x, entry.id],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20)
		index += 1


## Writes each requested capture one second apart, then quits the run.
func _capture_and_quit() -> void:
	for i in _capture_paths.size():
		for frame in 8:
			await get_tree().process_frame
		var image: Image = get_viewport().get_texture().get_image()
		var error: int = image.save_png(_capture_paths[i])
		print("stage capture %s -> %s" % [_capture_paths[i],
			"ok" if error == OK else error_string(error)])
		if i + 1 < _capture_paths.size():
			await get_tree().create_timer(1.0).timeout
	get_tree().quit()
