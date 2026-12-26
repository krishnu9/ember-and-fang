extends RefCounted
## The Long Night's run loop: Last Daylight, watches, camp, tent loss and score
## (endless-run-rules.md R1-R6, R12, R15, R16).


static func run(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	var best_wave := SaveGame.best_wave
	var last_mode := SaveGame.last_mode
	var backups := {}
	for path in [SaveGame.PATH, SaveGame.RUN_PATH, SaveGame.ENDLESS_RUN_PATH]:
		if FileAccess.file_exists(path):
			backups[path] = FileAccess.get_file_as_string(path)
	SaveGame.suspended = false
	SaveGame.clear_run("endless")
	SaveGame.best_wave = 0

	_test_watches_and_camp(check)
	_test_placing_blocks_day_skip(check)
	_test_tent_loss(check)
	_test_old_rhythm_save(check)
	_test_scaling(check)
	_test_bad_data(check)

	for path in [SaveGame.PATH, SaveGame.RUN_PATH, SaveGame.ENDLESS_RUN_PATH]:
		if backups.has(path):
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string(backups[path])
			f.close()
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	SaveGame.best_wave = best_wave
	SaveGame.last_mode = last_mode
	SaveGame.suspended = was_suspended


static func _night() -> Game:
	var game := Game.new()
	game.start_run("endless")
	game.tutorial = null
	game.begin_dusk()
	game.begin_night()
	return game


## Start the next wave and kill everything in it.
static func _clear_wave(game: Game) -> void:
	var runner: WaveRunner = game.waveRunner
	runner.timer = 0.0
	runner.update(game, 0.05)
	runner.queue = []
	runner.state = "waiting"
	runner.timer = 0.0
	for e in game.enemies:
		e.dead = true
	runner.update(game, 0.05)


static func _test_watches_and_camp(check: Callable) -> void:
	var game := Game.new()
	game.start_run("endless")
	game.tutorial = null
	check.call(SaveGame.last_mode == "endless", "endless run: last mode is stored")
	check.call(is_equal_approx(game.phaseTime, float(GameData.endless()["last_daylight"])),
		"endless run: Last Daylight length comes from data")
	var critter = game.world.critters[0]
	critter.alive = false
	critter.respawn = 1.0
	game.begin_dusk()
	check.call(game.banner["sub"] == "THE LAST LIGHT GOES", "endless run: dusk names no night")
	game.begin_night()
	game.update_critters(60.0)
	check.call(not critter.alive, "endless run: critters do not return after Last Daylight")

	var per_watch := int(GameData.endless()["waves_per_watch"])
	var camps: Array = []
	var phases := {}
	for wave in range(1, per_watch * 3 + 1):
		_clear_wave(game)
		phases[game.phase] = true
		check.call(SaveGame.best_wave == wave and game.waves_cleared() == wave,
			"endless run: wave %d is recorded" % wave)
		if game.phase == "camp":
			camps.append(wave)
			if wave < per_watch * 3:
				game.leave_camp()
				check.call(game.phase == "night", "endless run: camp leads straight to night")
	check.call(camps == [per_watch, per_watch * 2, per_watch * 3],
		"endless run: camp only after every watch")
	check.call(not phases.has("day") and not phases.has("dawn"), "endless run: no second day")
	check.call(game.day == 4 and game.wave_offset == per_watch * 3, "endless run: day counts camps")

	game.world.tent.hp -= 30.0
	game.dog.hp -= 20.0
	var before := [game.dog.hp, game.world.tent.hp, game.resources.duplicate()]
	game.input_enabled = false
	for _i in range(6000):
		game.update(0.05)
	check.call(game.phase == "camp" and before == [game.dog.hp, game.world.tent.hp, game.resources],
		"endless run: five minutes in camp changes nothing")
	check.call(not critter.alive, "endless run: no critter returns at camp")

	var tiers: Array = [game.camp_tier_cap()]
	for _i in range(3):
		game.claim_widow_signature()
		tiers.append(game.camp_tier_cap())
	check.call(tiers == [2, 3, 4, 4], "endless run: two Widows raise the tier cap")

	var restored := Game.new()
	check.call(restored.try_resume("endless") and restored.phase == "camp",
		"endless run: a camp save resumes")
	restored.placing = true
	restored.leave_camp()
	check.call(restored.phase == "camp", "endless run: camp is not left while placing")
	restored.placing = false
	Input.action_press("call_night")
	restored.update(1.3)
	Input.action_release("call_night")
	check.call(restored.phase == "night" and restored.waveRunner != null,
		"endless run: holding N leaves a resumed camp")

	# A dog downed as the watch ends gets up, unrefilled, and drops are banked.
	restored.dog.hp = 0.0
	restored.dog.ko = 5.0
	var wood: int = restored.resources["wood"]
	restored.pickups.append({"kind": "wood", "x": 0.0, "y": 0.0, "life": 9.0})
	restored.night_cleared()
	check.call(restored.dog.alive and restored.dog.hp == ceilf(restored.dog.effective_max_hp(restored) * 0.55),
		"endless run: a downed dog gets up with KO health")
	check.call(restored.resources["wood"] == wood + 1 + int(restored._salvage_bundle()["wood"]) and restored.pickups.is_empty(),
		"endless run: camp collects ground drops")


static func _test_placing_blocks_day_skip(check: Callable) -> void:
	var game := Game.new()
	game.start_run("endless")
	game.tutorial = null
	game.placing = true
	Input.action_press("call_night")
	game.update(1.3)
	Input.action_release("call_night")
	check.call(game.phase == "day", "endless run: N does not end Last Daylight while placing")


static func _test_tent_loss(check: Callable) -> void:
	SaveGame.best_wave = 0
	var game := _night()
	for _wave in range(6):
		_clear_wave(game)
		game.leave_camp()
	game.waveRunner.timer = 0.0
	game.update(0.05)
	game.damage_tent(100000.0)
	check.call(game.phase == "gameover" and game.waves_cleared() == 6 and SaveGame.best_wave == 6,
		"endless run: falling on wave 7 records 6")

	# The tent falls on the same step the watch's last spider dies.
	SaveGame.best_wave = 0
	game = _night()
	var before_last := int(GameData.endless()["waves_per_watch"]) - 1
	for _wave in range(before_last):
		_clear_wave(game)
	var runner: WaveRunner = game.waveRunner
	runner.timer = 0.0
	runner.update(game, 0.05)
	runner.queue = []
	runner.state = "waiting"
	runner.timer = 0.0
	game.enemies = []
	var spider := Enemies.spawn(game, "crawler", 0)
	spider.x = game.world.tentAttackPoint.x
	spider.y = game.world.tentAttackPoint.y
	spider.wpIndex = game.world.lanes[spider.laneIndex].size()
	spider.attackCd = 0.0
	spider.hp = 1.0
	game.dog.x = 20.0
	game.dog.y = 20.0
	game.world.tent.hp = 1.0
	# Lands after the spider's bite and before the wave runner.
	game.projectiles = [{"kind": "arrow", "target": spider, "x": spider.x, "y": spider.y - 4.0,
		"angle": 0.0, "speed": 0.0, "damage": 999.0, "life": 2.0, "dead": false}]
	# Earlier tests leave "confirm" just-pressed for this frame, which would restart.
	game.input_enabled = false
	game.update(0.05)
	check.call(spider.dead and game.phase == "gameover" and game.waves_cleared() == before_last
		and SaveGame.best_wave == before_last, "endless run: a same-step loss does not count the wave")


## A camp saved under the three-wave rhythm sits off the new multiples.
static func _test_old_rhythm_save(check: Callable) -> void:
	var per_watch := int(GameData.endless()["waves_per_watch"])
	var old := Game.new()
	old.start_run("endless")
	old.phase = "camp"
	old.wave_offset = 6
	old.camp_state = {"mark": "", "picked": false}
	SaveGame.save_run(old)
	var game := Game.new()
	check.call(game.try_resume("endless") and game.wave_offset == 6, "old save: resumes from its wave")
	game.input_enabled = false
	game.leave_camp()
	var bosses: Array = []
	for i in range(per_watch):
		_clear_wave(game)
		var wave: Dictionary = game.waveRunner.waves[i] if game.waveRunner != null else {}
		if wave.get("shape", "") in ["widow_walks", "widows_court"]:
			bosses.append(7 + i)
		check.call((game.phase == "camp") == (i == per_watch - 1), "old save: camp after wave %d only" % (6 + per_watch))
	check.call(game.wave_offset == 6 + per_watch, "old save: the next camp is one watch later")
	check.call(bosses == [10], "old save: the boss stays on wave 10")


static func _test_scaling(check: Callable) -> void:
	var game := _night()
	game.wave_offset = 29
	game.waveRunner.timer = 0.0
	game.waveRunner.update(game, 0.05)
	check.call(game.banner["title"] == "WAVE 30", "endless run: banner shows the global wave")
	var mul := Endless.hp_mul(30)
	var gate := Enemies.spawn(game, "splitter", 0)
	check.call(is_equal_approx(gate.maxHp, EnemyData.TYPES["splitter"]["hp"] * mul),
		"endless run: gate spawns use wave 30")
	game.enemies = []
	Enemies.kill(game, gate)
	check.call(not game.enemies.is_empty() and is_equal_approx(game.enemies[0].maxHp,
		EnemyData.TYPES[game.enemies[0].type]["hp"] * mul * 0.8),
		"endless run: splitter children use wave 30")
	var widow := Enemies.spawn(game, "boss", 0)
	game.enemies = []
	widow.specialCd = 0.0
	Enemies._update_boss(game, widow, 0.01)
	check.call(not game.enemies.is_empty() and is_equal_approx(game.enemies[0].maxHp,
		EnemyData.TYPES["crawler"]["hp"] * mul * 0.8), "endless run: summons use wave 30")


static func _test_bad_data(check: Callable) -> void:
	GameData.load_endless("res://data/missing.json")
	var game := Game.new()
	game.start_run("endless")
	check.call(game.phase == "title" and game.waveRunner == null and not game.toasts.is_empty(),
		"endless run: bad data refuses to start")
	GameData.load_endless()
