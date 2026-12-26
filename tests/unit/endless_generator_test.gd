extends RefCounted
## The Long Night's wave composer and scaling (endless-wave-generator.md, AC1-AC22).

const SEED := 12345


static func run(check: Callable) -> void:
	GameData.ensure_loaded()
	check.call(GameData.endless_error == "" and GameData.endless().get("shapes", []).size() == 14,
		"endless data loads with 14 shapes: %s" % GameData.endless_error)
	_composition(check)
	_curve(check)
	_fallbacks(check)
	_validation(check)
	_spawning(check)


static func _shape(id: String) -> Dictionary:
	for s in GameData.endless()["shapes"]:
		if s["id"] == id:
			return s
	return {}


static func _composition(check: Callable) -> void:
	var waves: Array = []
	for n in range(1, 1001):
		waves.append(Endless.compose(n, SEED))

	var bad := {"empty": 0, "band": 0, "repeat": 0, "gates": 0, "boss": 0, "count": 0, "digits": 0}
	var digits := RegEx.create_from_string("[0-9]")
	for i in range(waves.size()):
		var n := i + 1
		var wave: Dictionary = waves[i]
		var shape := _shape(wave.get("shape", ""))
		if shape.is_empty() or wave["groups"].is_empty():
			bad["empty"] += 1
			continue
		if n < shape["min_wave"] or n > shape.get("max_wave", n):
			bad["band"] += 1
		if i > 0 and wave["shape"] == waves[i - 1]["shape"]:
			bad["repeat"] += 1
		if wave["gates"] != shape["gates"] or wave["gates"].any(func(g): return g < 0 or g > 3):
			bad["gates"] += 1
		if shape.get("boss", false) != (n % int(GameData.endless()["boss_interval"]) == 0):
			bad["boss"] += 1
		for g in range(wave["groups"].size()):
			var spec: Dictionary = shape["groups"][g]
			if wave["groups"][g]["count"] != clampi(roundi(spec["count"] * Endless.count_scale(n)), 1, spec["max_count"]):
				bad["count"] += 1
		if digits.search(wave["subtitle"]) != null or wave["subtitle"] == "":
			bad["digits"] += 1
	check.call(bad["empty"] == 0, "AC2 waves 1-1000 are all non-empty")
	check.call(bad["band"] == 0, "AC3 no shape is drawn outside its band")
	check.call(bad["repeat"] == 0, "AC4 no immediate repeat")
	check.call(bad["gates"] == 0, "AC7 waves use their shape's gates")
	check.call(bad["boss"] == 0, "AC8 bosses fall on boss_interval waves only")
	check.call(bad["count"] == 0, "AC5 group counts follow count_scale and max_count")
	check.call(bad["digits"] == 0, "AC10 banner lines carry no counts")
	var bosses := range(1, 31).filter(func(n): return Endless.is_boss_wave(n))
	check.call(bosses == [10, 20, 30], "AC8 boss waves to 30 are 10, 20, 30")
	check.call(roundi(4 * Endless.count_scale(20)) == 6, "AC5 a group of 4 is 6 at wave 20")

	var campaign := str(WaveRunner.build_waves(3, 2))
	Endless.compose(5, 0)  # drop the cached picks
	var replayed := true
	for n in [1, 9, 40, 500]:
		replayed = replayed and Endless.compose(n, SEED) == waves[n - 1]
	check.call(replayed, "AC1 the same wave and seed compose the same wave")
	check.call(not Endless.compose(1, 0).is_empty(), "E13 seed 0 is valid")
	var varies := false
	for n in range(1, 20):
		varies = varies or Endless.compose(n, 0)["shape"] != waves[n - 1]["shape"]
	check.call(varies, "a different seed draws different shapes")
	check.call(str(WaveRunner.build_waves(3, 2)) == campaign, "AC9 composing leaves campaign waves alone")
	check.call(Endless.compose(0, SEED).is_empty(), "E8 wave 0 is refused")


static func _curve(check: Callable) -> void:
	var table := [[1, 1.0, 1.0, 1.0], [5, 1.43, 1.17, 1.12], [9, 1.75, 1.29, 1.21],
		[20, 4.33, 1.49, 1.39], [36, 7.98, 1.64, 1.54], [45, 9.94, 1.69, 1.59],
		[60, 13.13, 1.75, 1.66], [100, 21.41, 1.83, 1.77]]
	for row in table:
		var n: int = row[0]
		check.call(absf(Endless.hp_mul(n) - row[1]) <= 0.01
			and absf(Endless.count_scale(n) - row[2]) <= 0.01
			and absf(Endless.dmg_mul(n) - row[3]) <= 0.01, "AC11 curve values at wave %d" % n)
	for row in [[10, 0.35], [20, 0.50], [30, 0.65]]:
		check.call(is_equal_approx(Endless.scale(row[0])["boss_hp"], row[1]), "boss_hp at wave %d" % row[0])
	var curve: Dictionary = GameData.endless()["curve"]
	var rising := true
	var capped := true
	var below := true
	var last := 0.0
	for n in range(1, 100001):
		var hp := Endless.hp_mul(n)
		var dmg := Endless.dmg_mul(n)
		rising = rising and hp >= 1.0 and hp > last
		capped = capped and Endless.count_scale(n) < curve["count_ceil"] and dmg < curve["dmg_ceil"]
		below = below and (n < 2 or dmg < hp)
		last = hp
	check.call(rising, "AC12 hp_mul only rises")
	check.call(capped, "AC13 count and damage stay under their ceilings")
	check.call(below, "AC14 damage rises slower than hp")
	check.call(Endless.scale(1)["speed"] == 1.0 and Endless.scale(1000)["speed"] == 1.0,
		"AC16 speed never scales")


static func _fallbacks(check: Callable) -> void:
	var real := GameData.endless_data
	var make := func(id: String, lo: int, hi: int) -> Dictionary:
		return {"id": id, "line": id, "gates": [0], "min_wave": lo, "max_wave": hi,
			"groups": [{"type": "crawler", "count": 1, "max_count": 2}]}
	GameData.endless_data = real.duplicate()
	GameData.endless_data["shapes"] = [make.call("late", 20, 30), make.call("early", 1, 3)]
	check.call(Endless.compose(1, SEED)["shape"] == "early" and Endless.compose(2, SEED)["shape"] == "early",
		"AC17 the only eligible shape repeats")
	check.call(Endless.compose(9, SEED)["shape"] == "early", "AC19 a gap uses the nearest band below")
	check.call(Endless.compose(10, SEED)["shape"] == "early", "E4 a boss wave without a boss shape still fills")
	GameData.endless_data = real.duplicate()
	GameData.endless_data["shapes"] = [make.call("late", 20, 30)]
	check.call(Endless.compose(1, SEED)["shape"] == "late", "E3 with nothing below, the band above is used")
	GameData.endless_data = real


static func _validation(check: Callable) -> void:
	var real := GameData.endless_data
	var campaign_error := GameData.last_error
	var text := FileAccess.get_file_as_string(GameData.ENDLESS_FILE)
	var path := "user://endless_test.json"
	var load_text := func(body: String) -> bool:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(body)
		file.close()
		return GameData.load_endless(path)

	for body in ["", "{", "{}"]:
		check.call(not load_text.call(body) and GameData.endless_error != ""
			and GameData.endless().is_empty() and Endless.compose(1, SEED).is_empty(),
			"AC18 '%s' data refuses endless with a named error" % body)
	check.call(not GameData.load_endless("user://no_such_endless.json") and GameData.endless_error != "",
		"AC18 a missing file refuses endless")

	for case in [["gates", [4]], ["gates", []], ["groups", [{"type": "moth", "count": 1, "max_count": 2}]],
			["groups", [{"type": "crawler", "count": 3, "max_count": 2}]]]:
		var data: Dictionary = JSON.parse_string(text)
		data["shapes"][0][case[0]] = case[1]
		check.call(not load_text.call(JSON.stringify(data)) and GameData.endless_error.contains("first_feelers"),
			"AC20 a bad shape is rejected by name: %s" % str(case))
	check.call(GameData.last_error == campaign_error and GameData.ensure_loaded(),
		"bad endless data does not stop the campaign")

	for value in [1.0, -3.0]:
		var data: Dictionary = JSON.parse_string(text)
		data["curve"]["hp_ceil"] = value
		check.call(load_text.call(JSON.stringify(data)) and GameData.endless()["curve"]["hp_ceil"] == 2.0
			and Endless.hp_mul(2) > 1.0, "AC21 hp_ceil %s clamps to the minimum" % value)

	# [waves_per_watch, boss_interval in the file, boss_interval after loading]
	for case in [[5, 10, 10], [5, 9, 10], [5, 1, 5], [5, 99, 20], [3, 10, 9], [6, 20, 18]]:
		var data: Dictionary = JSON.parse_string(text)
		data["waves_per_watch"] = case[0]
		data["boss_interval"] = case[1]
		check.call(load_text.call(JSON.stringify(data)) and GameData.endless()["boss_interval"] == case[2],
			"F4 boss_interval snaps to whole watches: %s" % str(case))
	for value in [2, 7]:
		var data: Dictionary = JSON.parse_string(text)
		data["waves_per_watch"] = value
		check.call(not load_text.call(JSON.stringify(data)) and GameData.endless_error.contains("waves_per_watch"),
			"waves_per_watch %d is refused" % value)

	DirAccess.remove_absolute(path)
	GameData.endless_data = real
	GameData.endless_error = ""


static func _spawning(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.day = 4
	game.cycle = 2
	var base: Dictionary = EnemyData.TYPES["crawler"]
	var campaign := Enemies.create(game, "crawler", 0)
	check.call(is_equal_approx(campaign.maxHp, base["hp"] * pow(1.16, 3) * 1.6)
		and is_equal_approx(campaign.dmg, base["dmg"] * 1.15 * 1.15)
		and is_equal_approx(campaign.speed, base["speed"] * 1.06),
		"AC22 campaign scaling is unchanged with no enemy_scale")

	game.mode = "endless"
	game.enemy_scale = Endless.scale(30)
	var hp_mul: float = Endless.hp_mul(30)
	game.enemies.clear()
	var gate := Enemies.spawn(game, "crawler", 0)
	check.call(is_equal_approx(gate.maxHp, base["hp"] * hp_mul)
		and is_equal_approx(gate.dmg, base["dmg"] * Endless.dmg_mul(30))
		and is_equal_approx(gate.speed, base["speed"]), "AC6 gate spawns use the wave's multipliers")

	var splitter := Enemies.spawn(game, "splitter", 0)
	game.enemies.clear()
	Enemies.kill(game, splitter)
	var child: Enemy = game.enemies[0] if not game.enemies.is_empty() else null
	check.call(child != null and is_equal_approx(child.maxHp,
		EnemyData.TYPES[child.type]["hp"] * hp_mul * 0.8), "AC6 splitter children use them")

	game.enemy_scale = Endless.scale(10)
	var early := Enemies.spawn(game, "crawler", 0)
	check.call(is_equal_approx(early.maxHp, base["hp"] * Endless.hp_mul(10)), "boss_hp leaves a wave 10 crawler alone")
	game.enemy_scale = Endless.scale(30)

	game.enemies.clear()
	var widow := Enemies.spawn(game, "boss", 0)
	check.call(is_equal_approx(widow.maxHp, EnemyData.TYPES["boss"]["hp"] * hp_mul * 0.65),
		"the Widow's HP takes boss_hp")
	widow.specialCd = 0.0
	Enemies._update_boss(game, widow, 0.01)
	check.call(game.enemies.size() > 1 and is_equal_approx(game.enemies[-1].maxHp, base["hp"] * hp_mul * 0.8),
		"AC6 Widow summons use them")

	var cap: int = GameData.endless()["summon_cap"]
	while game.enemies.size() < cap - 1:
		game.enemies.append(Enemies.create(game, "crawler", 0))
	widow.specialCd = 0.0
	Enemies._update_boss(game, widow, 0.01)
	check.call(game.enemies.size() == cap, "R11 summons stop at the summon cap")

	game.enemies.clear()
	for _i in range(GameData.endless()["live_cap"]):
		game.enemies.append(Enemies.create(game, "crawler", 0))
	var runner := WaveRunner.new(1)
	runner.state = "spawning"
	runner.queue = ["crawler"]
	runner.update(game, 0.1)
	check.call(runner.queue.size() == 1 and runner.state == "spawning", "AC15 a gate spawn waits at 40 alive")
	game.enemies[0].dead = true
	runner.update(game, 0.1)
	check.call(runner.queue.is_empty() and game.enemies.size() == 41, "AC15 and appears once the count drops")

	game.mode = "campaign"
	runner.state = "spawning"
	runner.queue = ["crawler"]
	runner.spawnTimer = 0.0
	runner.update(game, 0.1)
	check.call(runner.queue.is_empty(), "the campaign has no crowd limit")
