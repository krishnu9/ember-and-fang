extends RefCounted
## Story 004 self-check: night definitions, darkness, and the dawn epilogue.


static func run(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "nights: data loads")
	check.call(GameData.nights.size() == 5, "nights: five definitions")

	var names := {}
	for n in range(1, 6):
		names[n] = String(GameData.nights[str(n)]["name"])
		check.call(names[n] != "", "nights: night %d has a name" % n)
	check.call(names[1] != names[5], "nights: names differ")

	var game := Game.new()
	game.start_run()
	game.day = 3
	check.call(game.night_name() == names[3], "nights: night name follows the day")
	game.phase = "night"
	check.call(absf(game.darkness() - 0.82) < 0.001, "nights: darkness comes from data")
	game.day = 1
	check.call(absf(game.darkness() - 0.78) < 0.001, "nights: earlier night is lighter")

	# Epilogue: surviving night 5 rolls the camp into a harder cycle.
	game.day = 5
	game.victoryPending = true
	game.cycle_pending = true
	game.phase = "dawn"
	game.phaseTime = 0.0
	game.finish_dawn()
	check.call(game.phase == "day", "nights: night 5 opens the next cycle")
	check.call(game.cycle == 2 and game.day == 1, "nights: the next cycle starts at day 1")
	check.call(game.banner != null and game.banner["title"] == "CYCLE 2", "nights: cycle banner")
	check.call(not game.checkpoint.is_empty(), "nights: the cycle start is checkpointed")
