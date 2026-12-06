extends RefCounted
## Save-schema regression coverage for v3/v4/v5 -> v6.
##
## A v3 save walks the whole chain, a v4 draft save migrates and resumes in the
## day, a v5 save gains maxHp and a checkpoint tower snapshot, and unsupported
## future versions are refused.


static func run(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = false
	check.call(FangMarks.ensure_loaded(), "save v6: marks load")

	var had_run := SaveGame.has_run()
	var backup := FileAccess.get_file_as_string(SaveGame.RUN_PATH) if had_run else ""

	_test_v3_fixture(check)
	_test_v4_migration(check)
	_test_v5_migration(check)
	_test_unsupported_versions(check)

	SaveGame.clear_run()
	if had_run:
		_write_raw(backup)
	SaveGame.suspended = was_suspended


static func _test_v3_fixture(check: Callable) -> void:
	_write({
		"version": 3,
		"cycle": 2,
		"total_nights": 7,
		"slots_total": 4,
		"slot_awards_claimed": [2, 4],
		"checkpoint": {
			"cycle": 2, "total_nights": 5, "day": 1,
			"resources": {"wood": 10, "stone": 6, "berries": 3, "herbs": 2},
			"upgrades": {"weapon": 2, "armor": 1, "fire": 1, "tent": 1},
			"slots_total": 4, "slot_awards_claimed": [2, 4],
			"tent_hp": 180.0, "tent_max_hp": 180.0,
		},
		"day": 3,
		"world_seed": 31,
		"resources": {"wood": 24, "stone": 12, "berries": 5, "herbs": 4},
		"upgrades": {"weapon": 2, "armor": 1, "fire": 1, "tent": 1},
		"dog": {"x": 256.0, "y": 174.0, "hp": 80.0, "weapon_level": 2, "armor_level": 1},
		"tent_hp": 160.0,
		"tent_max_hp": 180.0,
		"rowan": {"order": "gather", "last_order": "fortify", "streak": 1,
			"gain": {"wood": 2}, "state": "working", "x": 200.0, "y": 150.0,
			"work_time": 1.5, "work_ticks": 1, "facing": 1},
		"towers": [
			{"pad": 0, "type": "arrow", "level": 2, "hp": 100.0,
				"spent": {"wood": 12, "stone": 4}, "broken": false},
			{"pad": 1, "type": "bramble", "level": 1, "hp": 90.0,
				"spent": {"wood": 8, "herbs": 2}, "broken": false},
		],
	})

	var data := SaveGame.load_run()
	check.call(not data.is_empty(), "save v6: a v3 save loads")
	check.call(int(data.get("version", 0)) == 6, "save v6: a v3 save reaches v6")
	check.call(int(data.get("cycle", 0)) == 2, "save v6: the cycle survives")
	check.call(int(data.get("total_nights", 0)) == 7, "save v6: total nights survive")
	check.call(int(data.get("slots_total", 0)) == 4, "save v6: slots survive")
	check.call((data.get("slot_awards_claimed", []) as Array).size() == 2,
		"save v6: slot awards survive")
	var checkpoint: Dictionary = data.get("checkpoint", {})
	check.call(not checkpoint.is_empty(), "save v6: the checkpoint survives")
	check.call(int(checkpoint.get("cycle", 0)) == 2,
		"save v6: the checkpoint keeps its cycle")
	check.call(checkpoint.has("towers") and (checkpoint["towers"] as Array).is_empty(),
		"save v6: a v3 checkpoint's missing towers become []")
	check.call((data.get("marks", null) as Dictionary).is_empty(),
		"save v6: a migrated run owns no marks")
	check.call(int(data.get("widow_claimed_cycle", -1)) == 0,
		"save v6: no signature is claimed by migration")

	var towers: Array = data.get("towers", [])
	check.call(towers.size() == 2, "save v6: v3 towers survive migration")
	_assert_row(check, towers, WorldLayout.PADS[0], "arrow", 2, 100.0, 105.0, false,
		{"wood": 12, "stone": 4}, "save v6: v3 arrow")
	_assert_row(check, towers, WorldLayout.PADS[1], "bramble", 1, 90.0, 95.0, false,
		{"wood": 8, "herbs": 2}, "save v6: v3 bramble")
	for row in towers:
		check.call(not row.has("pad"), "save v6: pad indices are gone")

	var merchant: Dictionary = data.get("merchant", {})
	check.call(merchant.has("offers") and merchant.has("offers_day")
		and merchant.has("offers_cycle") and merchant.has("purchased_days"),
		"save v6: the merchant state is initialised")
	check.call((merchant.get("offers", []) as Array).is_empty(),
		"save v6: a migrated run has no merchant offers")
	var rowan: Dictionary = data.get("rowan", {})
	check.call(rowan.has("target"), "save v6: Rowan's target has a default")
	check.call(int(rowan.get("target_node", 99)) == -1,
		"save v6: a v3 Rowan has no node target")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v6: a v3 save resumes")
	check.call(restored.cycle == 2, "save v6: the resumed run keeps its cycle")
	check.call(restored.marks.is_empty(), "save v6: the resumed run starts unmarked")
	check.call(restored.checkpoint.size() > 0, "save v6: the resumed run keeps its rewind")
	check.call((restored.checkpoint.get("towers", []) as Array).is_empty(),
		"save v6: the resumed old checkpoint restores an empty defense set")
	check.call(restored.world.pads.size() == 2, "save v6: every saved tower brings a pad")
	check.call(_pad_at(restored, WorldLayout.PADS[0]) != null
		and _pad_at(restored, WorldLayout.PADS[1]) != null,
		"save v6: towers resume on their legacy anchors")
	check.call(restored.rowan_order == "gather", "save v6: Rowan's order round-trips")
	check.call(restored.dog.weaponLevel == 2 and restored.dog.armorLevel == 1,
		"save v6: dog levels round-trip")
	check.call(restored.phase == "day" and restored.merchant_offers.is_empty(),
		"save v6: an idle v3 save resumes in the day with no shop")


static func _test_v4_migration(check: Callable) -> void:
	_write({
		"version": 4,
		"cycle": 3,
		"total_nights": 12,
		"slots_total": 5,
		"slot_awards_claimed": [2, 4, 5],
		"checkpoint": {"cycle": 3, "total_nights": 10, "day": 1,
			"resources": {"wood": 8, "stone": 4, "berries": 3, "herbs": 2},
			"upgrades": {}, "slots_total": 5, "slot_awards_claimed": [2, 4, 5],
			"marks": {"cinder_fang": 1}, "widow_claimed_cycle": 0,
			"tent_hp": 140.0, "tent_max_hp": 140.0},
		"day": 3,
		"world_seed": 77,
		"resources": {"wood": 12, "stone": 8, "berries": 4, "herbs": 3},
		"upgrades": {"weapon": 1, "armor": 1, "fire": 0, "tent": 0},
		"dog": {"x": 240.0, "y": 160.0, "hp": 90.0, "weapon_level": 1, "armor_level": 1},
		"tent_hp": 140.0,
		"tent_max_hp": 140.0,
		"rowan": {},
		"towers": [
			{"pad": 2, "type": "arrow", "level": 1, "hp": 70.0,
				"spent": {"wood": 12, "stone": 4}, "broken": false},
			{"pad": 99, "type": "bramble", "level": 1, "hp": 90.0,
				"spent": {"wood": 8, "herbs": 2}, "broken": false},
		],
		"marks": {"cinder_fang": 2, "red_tooth": 1},
		"draft_pending": true,
		"draft_offers": ["guard", "regrow", "scavenge"],
		"draft_rerolled": true,
		"drafted_days": [2],
		"widow_claimed_cycle": 3,
	})

	var data := SaveGame.load_run()
	check.call(int(data.get("version", 0)) == 6, "save v6: a v4 save migrates to v6")
	var towers: Array = data.get("towers", [])
	check.call(towers.size() == 1, "save v6: an out-of-range pad is dropped")
	_assert_row(check, towers, WorldLayout.PADS[2], "arrow", 1, 70.0, 70.0, false,
		{"wood": 12, "stone": 4}, "save v6: v4 tower")
	check.call(not data.has("draft_pending") and not data.has("draft_offers")
		and not data.has("draft_rerolled") and not data.has("drafted_days"),
		"save v6: the v4 draft is removed")
	var checkpoint: Dictionary = data.get("checkpoint", {})
	check.call(checkpoint.has("towers") and (checkpoint["towers"] as Array).is_empty(),
		"save v6: a v4 checkpoint's missing towers become []")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v6: a mid-draft v4 save resumes")
	check.call(restored.phase == "day", "save v6: it resumes in the day")
	check.call(restored.merchant_offers.is_empty(), "save v6: no shop row is resumed")
	check.call(restored.phaseTime > 0.0, "save v6: the day clock is full")
	check.call(restored.marks.size() == 2, "save v6: mark stacks survive")
	check.call(int(restored.marks.get("cinder_fang", 0)) == 2, "save v6: mark stacks survive")
	check.call(int(restored.marks.get("red_tooth", 0)) == 1, "save v6: second mark survives")
	check.call(restored.widow_claimed_cycle == 3, "save v6: the Widow claim survives")
	check.call(restored.world.pads.size() == 1, "save v6: only the placed tower resumes")
	check.call(_pad_at(restored, WorldLayout.PADS[2]) != null,
		"save v6: the v4 tower resumes on its mapped anchor")
	check.call(restored.world.pads[0].tower != null
		and restored.world.pads[0].tower.maxHp == 70.0,
		"save v6: the migrated tower's maxHp is restored")
	check.call(restored.merchant_offers.is_empty() and restored.merchant_purchased_days.is_empty(),
		"save v6: the merchant starts empty")


static func _test_v5_migration(check: Callable) -> void:
	_write({
		"version": 5,
		"cycle": 2,
		"total_nights": 8,
		"slots_total": 4,
		"slot_awards_claimed": [2, 4],
		"checkpoint": {
			"cycle": 2, "total_nights": 7, "day": 1,
			"resources": {"wood": 9, "stone": 5, "berries": 3, "herbs": 2},
			"upgrades": {"weapon": 1, "armor": 0, "fire": 0, "tent": 0},
			"slots_total": 4, "slot_awards_claimed": [2, 4],
			"marks": {}, "widow_claimed_cycle": 0,
			"tent_hp": 130.0, "tent_max_hp": 130.0,
		},
		"day": 3,
		"world_seed": 55,
		"resources": {"wood": 18, "stone": 9, "berries": 4, "herbs": 3},
		"upgrades": {"weapon": 1, "armor": 0, "fire": 0, "tent": 0},
		"dog": {"x": 250.0, "y": 170.0, "hp": 85.0, "weapon_level": 1, "armor_level": 0},
		"tent_hp": 120.0,
		"tent_max_hp": 130.0,
		"rowan": {"order": "scout", "last_order": "gather", "streak": 0,
			"gain": {"wood": 1}, "state": "idle", "x": 214.0, "y": 152.0,
			"work_time": 0.0, "work_ticks": 0, "facing": 1,
			"target": {"x": 214.0, "y": 152.0}, "target_node": -1},
		"marks": {"cinder_fang": 1},
		"widow_claimed_cycle": 2,
		"merchant": {"offers": ["guard"], "offers_day": 2, "offers_cycle": 2,
			"purchased_days": [1]},
		"towers": [
			{"x": 210.0, "y": 150.0, "type": "arrow", "level": 2, "hp": 91.5,
				"spent": {"wood": 12, "stone": 4}, "broken": false},
			{"x": 270.5, "y": 180.25, "type": "bramble", "level": 1, "hp": 0.0,
				"spent": {"wood": 8, "herbs": 2}, "broken": true},
		],
	})

	var data := SaveGame.load_run()
	check.call(not data.is_empty(), "save v6: a v5 save loads")
	check.call(int(data.get("version", 0)) == 6, "save v6: a v5 save migrates to v6")
	var towers: Array = data.get("towers", [])
	check.call(towers.size() == 2, "save v6: v5 towers survive migration")
	_assert_row(check, towers, Vector2(210.0, 150.0), "arrow", 2, 91.5, 105.0, false,
		{"wood": 12, "stone": 4}, "save v6: v5 arrow")
	_assert_row(check, towers, Vector2(270.5, 180.25), "bramble", 1, 0.0, 95.0, true,
		{"wood": 8, "herbs": 2}, "save v6: v5 broken bramble")
	check.call((data.get("checkpoint", {}) as Dictionary).get("towers", null) == [],
		"save v6: a v5 checkpoint's missing towers become []")
	check.call((data.get("checkpoint", {}) as Dictionary).has("towers"),
		"save v6: the migrated v5 checkpoint owns a tower snapshot")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v6: a v5 save resumes")
	check.call(restored.world.pads.size() == 2, "save v6: both v5 towers resume")
	var arrow_pad = _pad_at(restored, Vector2(210.0, 150.0))
	var broken_pad = _pad_at(restored, Vector2(270.5, 180.25))
	check.call(arrow_pad != null and arrow_pad.tower != null
		and arrow_pad.tower.level == 2 and is_equal_approx(arrow_pad.tower.hp, 91.5)
		and is_equal_approx(arrow_pad.tower.maxHp, 105.0),
		"save v6: the v5 arrow keeps level/hp/maxHp by coordinate")
	check.call(broken_pad != null and broken_pad.tower != null
		and broken_pad.tower.broken and is_equal_approx(broken_pad.tower.hp, 0.0)
		and is_equal_approx(broken_pad.tower.maxHp, 95.0),
		"save v6: the v5 broken tower stays broken by coordinate")
	check.call(restored.cycle == 2 and restored.total_nights == 8,
		"save v6: the v5 cycle counters survive")
	check.call(restored.marks.get("cinder_fang", 0) == 1,
		"save v6: the v5 mark survives")
	check.call(restored.merchant_offers == ["guard"],
		"save v6: the v5 merchant offer survives")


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
