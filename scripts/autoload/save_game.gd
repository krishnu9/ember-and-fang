extends Node
## Persistent progress: the best night, plus one versioned mid-run save.

const PATH := "user://emberfang.cfg"
const RUN_PATH := "user://emberfang_run.json"
## v3 adds the cycle model: cycle, total nights, build slots, the cycle-start
## checkpoint and Rowan's working state. v1/v2 saves are migrated on load.
const VERSION := 3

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
		"cycle": game.cycle,
		"total_nights": game.total_nights,
		"slots_total": game.slots_total,
		"slot_awards_claimed": game.slot_awards_claimed,
		"checkpoint": game.checkpoint,
		"day": game.day,
		"world_seed": game.world_seed,
		"resources": game.resources,
		"upgrades": game.upgrades,
		"dog": {
			"x": game.dog.x, "y": game.dog.y, "hp": game.dog.hp,
			"weapon_level": game.dog.weaponLevel, "armor_level": game.dog.armorLevel,
		},
		"tent_hp": game.world.tent.hp,
		"tent_max_hp": game.world.tent.maxHp,
		"rowan": {
			"order": game.rowan_order,
			"last_order": game.rowan_last_order,
			"streak": game.rowan_streak,
			"gain": game.rowan_gain,
			"state": game.rowan.state if game.rowan != null else "idle",
			"x": game.rowan.x if game.rowan != null else 0.0,
			"y": game.rowan.y if game.rowan != null else 0.0,
			"work_time": game.rowan.work_time if game.rowan != null else 0.0,
			"work_ticks": game.rowan.work_ticks if game.rowan != null else 0,
			"facing": game.rowan.facing if game.rowan != null else 1,
		},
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
	if version < VERSION:
		data = _migrate_legacy(data)
	return data


## Bring a v1/v2 save into the cycle model. Towers, stock and camp upgrades are
## kept; the slot budget is derived *upward* from the defenses already standing
## so a migrated save can never lose a tower it had on the map.
func _migrate_legacy(data: Dictionary) -> Dictionary:
	var towers: Array = data.get("towers", [])
	var upgrades: Dictionary = data.get("upgrades", {})
	var difficulty: Dictionary = GameData.difficulty()
	var slots_cfg: Dictionary = difficulty.get("slots", {})
	var start := int(slots_cfg.get("start", 2))
	var cap := int(slots_cfg.get("max", 5))
	var slots := clampi(maxi(start, towers.size()), start, cap)

	var dog: Dictionary = data.get("dog", {})
	dog["weapon_level"] = int(upgrades.get("weapon", 0))
	dog["armor_level"] = int(upgrades.get("armor", 0))

	data["version"] = VERSION
	data["cycle"] = 1
	data["total_nights"] = int(data.get("day", 1))
	data["slots_total"] = slots
	data["slot_awards_claimed"] = []
	data["checkpoint"] = {}
	data["tent_max_hp"] = WorldLayout.TENT_MAX_HP + 40.0 * int(upgrades.get("tent", 0))
	data["dog"] = dog
	data["rowan"] = {}
	return data
