extends RefCounted
## Data-driven scaling: night and cycle growth, and the per-cycle wave shift.


static func run(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "difficulty: data loads")
	var rules: Dictionary = GameData.difficulty()
	check.call(rules.has("enemy") and rules.has("slots") and rules.has("cycles"),
		"difficulty: sections present")
	var enemy: Dictionary = rules["enemy"]
	var hp_night := float(enemy["hp_per_night"])
	var dmg_night := float(enemy["dmg_per_night"])
	var speed_night := float(enemy["speed_per_night"])
	var hp_cycle := float(enemy["hp_per_cycle"])
	var dmg_cycle := float(enemy["dmg_per_cycle"])
	var speed_cap := float(enemy["speed_cap"])

	var game := Game.new()
	game.start_run()
	game.day = 1
	game.cycle = 1
	var base := Enemy.new(game, "crawler", 0)
	var base_hp: float = base.hp
	var base_speed: float = base.speed
	var base_dmg: float = base.dmg

	game.day = 2
	var night2 := Enemy.new(game, "crawler", 0)
	check.call(is_equal_approx(night2.hp, base_hp * hp_night),
		"scaling: night 2 hp x%.2f" % hp_night)
	check.call(is_equal_approx(night2.dmg, base_dmg * (1.0 + dmg_night)),
		"scaling: night 2 damage x%.2f" % (1.0 + dmg_night))
	check.call(is_equal_approx(night2.speed, base_speed * (1.0 + speed_night)),
		"scaling: night 2 speed x%.2f" % (1.0 + speed_night))

	game.day = 5
	var night5 := Enemy.new(game, "crawler", 0)
	var capped_speed := minf(speed_cap, 1.0 + 4.0 * speed_night)
	check.call(is_equal_approx(night5.speed, base_speed * capped_speed),
		"scaling: night 5 speed respects the %.2f cap" % speed_cap)

	game.day = 1
	game.cycle = 2
	var cycle2 := Enemy.new(game, "crawler", 0)
	check.call(is_equal_approx(cycle2.hp, base_hp * hp_cycle),
		"scaling: cycle 2 hp x%.2f" % hp_cycle)
	check.call(is_equal_approx(cycle2.speed, base_speed), "scaling: a new cycle does not speed enemies")
	check.call(is_equal_approx(cycle2.dmg, base_dmg * dmg_cycle),
		"scaling: cycle 2 damage x%.2f" % dmg_cycle)

	game.cycle = 3
	var cycle3 := Enemy.new(game, "crawler", 0)
	check.call(is_equal_approx(cycle3.hp, base_hp * hp_cycle * hp_cycle),
		"scaling: cycle 3 compounds hp x%.2f twice" % hp_cycle)
	check.call(is_equal_approx(cycle3.dmg, base_dmg * dmg_cycle * dmg_cycle),
		"scaling: cycle 3 compounds damage x%.2f twice" % dmg_cycle)

	# Later cycles bring the late-night roster forward and thicken it.
	var c1n2 := WaveRunner.build_waves(2, 1)
	var c2n2 := WaveRunner.build_waves(2, 2)
	check.call(_count(c1n2, "spitter") == 0, "waves: no spitters in cycle 1 night 2")
	check.call(_count(c2n2, "spitter") > 0, "waves: cycle 2 brings spitters on night 2")
	var c1n3 := WaveRunner.build_waves(3, 1)
	var c3n3 := WaveRunner.build_waves(3, 3)
	check.call(_count(c1n3, "splitter") == 0, "waves: no splitters in cycle 1 night 3")
	check.call(_count(c3n3, "splitter") > 0, "waves: cycle 3 brings splitters on night 3")
	check.call(_count(WaveRunner.build_waves(5, 2), "boss") == 1, "waves: one Widow on night 5")
	check.call(_count(WaveRunner.build_waves(5, 3), "armored") > _count(WaveRunner.build_waves(5, 1), "armored"),
		"waves: later cycles add carapaces")


static func _count(waves: Array, type: String) -> int:
	var total := 0
	for wave in waves:
		for group in wave["groups"]:
			if group["type"] == type:
				total += int(group["count"])
	return total
