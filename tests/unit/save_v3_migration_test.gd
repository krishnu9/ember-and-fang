extends RefCounted
## Save-schema regression coverage for the legacy-to-v6 chain.
##
## A v2 save migrates through the cycle model and coordinate pads, the v3 cycle
## save round-trips its tower and checkpoint at v6, legacy `pad` rows still
## restore directly, and unsupported versions are refused.


static func run(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = false
	check.call(GameData.ensure_loaded(), "save v6: data loads")

	# Preserve any real save so the suite never destroys a player's run.
	var had_run := SaveGame.has_run()
	var backup := FileAccess.get_file_as_string(SaveGame.RUN_PATH) if had_run else ""

	_test_v2_migration(check)
	_test_v2_slot_ceiling(check)
	_test_legacy_pad_rows_restore(check)
	_test_v3_round_trip(check)
	_test_unsupported_versions(check)

	SaveGame.clear_run()
	if had_run:
		_write_raw(backup)
	SaveGame.suspended = was_suspended


static func _test_v2_migration(check: Callable) -> void:
	var towers := [
		{"pad": 0, "type": "arrow", "level": 2, "hp": 100.0, "spent": {"wood": 12, "stone": 4}, "broken": false},
		{"pad": 1, "type": "bramble", "level": 1, "hp": 90.0, "spent": {"wood": 8, "herbs": 2}, "broken": false},
		{"pad": 2, "type": "brazier", "level": 1, "hp": 70.0, "spent": {"wood": 6, "stone": 10, "herbs": 1}, "broken": false},
	]
	_write({
		"version": 2,
		"day": 4,
		"world_seed": 23,
		"resources": {"wood": 30, "stone": 20, "berries": 5, "herbs": 4},
		"upgrades": {"weapon": 2, "armor": 1, "fire": 0, "tent": 1},
		"dog": {"x": 256.0, "y": 174.0, "hp": 80.0},
		"tent_hp": 150.0,
		"towers": towers,
	})

	var data := SaveGame.load_run()
	check.call(not data.is_empty(), "save v6: a v2 save loads")
	check.call(int(data.get("version", 0)) == SaveGame.VERSION,
		"save v6: a v2 save reaches the current version")
	check.call(int(data.get("cycle", 0)) == 1, "save v6: a v2 save starts in cycle 1")
	check.call(int(data.get("total_nights", 0)) == 4, "save v6: total nights comes from the day")
	check.call(int(data.get("slots_total", 0)) == 3,
		"save v6: slots derive from standing towers")
	check.call((data.get("slot_awards_claimed", null) as Array).is_empty(),
		"save v6: no awards are claimed on migration")
	check.call((data.get("checkpoint", null) as Dictionary).is_empty(),
		"save v6: a migrated v2 save has no checkpoint")
	check.call(int(data.get("dog", {}).get("weapon_level", 0)) == 2,
		"save v6: dog weapon level comes from upgrades")
	check.call(int(data.get("dog", {}).get("armor_level", 0)) == 1,
		"save v6: dog armor level comes from upgrades")
	check.call(is_equal_approx(float(data.get("tent_max_hp", 0.0)),
		WorldLayout.TENT_MAX_HP + 40.0), "save v6: the tent level sets its max HP")

	var migrated: Array = data.get("towers", [])
	check.call(migrated.size() == 3, "save v6: towers survive migration")
	_assert_row(check, migrated, WorldLayout.PADS[0], "arrow", 2, 100.0, 105.0, false,
		{"wood": 12, "stone": 4}, "save v6: v2 arrow")
	_assert_row(check, migrated, WorldLayout.PADS[1], "bramble", 1, 90.0, 95.0, false,
		{"wood": 8, "herbs": 2}, "save v6: v2 bramble")
	_assert_row(check, migrated, WorldLayout.PADS[2], "brazier", 1, 70.0, 80.0, false,
		{"wood": 6, "stone": 10, "herbs": 1}, "save v6: v2 brazier")
	for row in migrated:
		check.call(not row.has("pad"), "save v6: migrated tower rows no longer use pad indices")


static func _test_v2_slot_ceiling(check: Callable) -> void:
	var towers: Array = []
	for i in range(6):
		towers.append({"pad": i, "type": "arrow", "level": 1, "hp": 70.0, "spent": {}, "broken": false})
	_write({"version": 2, "day": 5, "world_seed": 11, "resources": {}, "upgrades": {}, "towers": towers})
	check.call(int(SaveGame.load_run().get("slots_total", 0)) == 5,
		"save v6: derived slots clamp at the cap")
	_write({"version": 2, "day": 1, "world_seed": 11, "resources": {}, "upgrades": {}, "towers": []})
	check.call(int(SaveGame.load_run().get("slots_total", 0)) == 2,
		"save v6: a towerless v2 save keeps the starting slots")


static func _test_legacy_pad_rows_restore(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	var legacy := [{
		"pad": 3,
		"type": "arrow",
		"level": 2,
		"hp": 88.0,
		"spent": {"wood": 12.0, "stone": 4.0},
		"broken": false,
	}]
	check.call(Towers.validate(legacy), "save v6: a legacy pad row validates")
	check.call(Towers.restore_snapshot(game, legacy), "save v6: a legacy pad row restores")
	var pad = _pad_at(game, WorldLayout.PADS[3])
	check.call(pad != null and pad.tower != null,
		"save v6: the legacy pad index resolves to its anchor")
	if pad != null and pad.tower != null:
		var tower: Tower = pad.tower
		check.call(tower.type == "arrow" and tower.level == 2,
			"save v6: the legacy row keeps type and level")
		check.call(is_equal_approx(tower.hp, 88.0) and is_equal_approx(tower.maxHp, 105.0),
			"save v6: the legacy row fills maxHp from tower data")
		check.call(tower.spent == {"wood": 12, "stone": 4},
			"save v6: the legacy spent record is normalised")
		check.call(typeof(tower.spent["wood"]) == TYPE_INT,
			"save v6: restored legacy spent values are integers")

	var out_of_range := [{"pad": 99, "type": "arrow", "level": 1, "hp": 70.0}]
	check.call(not Towers.validate(out_of_range),
		"save v6: an out-of-range legacy pad is refused")
	var half_position := [{"x": 100.0, "type": "arrow", "level": 1, "hp": 70.0}]
	check.call(not Towers.validate(half_position),
		"save v6: a half-specified coordinate row is refused")


static func _test_v3_round_trip(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.cycle = 2
	game.total_nights = 7
	game.slots_total = 4
	game.slot_awards_claimed = [2, 4]
	game.upgrades = {"weapon": 3, "armor": 2, "fire": 1, "tent": 1}
	game.world.tent.maxHp = WorldLayout.TENT_MAX_HP + 40.0
	game.resources = {"wood": 44, "stone": 21, "berries": 6, "herbs": 7}
	game.dog.weaponLevel = 3
	game.dog.armorLevel = 2
	var at := Vector2(WorldLayout.PADS[4].x, WorldLayout.PADS[4].y)
	var pad := GameWorld.Pad.new(at.x, at.y)
	game.world.pads.append(pad)
	Towers.create(game, "arrow", pad)
	game.rowan_order = "gather"
	game.rowan_last_order = "fortify"
	game.rowan_streak = 1
	game.rowan_gain = {"wood": 2, "stone": 1}
	game.rowan.state = "working"
	game.rowan.x = 120.0
	game.rowan.y = 80.0
	game.rowan.work_ticks = 1
	game.rowan.work_time = 3.0
	game.capture_checkpoint()
	game.phase = "day"
	check.call(SaveGame.save_run(game), "save v6: a cycle save writes")

	var raw := SaveGame.load_run()
	check.call(int(raw.get("version", 0)) == SaveGame.VERSION,
		"save v6: a current-schema save reads back as v6")
	var raw_towers: Array = raw.get("towers", [])
	check.call(raw_towers.size() == 1, "save v6: the current tower row is written")
	_assert_row(check, raw_towers, at, "arrow", 1, 70.0, 70.0, false,
		{"wood": 12, "stone": 4}, "save v6: current tower")
	var raw_checkpoint: Dictionary = raw.get("checkpoint", {})
	check.call((raw_checkpoint.get("towers", []) as Array).size() == 1,
		"save v6: the checkpoint carries its own tower snapshot")
	_assert_row(check, raw_checkpoint.get("towers", []), at, "arrow", 1, 70.0, 70.0, false,
		{"wood": 12, "stone": 4}, "save v6: checkpoint tower")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v6: a cycle save resumes")
	check.call(restored.cycle == 2, "save v6: the cycle round-trips")
	check.call(restored.total_nights == 7, "save v6: total nights round-trip")
	check.call(restored.slots_total == 4, "save v6: build slots round-trip")
	check.call(restored.slot_awards_claimed.has(2) and restored.slot_awards_claimed.has(4),
		"save v6: claimed slot awards round-trip")
	check.call(not restored.checkpoint.is_empty(), "save v6: the checkpoint round-trips")
	check.call(int(restored.checkpoint.get("cycle", 0)) == 2,
		"save v6: the checkpoint keeps its cycle")
	_assert_row(check, restored.checkpoint.get("towers", []), at, "arrow", 1, 70.0, 70.0,
		false, {"wood": 12, "stone": 4}, "save v6: restored checkpoint tower")
	check.call(restored.dog.weaponLevel == 3 and restored.dog.armorLevel == 2,
		"save v6: dog levels round-trip")
	check.call(restored.rowan_order == "gather" and restored.rowan.state == "working",
		"save v6: Rowan's order round-trips")
	check.call(restored.rowan_streak == 1, "save v6: Rowan's streak round-trips")
	check.call(int(restored.rowan_gain.get("wood", 0)) == 2,
		"save v6: Rowan's delivered instalments round-trip")
	check.call(restored.rowan.work_ticks == 1,
		"save v6: Rowan's worked instalments round-trip")
	check.call(is_equal_approx(restored.world.tent.maxHp, WorldLayout.TENT_MAX_HP + 40.0),
		"save v6: the tent max HP round-trips")
	check.call(restored.world.pads.size() == 1, "save v6: the saved tower brings its pad")
	var restored_pad = _pad_at(restored, at)
	check.call(restored_pad != null and restored_pad.tower != null,
		"save v6: the tower round-trips by coordinate")
	check.call(restored_pad != null and restored_pad.tower != null
		and restored_pad.tower.spent == {"wood": 12, "stone": 4}
		and typeof(restored_pad.tower.spent["wood"]) == TYPE_INT,
		"save v6: restored current-tower spent is integer")


static func _test_unsupported_versions(check: Callable) -> void:
	_write({"version": 7, "day": 9})
	check.call(SaveGame.load_run().is_empty(), "save v6: version 7 is refused")
	_write({"version": 99, "day": 9})
	check.call(SaveGame.load_run().is_empty(), "save v6: an unknown version is refused")


static func _assert_row(check: Callable, rows: Array, at: Vector2, type: String,
		level: int, hp: float, max_hp: float, broken: bool, spent: Dictionary,
		label: String) -> void:
	var row := _row_at(rows, at)
	check.call(not row.is_empty(), "%s: row at (%.1f, %.1f)" % [label, at.x, at.y])
	if row.is_empty():
		return
	check.call(String(row.get("type", "")) == type, "%s: type" % label)
	check.call(int(row.get("level", 0)) == level, "%s: level" % label)
	check.call(is_equal_approx(float(row.get("hp", -1.0)), hp), "%s: hp" % label)
	check.call(is_equal_approx(float(row.get("maxHp", -1.0)), max_hp), "%s: maxHp" % label)
	check.call(bool(row.get("broken", not broken)) == broken, "%s: broken" % label)
	var actual_spent: Dictionary = row.get("spent", {})
	check.call(actual_spent.size() == spent.size(), "%s: spent keys" % label)
	for key in spent.keys():
		check.call(int(actual_spent.get(key, -1)) == int(spent[key]),
			"%s: spent %s" % [label, key])


static func _row_at(rows: Array, at: Vector2) -> Dictionary:
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if is_equal_approx(float(row.get("x", INF)), at.x) \
				and is_equal_approx(float(row.get("y", INF)), at.y):
			return row
	return {}


static func _pad_at(game: Game, at: Vector2):
	for pad in game.world.pads:
		if is_equal_approx(pad.x, at.x) and is_equal_approx(pad.y, at.y):
			return pad
	return null


static func _write(data: Dictionary) -> void:
	_write_raw(JSON.stringify(data))


static func _write_raw(text: String) -> void:
	var f := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()
