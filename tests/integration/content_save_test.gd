extends RefCounted
## Story 002 self-check: data tables load from JSON, and a run save round-trips.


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

	var game := Game.new()
	game.start_run()
	game.day = 3
	game.resources = {"wood": 41, "stone": 22, "berries": 9, "herbs": 5}
	game.upgrades = {"weapon": 1, "armor": 1, "fire": 0, "tent": 1}
	var pad := GameWorld.Pad.new(WorldLayout.PADS[2].x, WorldLayout.PADS[2].y)
	game.world.pads.append(pad)
	Towers.create(game, "arrow", pad)
	pad.tower.level = 2
	game.dog.hp = 77.0
	game.phase = "day"
	check.call(SaveGame.save_run(game), "save: writes at a day boundary")

	var restored := Game.new()
	check.call(restored.try_resume(), "save: resumes")
	check.call(restored.day == 3, "save: day round-trips")
	check.call(int(restored.resources["wood"]) == 41, "save: resources round-trip")
	check.call(int(restored.upgrades["tent"]) == 1, "save: upgrades round-trip")
	check.call(restored.dog.hp == 77.0, "save: dog hp round-trips")
	check.call(restored.world.pads.size() == 1, "save: the tower brings its pad back")
	var tower = restored.world.pads[0].tower
	check.call(tower != null and tower.type == "arrow" and tower.level == 2, "save: tower round-trips")
	check.call(is_equal_approx(restored.world.pads[0].x, WorldLayout.PADS[2].x)
		and is_equal_approx(restored.world.pads[0].y, WorldLayout.PADS[2].y),
		"save: the tower restores by coordinate")

	# An unknown schema version must be refused, not loaded.
	var f := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
	f.store_string('{"version": 99, "day": 9}')
	f.close()
	check.call(SaveGame.load_run().is_empty(), "save: unknown version refused")

	SaveGame.clear_run()
	if had_run:
		var out := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
		out.store_string(backup)
		out.close()
	SaveGame.suspended = was_suspended


static func _counts(groups: Array) -> Dictionary:
	var out := {}
	for g in groups:
		out[g["type"]] = int(g["count"])
	return out
