extends RefCounted
## Story 08b: save schema v3. A v2 save migrates into the cycle model without
## losing a tower, a v3 save round-trips the cycle state and the checkpoint, and
## an unknown version is still refused.


static func run(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = false
	check.call(GameData.ensure_loaded(), "save v3: data loads")

	# Preserve any real save so the suite never destroys a player's run.
	var had_run := SaveGame.has_run()
	var backup := FileAccess.get_file_as_string(SaveGame.RUN_PATH) if had_run else ""

	_test_v2_migration(check)
	_test_v2_slot_ceiling(check)
	_test_v3_round_trip(check)
	_test_unknown_version(check)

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
	check.call(not data.is_empty(), "save v3: a v2 save loads")
	check.call(int(data.get("version", 0)) == SaveGame.VERSION, "save v3: the version is upgraded")
	check.call(int(data.get("cycle", 0)) == 1, "save v3: a v2 save starts in cycle 1")
	check.call(int(data.get("total_nights", 0)) == 4, "save v3: total nights comes from the day")
	check.call(int(data.get("slots_total", 0)) == 3, "save v3: slots derive from standing towers")
	check.call((data.get("slot_awards_claimed", null) as Array).is_empty(),
		"save v3: no awards are claimed on migration")
	check.call((data.get("checkpoint", null) as Dictionary).is_empty(),
		"save v3: a migrated save has no checkpoint")
	check.call(int(data.get("dog", {}).get("weapon_level", 0)) == 2,
		"save v3: dog weapon level comes from upgrades")
	check.call(int(data.get("dog", {}).get("armor_level", 0)) == 1,
		"save v3: dog armor level comes from upgrades")
	check.call(is_equal_approx(float(data.get("tent_max_hp", 0.0)),
		WorldLayout.TENT_MAX_HP + 40.0), "save v3: the tent level sets its max HP")
	check.call((data.get("towers", []) as Array).size() == 3, "save v3: towers survive migration")


static func _test_v2_slot_ceiling(check: Callable) -> void:
	var towers: Array = []
	for i in range(6):
		towers.append({"pad": i, "type": "arrow", "level": 1, "hp": 70.0, "spent": {}, "broken": false})
	_write({"version": 2, "day": 5, "world_seed": 11, "resources": {}, "upgrades": {}, "towers": towers})
	check.call(int(SaveGame.load_run().get("slots_total", 0)) == 5,
		"save v3: derived slots clamp at the cap")
	_write({"version": 2, "day": 1, "world_seed": 11, "resources": {}, "upgrades": {}, "towers": []})
	check.call(int(SaveGame.load_run().get("slots_total", 0)) == 2,
		"save v3: a towerless v2 save keeps the starting slots")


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
	var pad := GameWorld.Pad.new(WorldLayout.PADS[4].x, WorldLayout.PADS[4].y)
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
	check.call(SaveGame.save_run(game), "save v3: a cycle save writes")

	var restored := Game.new()
	check.call(restored.try_resume(), "save v3: a cycle save resumes")
	check.call(restored.cycle == 2, "save v3: the cycle round-trips")
	check.call(restored.total_nights == 7, "save v3: total nights round-trip")
	check.call(restored.slots_total == 4, "save v3: build slots round-trip")
	check.call(restored.slot_awards_claimed.has(2) and restored.slot_awards_claimed.has(4),
		"save v3: claimed slot awards round-trip")
	check.call(not restored.checkpoint.is_empty(), "save v3: the checkpoint round-trips")
	check.call(int(restored.checkpoint.get("cycle", 0)) == 2,
		"save v3: the checkpoint keeps its cycle")
	check.call(restored.dog.weaponLevel == 3 and restored.dog.armorLevel == 2,
		"save v3: dog levels round-trip")
	check.call(restored.rowan_order == "gather" and restored.rowan.state == "working",
		"save v3: Rowan's order round-trips")
	check.call(restored.rowan_streak == 1, "save v3: Rowan's streak round-trips")
	check.call(int(restored.rowan_gain.get("wood", 0)) == 2,
		"save v3: Rowan's delivered instalments round-trip")
	check.call(restored.rowan.work_ticks == 1, "save v3: Rowan's worked instalments round-trip")
	check.call(is_equal_approx(restored.world.tent.maxHp, WorldLayout.TENT_MAX_HP + 40.0),
		"save v3: the tent max HP round-trips")
	check.call(restored.world.pads.size() == 1, "save v3: the saved tower brings its pad")
	check.call(is_equal_approx(restored.world.pads[0].x, WorldLayout.PADS[4].x)
		and is_equal_approx(restored.world.pads[0].y, WorldLayout.PADS[4].y),
		"save v3: the tower round-trips by coordinate")
	check.call(restored.world.pads[0].tower != null, "save v3: a tower round-trips")


static func _test_unknown_version(check: Callable) -> void:
	_write({"version": 99, "day": 9})
	check.call(SaveGame.load_run().is_empty(), "save v3: an unknown version is refused")


static func _write(data: Dictionary) -> void:
	_write_raw(JSON.stringify(data))


static func _write_raw(text: String) -> void:
	var f := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()
