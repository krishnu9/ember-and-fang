extends RefCounted
## v1.7 content/save integration: data tables load from JSON, a normal v6 run
## round-trips every persistent field and both tower snapshots, empty pads are
## omitted, spent values restore as integers, and future versions are refused.

const TOWER_ROW_KEYS := ["x", "y", "type", "level", "hp", "maxHp", "broken", "spent"]


static func run(check: Callable) -> void:
	# This test exercises the save path on purpose; the suite suspends it.
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = false
	check.call(GameData.ensure_loaded(), "data: tables load")
	check.call(GameData.last_error == "", "data: no load error")
	check.call(GameData.enemies.has("boss") and GameData.enemies.size() == 6, "data: six enemy types")
	check.call(GameData.towers.has("brazier") and GameData.towers.size() == 4, "data: four towers")
	check.call(GameData.waves.size() == 3, "data: three waves")

	var w1 := WaveRunner.build_waves(1)
	var w1_counts := _counts(w1[0]["groups"])
	check.call(int(w1_counts.get("crawler", 0)) == 4, "data: night 1 wave 1 crawlers")
	check.call(not w1_counts.has("runner"), "data: runners start night 3")

	var w5 := WaveRunner.build_waves(5)
	var w5_counts := _counts(w5[2]["groups"])
	check.call(int(w5_counts.get("boss", 0)) == 1, "data: boss on night 5")
	check.call(int(w5_counts.get("armored", 0)) == 4, "data: four carapaces on night 5")

	# Preserve any real save so the suite never destroys a player's run.
	var had_run := SaveGame.has_run()
	var backup := FileAccess.get_file_as_string(SaveGame.RUN_PATH) if had_run else ""

	_test_v6_round_trip(check)
	_test_unsupported_versions(check)

	SaveGame.clear_run()
	if had_run:
		_write_raw(backup)
	SaveGame.suspended = was_suspended


static func _test_v6_round_trip(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.cycle = 3
	game.total_nights = 12
	game.slots_total = 5
	game.slot_awards_claimed = [2, 4, 5]
	game.upgrades = {"weapon": 2, "armor": 1, "fire": 3, "tent": 2}
	game.world_seed = 4321
	game.resources = {"wood": 200, "stone": 200, "berries": 20, "herbs": 20}

	var empty_before := Vector2(WorldLayout.PADS[6].x, WorldLayout.PADS[6].y)
	var arrow_at := Vector2(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	var empty_between := Vector2(WorldLayout.PADS[5].x, WorldLayout.PADS[5].y)
	var bramble_at := Vector2(WorldLayout.PADS[1].x, WorldLayout.PADS[1].y)

	# Empty scaffolding is live-only. It must not be saved, and its position
	# before the first occupied pad is the regression ordering.
	game.world.pads.append(GameWorld.Pad.new(empty_before.x, empty_before.y))
	var arrow_pad := GameWorld.Pad.new(arrow_at.x, arrow_at.y)
	game.world.pads.append(arrow_pad)
	check.call(game.try_build("arrow", arrow_pad), "save: an arrow tower builds")
	game.capture_checkpoint()
	var checkpoint_expected := Towers.snapshot(game)
	var checkpoint_wood := int(game.checkpoint["resources"]["wood"])
	var checkpoint_stone := int(game.checkpoint["resources"]["stone"])

	check.call(Towers.upgrade(game, arrow_pad), "save: the arrow upgrades to level 2")
	check.call(Towers.upgrade(game, arrow_pad), "save: the arrow upgrades to level 3")
	game.world.pads.append(GameWorld.Pad.new(empty_between.x, empty_between.y))
	var bramble_pad := GameWorld.Pad.new(bramble_at.x, bramble_at.y)
	game.world.pads.append(bramble_pad)
	check.call(game.try_build("bramble", bramble_pad), "save: a bramble builds")
	bramble_pad.tower.hp = 60.5

	game.day = 4
	game.resources = {"wood": 47, "stone": 33, "berries": 8, "herbs": 6}
	game.world.tent.maxHp = WorldLayout.TENT_MAX_HP + 80.0
	game.world.tent.hp = 177.5
	game.dog.x = 201.5
	game.dog.y = 143.25
	game.dog.hp = 66.5
	game.dog.weaponLevel = 2
	game.dog.armorLevel = 1
	game.rowan_order = "scout"
	game.rowan_last_order = "gather"
	game.rowan_streak = 2
	game.rowan_gain = {"wood": 3, "stone": 2}
	game.rowan.state = "working"
	game.rowan.x = 150.25
	game.rowan.y = 90.5
	game.rowan.work_time = 1.25
	game.rowan.work_ticks = 2
	game.rowan.facing = -1
	game.rowan.target = Vector2(300.0, 120.0)
	game.rowan.target_node = 4
	game.marks = {"cinder_fang": 2, "red_tooth": 1}
	game.widow_claimed_cycle = 2
	game.merchant_offers = ["guard", "regrow", "scavenge"]
	game.merchant_offers_day = 4
	game.merchant_offers_cycle = 3
	game.merchant_purchased_days = [1, 3]
	game.phase = "day"
	check.call(SaveGame.save_run(game), "save: writes at a day boundary")

	var raw := SaveGame.load_run()
	check.call(int(raw.get("version", 0)) == 6, "save: the current schema is v6")
	check.call(int(raw.get("cycle", 0)) == 3 and int(raw.get("total_nights", 0)) == 12,
		"save: cycle counters are written")
	var raw_towers: Array = raw.get("towers", [])
	check.call(raw_towers.size() == 2, "save: only occupied pads are written")
	_assert_row(check, raw_towers, empty_before, true, "save: no empty row before defenses")
	_assert_row(check, raw_towers, empty_between, true, "save: no empty row between defenses")
	_assert_row(check, raw_towers, arrow_at, false, "save: current arrow row")
	_assert_row(check, raw_towers, bramble_at, false, "save: current bramble row")
	var raw_checkpoint: Dictionary = raw.get("checkpoint", {})
	var checkpoint_rows: Array = raw_checkpoint.get("towers", [])
	check.call(checkpoint_rows.size() == 1, "save: the checkpoint snapshot is written")
	_assert_row(check, checkpoint_rows, arrow_at, false, "save: checkpoint arrow row")

	var restored := Game.new()
	check.call(restored.try_resume(), "save: resumes")
	check.call(restored.cycle == 3 and restored.total_nights == 12,
		"save: cycle counters round-trip")
	check.call(restored.slots_total == 5, "save: build slots round-trip")
	check.call(restored.slot_awards_claimed == [2, 4, 5],
		"save: claimed slot awards round-trip as integers")
	check.call(restored.day == 4 and restored.world_seed == 4321,
		"save: day and world seed round-trip")
	check.call(int(restored.resources["wood"]) == 47
		and int(restored.resources["stone"]) == 33
		and int(restored.resources["berries"]) == 8
		and int(restored.resources["herbs"]) == 6,
		"save: resources round-trip")
	check.call(int(restored.upgrades["weapon"]) == 2
		and int(restored.upgrades["armor"]) == 1
		and int(restored.upgrades["fire"]) == 3
		and int(restored.upgrades["tent"]) == 2,
		"save: camp upgrades round-trip")
	check.call(restored.dog.x == 201.5 and restored.dog.y == 143.25
		and restored.dog.hp == 66.5, "save: dog position and hp round-trip")
	check.call(restored.dog.weaponLevel == 2 and restored.dog.armorLevel == 1,
		"save: dog levels round-trip")
	check.call(is_equal_approx(restored.world.tent.maxHp, WorldLayout.TENT_MAX_HP + 80.0)
		and is_equal_approx(restored.world.tent.hp, 177.5),
		"save: tent hp and maxHp round-trip")
	check.call(restored.rowan_order == "scout" and restored.rowan_last_order == "gather"
		and restored.rowan_streak == 2, "save: Rowan's order state round-trips")
	check.call(int(restored.rowan_gain.get("wood", 0)) == 3
		and int(restored.rowan_gain.get("stone", 0)) == 2,
		"save: Rowan's instalments round-trip")
	check.call(restored.rowan.state == "working" and restored.rowan.x == 150.25
		and restored.rowan.y == 90.5 and restored.rowan.work_time == 1.25
		and restored.rowan.work_ticks == 2 and restored.rowan.facing == -1,
		"save: Rowan's working state round-trips")
	check.call(restored.rowan.target.is_equal_approx(Vector2(300.0, 120.0))
		and restored.rowan.target_node == 4,
		"save: Rowan's target round-trips")
	check.call(int(restored.marks.get("cinder_fang", 0)) == 2
		and int(restored.marks.get("red_tooth", 0)) == 1,
		"save: Fang Marks round-trip")
	check.call(restored.widow_claimed_cycle == 2,
		"save: the Widow claim round-trips")
	check.call(restored.merchant_offers == ["guard", "regrow", "scavenge"]
		and restored.merchant_offers_day == 4
		and restored.merchant_offers_cycle == 3
		and restored.merchant_purchased_days == [1, 3],
		"save: merchant state round-trips")

	check.call(restored.world.pads.size() == 2, "save: empty pads are omitted")
	check.call(_pad_at(restored, empty_before) == null
		and _pad_at(restored, empty_between) == null,
		"save: no empty pad is reconstructed")
	check.call(not _has_duplicate_coordinates(restored.world.pads),
		"save: restored pads are unique")
	var arrow = _tower_at(restored, arrow_at)
	var bramble = _tower_at(restored, bramble_at)
	check.call(arrow != null and arrow.type == "arrow" and arrow.level == 3,
		"save: the arrow restores at level 3")
	check.call(arrow != null and is_equal_approx(arrow.hp, 145.0)
		and is_equal_approx(arrow.maxHp, 145.0),
		"save: the arrow's exact hp and maxHp restore")
	check.call(arrow != null and arrow.spent == {"wood": 48, "stone": 28},
		"save: the arrow's build and upgrade spend restores")
	check.call(arrow != null and typeof(arrow.spent["wood"]) == TYPE_INT,
		"save: restored arrow spent is integer")
	check.call(bramble != null and bramble.type == "bramble"
		and is_equal_approx(bramble.hp, 60.5)
		and is_equal_approx(bramble.maxHp, 95.0),
		"save: the damaged bramble keeps its exact hp")
	check.call(bramble != null and bramble.spent == {"wood": 8, "herbs": 2}
		and typeof(bramble.spent["herbs"]) == TYPE_INT,
		"save: restored bramble spent is integer")

	_assert_row(check, checkpoint_rows, arrow_at, false, "save: checkpoint row before change")
	check.call(int(raw_checkpoint.get("resources", {}).get("wood", 0)) == checkpoint_wood
		and int(raw_checkpoint.get("resources", {}).get("stone", 0)) == checkpoint_stone,
		"save: checkpoint resources round-trip")
	check.call(restored.checkpoint.has("towers")
		and (restored.checkpoint["towers"] as Array).size() == 1,
		"save: the restored checkpoint owns one tower")
	_assert_rows_equal(check, checkpoint_expected, restored.checkpoint["towers"],
		"save: checkpoint snapshot")

	check.call(restored.restore_checkpoint(), "save: the round-tripped checkpoint rewinds")
	_assert_rows_equal(check, checkpoint_expected, Towers.snapshot(restored),
		"save: checkpoint restore after load")
	check.call(restored.world.pads.size() == 1
		and _tower_at(restored, arrow_at) != null,
		"save: the checkpoint rewind returns the dawn defense")
	check.call(_tower_at(restored, bramble_at) == null,
		"save: the checkpoint rewind removes the later build")
	check.call(typeof(_tower_at(restored, arrow_at).spent["wood"]) == TYPE_INT,
		"save: the rewound checkpoint's spent is integer")


static func _test_unsupported_versions(check: Callable) -> void:
	_write({"version": 7, "day": 9})
	check.call(SaveGame.load_run().is_empty(), "save: version 7 is refused")
	_write({"version": 99, "day": 9})
	check.call(SaveGame.load_run().is_empty(), "save: an unknown version is refused")


static func _assert_row(check: Callable, rows: Array, at: Vector2, absent: bool,
		label: String) -> void:
	var row := _row_at(rows, at)
	if absent:
		check.call(row.is_empty(), label)
		return
	check.call(not row.is_empty(), label)
	if row.is_empty():
		return
	var keys: Array = row.keys()
	keys.sort()
	var wanted: Array = TOWER_ROW_KEYS.duplicate()
	wanted.sort()
	check.call(keys == wanted, "%s: canonical keys" % label)
	check.call(typeof(row.get("spent")) == TYPE_DICTIONARY, "%s: spent dictionary" % label)


static func _spent_equal(a, b) -> bool:
	if typeof(a) != TYPE_DICTIONARY or typeof(b) != TYPE_DICTIONARY:
		return false
	if (a as Dictionary).size() != (b as Dictionary).size():
		return false
	for key in (a as Dictionary).keys():
		if not (b as Dictionary).has(key):
			return false
		if int((a as Dictionary)[key]) != int((b as Dictionary)[key]):
			return false
	return true


static func _assert_rows_equal(check: Callable, expected: Array, actual: Array,
		label: String) -> void:
	check.call(actual.size() == expected.size(), "%s: snapshot size" % label)
	if actual.size() != expected.size():
		return
	for expected_row in expected:
		var at := Vector2(float(expected_row["x"]), float(expected_row["y"]))
		var actual_row := _row_at(actual, at)
		check.call(not actual_row.is_empty(),
			"%s: row at (%.1f, %.1f)" % [label, at.x, at.y])
		if actual_row.is_empty():
			continue
		for key in TOWER_ROW_KEYS:
			if key == "spent":
				check.call(_spent_equal(actual_row.get(key), expected_row.get(key)),
					"%s: spent at (%.1f, %.1f)" % [label, at.x, at.y])
			else:
				check.call(actual_row.get(key) == expected_row.get(key),
					"%s: %s at (%.1f, %.1f)" % [label, key, at.x, at.y])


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


static func _tower_at(game: Game, at: Vector2) -> Tower:
	var pad = _pad_at(game, at)
	return pad.tower if pad != null else null


static func _has_duplicate_coordinates(pads: Array) -> bool:
	for i in range(pads.size()):
		for j in range(i + 1, pads.size()):
			var a = pads[i]
			var b = pads[j]
			if is_equal_approx(a.x, b.x) and is_equal_approx(a.y, b.y):
				return true
	return false


static func _write(data: Dictionary) -> void:
	_write_raw(JSON.stringify(data))


static func _write_raw(text: String) -> void:
	var f := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _counts(groups: Array) -> Dictionary:
	var out := {}
	for g in groups:
		out[g["type"]] = int(g["count"])
	return out
