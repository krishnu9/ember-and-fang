extends RefCounted
## Data-driven scaling: night and cycle growth, and the per-cycle wave shift.


static func run(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "difficulty: data loads")
	var rules: Dictionary = GameData.difficulty()
	check.call(rules.has("enemy") and rules.has("slots") and rules.has("cycles"),
		"difficulty: sections present")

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
	check.call(is_equal_approx(night2.hp, base_hp * 1.16), "scaling: night 2 hp x1.16")
	check.call(night2.dmg > base_dmg, "scaling: night 2 damage rises")
	check.call(night2.speed > base_speed, "scaling: night 2 speed rises")

	game.day = 1
	game.cycle = 2
	var cycle2 := Enemy.new(game, "crawler", 0)
	check.call(is_equal_approx(cycle2.hp, base_hp * 1.6), "scaling: cycle 2 hp x1.60")
	check.call(is_equal_approx(cycle2.speed, base_speed), "scaling: a new cycle does not speed enemies")
	check.call(is_equal_approx(cycle2.dmg, base_dmg * 1.15), "scaling: cycle 2 damage x1.15")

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
