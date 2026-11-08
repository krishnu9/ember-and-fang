extends Node
## Persistent progress: the best night, plus one versioned mid-run save.

const PATH := "user://emberfang.cfg"
const RUN_PATH := "user://emberfang_run.json"
const VERSION := 2

var best: int = 0
## First-run tutorial finished or skipped. Keyed off `best` for older saves.
var tutorial_done: bool = false
## Tests set this so a simulated run never overwrites a real save.
var suspended: bool = false


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		best = int(cfg.get_value("progress", "best", 0))
		tutorial_done = bool(cfg.get_value("progress", "tutorial_done", best > 0))


func save_best(day: int) -> void:
	if suspended:
		return
	best = maxi(best, day)
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("progress", "best", best)
	cfg.save(PATH)


func save_tutorial_done() -> void:
	tutorial_done = true
	if suspended:
		return
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("progress", "tutorial_done", true)
	cfg.save(PATH)


func has_run() -> bool:
	return FileAccess.file_exists(RUN_PATH)


func clear_run() -> void:
	if has_run():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_PATH))


## Save at a safe boundary. Night state (wave queue, mid-wave enemies) is not
## serialized, so saving is refused outside day/dawn.
func save_run(game) -> bool:
	if suspended:
		return false
	if not (game.phase in ["day", "dawn"]):
		return false
	var towers: Array = []
	for i in range(game.world.pads.size()):
		var tower = game.world.pads[i].tower
		if tower != null:
			towers.append({
				"pad": i, "type": tower.type, "level": tower.level,
				"hp": tower.hp, "spent": tower.spent, "broken": tower.broken,
			})
	var data := {
		"version": VERSION,
		"day": game.day,
		"world_seed": game.world_seed,
		"resources": game.resources,
		"upgrades": game.upgrades,
		"dog": {"x": game.dog.x, "y": game.dog.y, "hp": game.dog.hp},
		"tent_hp": game.world.tent.hp,
		"towers": towers,
	}
	var tmp := RUN_PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("could not open save temp file")
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(RUN_PATH))
	if err != OK:
		push_error("could not commit save file: %d" % err)
		return false
	return true


## Returns {} when there is no usable save. Unknown versions are refused rather
## than loaded into a mismatched state.
func load_run() -> Dictionary:
	if not has_run():
		return {}
	var text := FileAccess.get_file_as_string(RUN_PATH)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("save file is not valid JSON")
		return {}
	var version := int(data.get("version", 0))
	if version < 1 or version > VERSION:
		push_error("save version %d is not supported (game expects %d)" % [version, VERSION])
		return {}
	return data
