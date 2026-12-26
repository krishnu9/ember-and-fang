extends Node
## Persistent progress: the best night, plus one versioned mid-run save.

const PATH := "user://emberfang.cfg"
const RUN_PATH := "user://emberfang_run.json"
## The Long Night has its own file, so neither mode can touch the other's run.
const ENDLESS_RUN_PATH := "user://emberfang_endless.json"
## v3 added the cycle model: cycle, total nights, build slots, the cycle-start
## checkpoint and Rowan's working state. v4 adds the Fang Mark build and the
## dawn draft. v5 replaces pad indices with tower coordinates and adds the
## merchant's daily offers and Rowan's walk target. v6 gives towers one canonical
## persistent row (including maxHp) shared with checkpoints. Every older save is
## migrated on load, one version at a time.
const VERSION := 6

var best: int = 0
## First-run tutorial finished or skipped. Keyed off `best` for older saves.
var tutorial_done: bool = false
## Tests set this so a simulated run never overwrites a real save.
var suspended: bool = false
## Most waves cleared in any Long Night.
var best_wave: int = 0
## The mode last played, "campaign" or "endless".
var last_mode: String = "campaign"


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		best = int(cfg.get_value("progress", "best", 0))
		tutorial_done = bool(cfg.get_value("progress", "tutorial_done", best > 0))
		best_wave = int(cfg.get_value("progress", "best_wave", 0))
		last_mode = String(cfg.get_value("progress", "last_mode", "campaign"))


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


## Record waves cleared; the stored best never goes down.
func save_best_wave(n: int) -> void:
	if suspended:
		return
	best_wave = maxi(best_wave, n)
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("progress", "best_wave", best_wave)
	cfg.save(PATH)


func save_last_mode(m: String) -> void:
	if suspended:
		return
	last_mode = m
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("progress", "last_mode", m)
	cfg.save(PATH)


func _run_path(p_mode: String) -> String:
	return ENDLESS_RUN_PATH if p_mode == "endless" else RUN_PATH


func has_run(p_mode := "campaign") -> bool:
	return FileAccess.file_exists(_run_path(p_mode))


func clear_run(p_mode := "campaign") -> void:
	if has_run(p_mode):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_run_path(p_mode)))


## Save at a safe boundary. Night state (wave queue, mid-wave enemies) is not
## serialized, so saving is refused outside day/dawn. A Long Night saves only at
## camp: it has no dawn, and its one day is not kept.
func save_run(game) -> bool:
	if suspended:
		return false
	var endless: bool = game.mode == "endless"
	if not (game.phase in (["camp"] if endless else ["day", "dawn"])):
		return false
	var towers: Array = Towers.snapshot(game)
	var data := {
		"version": VERSION,
		"cycle": game.cycle,
		"total_nights": game.total_nights,
		"slots_total": game.slots_total,
		"slot_awards_claimed": game.slot_awards_claimed,
		"checkpoint": game.checkpoint,
		"marks": game.marks,
		"widow_claimed_cycle": game.widow_claimed_cycle,
		"merchant": {
			"offers": game.merchant_offers,
			"offers_day": game.merchant_offers_day,
			"offers_cycle": game.merchant_offers_cycle,
			"purchased_days": game.merchant_purchased_days,
		},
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
			"target": {
				"x": game.rowan.target.x if game.rowan != null else Rowan.HOME.x,
				"y": game.rowan.target.y if game.rowan != null else Rowan.HOME.y,
			},
			"target_node": game.rowan.target_node if game.rowan != null else -1,
		},
		"towers": towers,
	}
	if endless:
		data["mode"] = game.mode
		# Bank the unpaid berry share; the pool itself is not persisted.
		data["dog"]["hp"] = minf(game.dog.hp + game.dog.heal_remaining, game.dog.effective_max_hp(game))
		data["wave_offset"] = game.wave_offset
		data["widow_kills"] = game.widow_kills
		data["camp"] = game.camp_state
		data["dead_critters"] = range(game.world.critters.size()).filter(
			func(i): return not game.world.critters[i].alive)
	var path := _run_path(game.mode)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("could not open save temp file")
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var err := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("could not commit save file: %d" % err)
		return false
	return true


## Returns {} when there is no usable save. Unknown versions are refused rather
## than loaded into a mismatched state.
func load_run(p_mode := "campaign") -> Dictionary:
	if not has_run(p_mode):
		return {}
	var text := FileAccess.get_file_as_string(_run_path(p_mode))
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("save file is not valid JSON")
		return {}
	if String(data.get("mode", "campaign")) != p_mode:
		push_error("save file belongs to the other mode")
		return {}
	var version := int(data.get("version", 0))
	if version < 1 or version > VERSION:
		push_error("save version %d is not supported (game expects %d)" % [version, VERSION])
		return {}
	if version < VERSION:
		data = _migrate(data, version)
	return data


## Walk a save up one schema at a time. The step is chosen by the version the
## file *claims*, never by the current constant: running the v1/v2 reset over a
## v3 save would wipe its cycle and checkpoint. Each step stamps the version it
## produced, so a step can never be skipped.
func _migrate(data: Dictionary, version: int) -> Dictionary:
	if version <= 2:
		data = _migrate_legacy(data)
		version = 3
	if version == 3:
		data = _migrate_v3(data)
		version = 4
	if version == 4:
		data = _migrate_v4(data)
		version = 5
	if version == 5:
		data = _migrate_v5(data)
		version = 6
	return data


## v4 adds the Fang Mark build. A v3 run keeps its cycle, checkpoint, slots,
## Rowan state and towers; it simply owns no marks yet.
## Stamps 4 — never `VERSION` — so the v4 step still runs.
func _migrate_v3(data: Dictionary) -> Dictionary:
	data["version"] = 4
	if typeof(data.get("marks", null)) != TYPE_DICTIONARY:
		data["marks"] = {}
	data["widow_claimed_cycle"] = 0
	# Only touch a checkpoint that exists: an empty one means cycle 1, which
	# must keep playing for keeps rather than starting to rewind.
	var checkpoint: Dictionary = data.get("checkpoint", {})
	if not checkpoint.is_empty():
		checkpoint["marks"] = (data["marks"] as Dictionary).duplicate()
		checkpoint["widow_claimed_cycle"] = 0
		data["checkpoint"] = checkpoint
	return data


## v5 stores towers by coordinate and adds the merchant's daily offers and
## Rowan's walk target. Pad indices map through the immutable `WorldLayout.PADS`
## table; an out-of-range index has no position, so the tower is dropped.
func _migrate_v4(data: Dictionary) -> Dictionary:
	data["version"] = 5
	var towers: Array = []
	for t in data.get("towers", []):
		if not (t.has("x") and t.has("y")):
			var pad_index := int(t.get("pad", -1))
			if pad_index < 0 or pad_index >= WorldLayout.PADS.size():
				push_warning("save v4: tower pad %d is out of range; dropping it" % pad_index)
				continue
			var anchor: Vector2 = WorldLayout.PADS[pad_index]
			t["x"] = anchor.x
			t["y"] = anchor.y
		t.erase("pad")
		towers.append(t)
	data["towers"] = towers

	# The forced dawn draft is gone: its state belongs to the removed v4 flow.
	data.erase("draft_pending")
	data.erase("draft_offers")
	data.erase("draft_rerolled")
	data.erase("drafted_days")

	# The merchant and Rowan's target did not exist in v4: start them empty.
	var merchant = data.get("merchant", {})
	if typeof(merchant) != TYPE_DICTIONARY:
		merchant = {}
	if not merchant.has("offers"):
		merchant["offers"] = []
	if not merchant.has("offers_day"):
		merchant["offers_day"] = 0
	if not merchant.has("offers_cycle"):
		merchant["offers_cycle"] = 0
	if not merchant.has("purchased_days"):
		merchant["purchased_days"] = []
	data["merchant"] = merchant

	var rowan = data.get("rowan", {})
	if typeof(rowan) != TYPE_DICTIONARY:
		rowan = {}
	if not rowan.has("target"):
		rowan["target"] = {"x": Rowan.HOME.x, "y": Rowan.HOME.y}
	if not rowan.has("target_node"):
		rowan["target_node"] = -1
	data["rowan"] = rowan
	return data


## v6 adds maxHp to the canonical tower row and teaches the checkpoint to carry
## its own defense snapshot. Old checkpoints never stored defenses, so a missing
## key becomes an empty snapshot. It is deliberately not inferred from the
## top-level towers: the checkpoint describes a different moment in the run.
func _migrate_v5(data: Dictionary) -> Dictionary:
	data["version"] = 6
	var towers: Array = []
	var raw_towers = data.get("towers", [])
	if typeof(raw_towers) == TYPE_ARRAY:
		for entry in raw_towers:
			if typeof(entry) != TYPE_DICTIONARY:
				push_warning("save v6: dropping a tower row that is not an object")
				continue
			var row := _canonical_v6_tower_row(entry as Dictionary)
			if row.is_empty():
				continue
			towers.append(row)
	data["towers"] = towers

	var checkpoint: Dictionary = {}
	var raw_checkpoint = data.get("checkpoint", {})
	if typeof(raw_checkpoint) == TYPE_DICTIONARY:
		checkpoint = raw_checkpoint
	# An empty checkpoint means "no rewind exists"; keep it empty. A real
	# pre-v1.7 checkpoint had no defenses, so its snapshot is explicitly empty.
	if not checkpoint.is_empty() and not checkpoint.has("towers"):
		checkpoint["towers"] = []
	data["checkpoint"] = checkpoint
	return data


## Convert one pre-v6 tower row into the eight-key persistent shape. Invalid
## positions drop the row, matching the v4 migration's handling of bad anchors.
func _canonical_v6_tower_row(source: Dictionary) -> Dictionary:
	var x := 0.0
	var y := 0.0
	if source.has("x") and source.has("y"):
		if not _is_number(source["x"]) or not _is_number(source["y"]):
			return {}
		x = float(source["x"])
		y = float(source["y"])
		if not is_finite(x) or not is_finite(y):
			return {}
	elif source.has("pad"):
		if not _is_number(source["pad"]):
			return {}
		var pad_value := float(source["pad"])
		if not is_finite(pad_value) or pad_value != floor(pad_value):
			return {}
		var pad_index := int(pad_value)
		if pad_index < 0 or pad_index >= WorldLayout.PADS.size():
			return {}
		var anchor: Vector2 = WorldLayout.PADS[pad_index]
		x = anchor.x
		y = anchor.y
	else:
		return {}

	var type := String(source.get("type", ""))
	var level := 1
	var raw_level = source.get("level", 1)
	if _is_number(raw_level):
		var level_value := float(raw_level)
		if is_finite(level_value) and level_value >= 1.0 and level_value == floor(level_value):
			level = int(level_value)

	var max_hp := _tower_hp_for(type, level)
	if source.has("maxHp") and _is_number(source["maxHp"]):
		var saved_max := float(source["maxHp"])
		if is_finite(saved_max) and saved_max > 0.0:
			max_hp = saved_max

	var broken := false
	if typeof(source.get("broken", false)) == TYPE_BOOL:
		broken = bool(source["broken"])

	var hp := 0.0 if broken else max_hp
	if source.has("hp") and _is_number(source["hp"]):
		var saved_hp := float(source["hp"])
		if is_finite(saved_hp) and saved_hp >= 0.0:
			hp = saved_hp

	var spent: Dictionary = {}
	var raw_spent = source.get("spent", {})
	if typeof(raw_spent) == TYPE_DICTIONARY:
		for key in (raw_spent as Dictionary).keys():
			if not _is_text(key):
				continue
			var value = (raw_spent as Dictionary)[key]
			if not _is_number(value):
				continue
			var amount := float(value)
			if is_finite(amount) and amount >= 0.0:
				spent[String(key)] = int(amount)

	return {
		"x": x,
		"y": y,
		"type": type,
		"level": level,
		"hp": hp,
		"maxHp": max_hp,
		"broken": broken,
		"spent": spent,
	}


func _tower_hp_for(type: String, level: int) -> float:
	if not TowerData.DEFS.has(type):
		return 0.0
	var levels: Array = TowerData.DEFS[type]["levels"]
	if level < 1 or level > levels.size():
		return 0.0
	return float((levels[level - 1] as Dictionary).get("hp", 0.0))


func _is_number(value) -> bool:
	var kind := typeof(value)
	return kind == TYPE_INT or kind == TYPE_FLOAT


func _is_text(value) -> bool:
	var kind := typeof(value)
	return kind == TYPE_STRING or kind == TYPE_STRING_NAME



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

	data["version"] = 3
	data["cycle"] = 1
	data["total_nights"] = int(data.get("day", 1))
	data["slots_total"] = slots
	data["slot_awards_claimed"] = []
	data["checkpoint"] = {}
	data["tent_max_hp"] = WorldLayout.TENT_MAX_HP + 40.0 * int(upgrades.get("tent", 0))
	data["dog"] = dog
	data["rowan"] = {}
	return data
