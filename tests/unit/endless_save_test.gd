extends RefCounted
## The Long Night's mode flag and separate saves (ADR-0005, run rules R15-R20).


static func run(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	var best_wave := SaveGame.best_wave
	var last_mode := SaveGame.last_mode
	var backups := {}
	for path in [SaveGame.PATH, SaveGame.RUN_PATH, SaveGame.ENDLESS_RUN_PATH]:
		if FileAccess.file_exists(path):
			backups[path] = FileAccess.get_file_as_string(path)
	SaveGame.suspended = false
	SaveGame.clear_run()
	SaveGame.clear_run("endless")

	_test_isolation(check)
	_test_round_trip(check)
	_test_records(check)
	_test_unreadable(check)
	_test_berry_heal(check)

	for path in [SaveGame.PATH, SaveGame.RUN_PATH, SaveGame.ENDLESS_RUN_PATH]:
		if backups.has(path):
			_write(path, backups[path])
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	SaveGame.best_wave = best_wave
	SaveGame.last_mode = last_mode
	SaveGame.suspended = was_suspended


static func _test_isolation(check: Callable) -> void:
	var campaign := Game.new()
	campaign.start_run()
	check.call(campaign.mode == "campaign", "endless save: start_run defaults to campaign")
	check.call(SaveGame.has_run(), "endless save: a campaign day saves")
	var kept := FileAccess.get_file_as_string(SaveGame.RUN_PATH)

	var endless := Game.new()
	endless.start_run("endless")
	check.call(is_equal_approx(endless.dayLength, float(GameData.endless()["last_daylight"])),
		"endless save: Last Daylight has its own length")
	for phase in ["day", "dawn", "night"]:
		endless.phase = phase
		check.call(not SaveGame.save_run(endless), "endless save: refused in %s" % phase)
	check.call(not SaveGame.has_run("endless"), "endless save: no file before camp")
	endless.phase = "camp"
	check.call(SaveGame.save_run(endless), "endless save: camp writes")
	_restart_from_pause(endless)
	check.call(endless.mode == "endless" and endless.phase == "day",
		"endless save: a pause restart stays endless")
	check.call(not SaveGame.has_run("endless"), "endless save: a restart drops the old run")
	endless.phase = "camp"
	SaveGame.save_run(endless)
	endless.game_over()
	check.call(not SaveGame.has_run("endless"), "endless save: defeat deletes it")
	check.call(FileAccess.get_file_as_string(SaveGame.RUN_PATH) == kept,
		"endless save: the campaign file is byte-identical")

	endless.start_run("endless")
	endless.phase = "camp"
	SaveGame.save_run(endless)
	kept = FileAccess.get_file_as_string(SaveGame.ENDLESS_RUN_PATH)
	campaign.start_run()
	SaveGame.save_run(campaign)
	campaign.game_over()
	_restart_from_pause(campaign)
	SaveGame.clear_run()
	check.call(FileAccess.get_file_as_string(SaveGame.ENDLESS_RUN_PATH) == kept,
		"endless save: the endless file is byte-identical")

	_write(SaveGame.RUN_PATH, kept)
	check.call(SaveGame.load_run().is_empty(),
		"endless save: an endless file is refused at the campaign path")


static func _test_round_trip(check: Callable) -> void:
	var game := Game.new()
	game.start_run("endless")
	game.phase = "camp"
	game.wave_offset = 9
	game.widow_kills = 2
	game.camp_state = {"picked": true}
	SaveGame.save_run(game)
	var restored := Game.new()
	check.call(restored.try_resume("endless"), "endless save: resumes")
	check.call(restored.mode == "endless" and restored.phase == "camp",
		"endless save: resumes at camp")
	check.call(restored.wave_offset == 9 and restored.widow_kills == 2,
		"endless save: counters round-trip")
	check.call(restored.camp_state.get("picked", false), "endless save: camp round-trips")
	restored.setup_title()
	check.call(restored.mode == "campaign" and restored.wave_offset == 0
		and restored.widow_kills == 0 and restored.camp_state.is_empty(),
		"endless save: the title resets the run fields")


static func _test_records(check: Callable) -> void:
	SaveGame.best_wave = 0
	SaveGame.save_best_wave(12)
	SaveGame.save_best_wave(4)
	SaveGame.save_last_mode("endless")
	var cfg := ConfigFile.new()
	cfg.load(SaveGame.PATH)
	check.call(SaveGame.best_wave == 12
		and int(cfg.get_value("progress", "best_wave", 0)) == 12,
		"endless save: best wave never drops")
	check.call(String(cfg.get_value("progress", "last_mode", "")) == "endless",
		"endless save: last mode is stored")


static func _test_unreadable(check: Callable) -> void:
	_write(SaveGame.ENDLESS_RUN_PATH, "not json")
	var game := Game.new()
	game.mode = "endless"
	Input.action_press("confirm")
	game.update(0.016)
	Input.action_release("confirm")
	check.call(game.phase == "title" and not game.toasts.is_empty()
		and String(game.toasts.back()["text"]).begins_with("SAVE UNREADABLE"),
		"endless save: an unreadable run stays on the title")
	check.call(FileAccess.get_file_as_string(SaveGame.ENDLESS_RUN_PATH) == "not json",
		"endless save: an unreadable run is kept")


static func _test_berry_heal(check: Callable) -> void:
	var game := Game.new()
	game.start_run("endless")
	game.phase = "camp"
	var max_hp := game.dog.effective_max_hp(game)
	for case in [[10.0, 50.0], [500.0, max_hp]]:
		game.dog.hp = 40.0
		game.dog.heal_remaining = case[0]
		SaveGame.save_run(game)
		check.call(is_equal_approx(float(SaveGame.load_run("endless")["dog"]["hp"]), case[1])
			and game.dog.hp == 40.0 and game.dog.heal_remaining == case[0],
			"endless save: the unpaid berry heal is banked, capped, live dog untouched")


## Drive the real pause-then-Enter path.
static func _restart_from_pause(game: Game) -> void:
	game.phase = "day"
	game.paused = true
	Input.action_press("confirm")
	game.update(0.016)
	Input.action_release("confirm")


static func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
