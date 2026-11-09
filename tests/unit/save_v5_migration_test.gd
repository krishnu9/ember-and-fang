extends RefCounted
## Story 001: save schema v5. A v3 save walks the whole chain (v3 -> v4 -> v5)
## so pad indices become coordinates, a v4 draft save migrates and resumes in
## the day with no draft, and a v5 save round-trips towers by coordinate, the
## merchant's offers and Rowan's target.


static func run(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = false
	check.call(FangMarks.ensure_loaded(), "save v5: marks load")

	var had_run := SaveGame.has_run()
	var backup := FileAccess.get_file_as_string(SaveGame.RUN_PATH) if had_run else ""

	_test_v3_fixture(check)
	_test_v4_migration(check)
	_test_v5_round_trip(check)
	_test_unknown_version(check)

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
	check.call(not data.is_empty(), "save v5: a v3 save loads")
	check.call(int(data.get("version", 0)) == 5, "save v5: a v3 save reaches v5")
	check.call(int(data.get("cycle", 0)) == 2, "save v5: the cycle survives")
	check.call(int(data.get("total_nights", 0)) == 7, "save v5: total nights survive")
	check.call(int(data.get("slots_total", 0)) == 4, "save v5: slots survive")
	check.call((data.get("slot_awards_claimed", []) as Array).size() == 2,
		"save v5: slot awards survive")
	check.call(not (data.get("checkpoint", {}) as Dictionary).is_empty(),
		"save v5: the checkpoint survives")
	check.call(int((data.get("checkpoint", {}) as Dictionary).get("cycle", 0)) == 2,
		"save v5: the checkpoint keeps its cycle")
	check.call((data.get("marks", null) as Dictionary).is_empty(),
		"save v5: a migrated run owns no marks")
	check.call(int(data.get("widow_claimed_cycle", -1)) == 0,
		"save v5: no signature is claimed by migration")

	# The v4 step ran: pad indices became coordinates, so a v3 save cannot have
	# jumped straight from 3 to the current schema.
	var towers: Array = data.get("towers", [])
	check.call(towers.size() == 2, "save v5: towers survive migration")
	check.call(is_equal_approx(float(towers[0].get("x", -1.0)), WorldLayout.PADS[0].x)
		and is_equal_approx(float(towers[0].get("y", -1.0)), WorldLayout.PADS[0].y),
		"save v5: a v3 tower maps to its legacy anchor")
	check.call(not towers[0].has("pad"), "save v5: pad indices are gone")
	check.call(not data.has("draft_pending") and not data.has("draft_offers")
		and not data.has("draft_rerolled") and not data.has("drafted_days"),
		"save v5: the v4 draft is removed")

	var merchant: Dictionary = data.get("merchant", {})
	check.call(merchant.has("offers") and merchant.has("offers_day")
		and merchant.has("offers_cycle") and merchant.has("purchased_days"),
		"save v5: the merchant state is initialised")
	check.call((merchant.get("offers", []) as Array).is_empty(),
		"save v5: a migrated run has no merchant offers")
	var rowan: Dictionary = data.get("rowan", {})
	check.call(rowan.has("target"), "save v5: Rowan's target has a default")
	check.call(int(rowan.get("target_node", 99)) == -1,
		"save v5: a v4 Rowan has no node target")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v5: a v3 save resumes")
	check.call(restored.cycle == 2, "save v5: the resumed run keeps its cycle")
	check.call(restored.marks.is_empty(), "save v5: the resumed run starts unmarked")
	check.call(restored.checkpoint.size() > 0, "save v5: the resumed run keeps its rewind")
	check.call(restored.world.pads.size() == 2, "save v5: every saved tower brings a pad")
	check.call(restored.world.pads[1].tower != null, "save v5: a tower round-trips")
	check.call(restored.rowan_order == "gather", "save v5: Rowan's order round-trips")
	check.call(restored.dog.weaponLevel == 2 and restored.dog.armorLevel == 1,
		"save v5: dog levels round-trip")
	check.call(restored.phase == "day" and restored.merchant_offers.is_empty(),
		"save v5: an idle v3 save resumes in the day with no shop")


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
	check.call(int(data.get("version", 0)) == 5, "save v5: a v4 save migrates to v5")
	var towers: Array = data.get("towers", [])
	check.call(towers.size() == 1, "save v5: an out-of-range pad is dropped")
	check.call(is_equal_approx(float(towers[0].get("x", -1.0)), WorldLayout.PADS[2].x),
		"save v5: a v4 tower maps to its legacy anchor")
	check.call(not data.has("draft_pending") and not data.has("draft_offers")
		and not data.has("draft_rerolled") and not data.has("drafted_days"),
		"save v5: the v4 draft is removed")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v5: a mid-draft v4 save resumes")
	check.call(restored.phase == "day", "save v5: it resumes in the day")
	check.call(restored.merchant_offers.is_empty(), "save v5: no shop row is resumed")
	check.call(restored.phaseTime > 0.0, "save v5: the day clock is full")
	check.call(restored.marks.size() == 2, "save v5: mark stacks survive")
	check.call(int(restored.marks.get("cinder_fang", 0)) == 2, "save v5: mark stacks survive")
	check.call(int(restored.marks.get("red_tooth", 0)) == 1, "save v5: second mark survives")
	check.call(restored.widow_claimed_cycle == 3, "save v5: the Widow claim survives")
	check.call(restored.world.pads.size() == 1, "save v5: only the placed tower resumes")
	check.call(restored.merchant_offers.is_empty() and restored.merchant_purchased_days.is_empty(),
		"save v5: the merchant starts empty")


static func _test_v5_round_trip(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.cycle = 3
	game.day = 2
	game.slots_total = 4
	game.resources = {"wood": 200, "stone": 200, "berries": 20, "herbs": 200}
	var pad := GameWorld.Pad.new(240.0, 86.0)
	game.world.pads.append(pad)
	check.call(game.try_build("arrow", pad), "save v5: a placed tower builds")
	game.merchant_offers = ["guard", "regrow", "scavenge"]
	game.merchant_offers_day = 2
	game.merchant_offers_cycle = 3
	game.merchant_purchased_days = [1]
	game.rowan.target = Vector2(300.0, 120.0)
	game.rowan.target_node = 4
	game.phase = "day"
	check.call(SaveGame.save_run(game), "save v5: a day save writes")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v5: a v5 save resumes")
	check.call(restored.world.pads.size() == 1, "save v5: the tower's pad round-trips")
	check.call(is_equal_approx(restored.world.pads[0].x, 240.0)
		and is_equal_approx(restored.world.pads[0].y, 86.0),
		"save v5: the tower's coordinates round-trip")
	var tower = restored.world.pads[0].tower
	check.call(tower != null and tower.type == "arrow" and tower.level == 1,
		"save v5: the tower round-trips")
	check.call(restored.merchant_offers == ["guard", "regrow", "scavenge"],
		"save v5: the merchant offers round-trip")
	check.call(restored.merchant_offers_day == 2 and restored.merchant_offers_cycle == 3,
		"save v5: the offer day and cycle round-trip")
	check.call(restored.merchant_purchased_days == [1],
		"save v5: the purchase lock round-trips")
	check.call(restored.rowan.target.is_equal_approx(Vector2(300.0, 120.0)),
		"save v5: Rowan's target round-trips")
	check.call(restored.rowan.target_node == 4, "save v5: Rowan's node target round-trips")
	check.call(restored.phase == "day" and is_equal_approx(restored.phaseTime, restored.dayLength),
		"save v5: a v5 save resumes with a full day")


static func _test_unknown_version(check: Callable) -> void:
	_write({"version": 99, "day": 9})
	check.call(SaveGame.load_run().is_empty(), "save v5: an unknown version is refused")
	_write({"version": 6, "day": 9})
	check.call(SaveGame.load_run().is_empty(), "save v5: a version above 5 is refused")


static func _write(data: Dictionary) -> void:
	_write_raw(JSON.stringify(data))


static func _write_raw(text: String) -> void:
	var f := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()
