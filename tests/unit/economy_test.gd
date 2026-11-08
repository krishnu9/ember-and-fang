extends RefCounted
## The economy lives in `data/difficulty.json`: starting stock, day length,
## night-clear salvage and the dawn cache that survives a cycle boundary.


static func run(check: Callable) -> void:
	_test_starting_stock(check)
	_test_clear_rewards(check)
	_test_dawn_cache(check)


static func _test_starting_stock(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	var start: Dictionary = GameData.economy()["start"]
	check.call(game.resources["wood"] == int(start["wood"]), "economy: starting wood from data")
	check.call(game.resources["stone"] == int(start["stone"]), "economy: starting stone from data")
	check.call(game.resources["berries"] == int(start["berries"]), "economy: starting berries from data")
	check.call(game.resources["herbs"] == int(start["herbs"]), "economy: starting herbs from data")
	check.call(is_equal_approx(game.dayLength, float(GameData.economy()["day_length"])),
		"economy: the day length comes from data")


static func _test_clear_rewards(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.day = 3
	game.phase = "night"
	var before: Dictionary = game.resources.duplicate()
	game.night_cleared()
	var clear: Dictionary = GameData.economy()["clear"]
	var expect_wood: int = int(clear["wood_base"]) + 3 * int(clear["wood_per_night"])
	var expect_stone: int = int(clear["stone_base"]) + 3 * int(clear["stone_per_night"])
	check.call(game.resources["wood"] == int(before["wood"]) + expect_wood,
		"economy: night clear pays wood from data")
	check.call(game.resources["stone"] == int(before["stone"]) + expect_stone,
		"economy: night clear pays stone from data")
	check.call(game.resources["herbs"] == int(before["herbs"]) + int(clear["herbs"]),
		"economy: night clear pays herbs from data")


static func _test_dawn_cache(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 100, "stone": 10, "berries": 3, "herbs": 0}
	var cache: Dictionary = game.dawn_cache()
	check.call(cache["wood"] == 6, "economy: dawn cache caps at six")
	check.call(cache["stone"] == 2, "economy: dawn cache keeps a quarter")
	check.call(cache["berries"] == 0, "economy: a quarter of three floors to zero")
	check.call(cache["herbs"] == 0, "economy: an empty pile caches nothing")
