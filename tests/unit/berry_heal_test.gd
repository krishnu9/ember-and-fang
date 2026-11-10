extends RefCounted
## A berry pays half its pool at once and the other half over four seconds, and
## the cooldown between berries is long enough to feel. Numbers come from
## `data/difficulty.json`; Red Tooth and the daytime regen are not touched by it.


static func run(check: Callable) -> void:
	_test_split(check)
	_test_tick_curve(check)
	_test_completes_at_four_seconds(check)
	_test_cooldown_refusal(check)
	_test_no_overshoot(check)
	_test_refused_eats_cost_nothing(check)
	_test_red_tooth_unchanged(check)
	_test_day_regen_unchanged(check)


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	game.dog.aim = 0.0
	game.dog.facing = 1
	game.mouse["inside"] = false
	return game


## The overtime must run in the dark too; a daytime phase would fold the passive
## regen into every reading.
static func _night_game(hp: float) -> Game:
	var game := _game()
	game.phase = "night"
	game.dog.hp = hp
	game.resources["berries"] = 5
	return game


static func _tick(game: Game, seconds: float) -> void:
	var step := 1.0 / 60.0
	var frames := int(round(seconds / step))
	for _i in range(frames):
		game.dog.update(game, step)


static func _test_split(check: Callable) -> void:
	var game := _night_game(40.0)
	game.dog.eat_berry(game)
	check.call(absf(game.dog.hp - 50.0) < 0.001, "berry: half the pool lands at once")
	check.call(absf(game.dog.heal_remaining - 10.0) < 0.001, "berry: the other half is owed")
	check.call(absf(game.dog.heal_rate - 2.5) < 0.001, "berry: the debt is paid over four seconds")
	check.call(int(game.resources["berries"]) == 4, "berry: an accepted eat spends one")
	check.call(absf(game.dog.healCd - 3.0) < 0.001, "berry: the cooldown comes from the data")

	# Regrow widens the pool, and both halves with it.
	var regrow := _night_game(40.0)
	regrow.marks = {"regrow": 3}
	regrow.dog.eat_berry(regrow)
	check.call(absf(regrow.dog.hp - 65.0) < 0.001, "berry: three Regrow stacks make the instant share 25")
	check.call(absf(regrow.dog.heal_remaining - 25.0) < 0.001, "berry: and leave 25 owed")


static func _test_tick_curve(check: Callable) -> void:
	var game := _night_game(40.0)
	game.dog.eat_berry(game)
	_tick(game, 2.0)
	check.call(absf(game.dog.hp - 55.0) < 0.05, "berry: two seconds in, 5 of the 10 is paid")
	check.call(absf(game.dog.heal_remaining - 5.0) < 0.05, "berry: and 5 is still owed")
	_tick(game, 2.0)
	check.call(absf(game.dog.hp - 60.0) < 0.05, "berry: at four seconds the whole pool is paid")
	check.call(game.dog.heal_remaining < 0.001, "berry: nothing is left owed")


static func _test_completes_at_four_seconds(check: Callable) -> void:
	var game := _night_game(40.0)
	game.dog.eat_berry(game)
	_tick(game, 3.9)
	check.call(game.dog.heal_remaining > 0.0, "berry: a sliver is still owed just before four seconds")
	check.call(game.dog.hp < 60.0, "berry: and the pool is not yet spent")
	_tick(game, 0.2)
	check.call(game.dog.heal_remaining < 0.001, "berry: four seconds finishes it")


static func _test_cooldown_refusal(check: Callable) -> void:
	var game := _night_game(40.0)
	game.dog.eat_berry(game)
	var berries: int = int(game.resources["berries"])
	var owed: float = game.dog.heal_remaining
	game.dog.eat_berry(game)
	check.call(int(game.resources["berries"]) == berries, "berry: a second berry is refused on cooldown")
	check.call(absf(game.dog.heal_remaining - owed) < 0.001, "berry: and starts no new debt")
	check.call(_last_toast(game) == "STILL SWALLOWING", "berry: the refusal says why")

	# Once the cooldown elapses the second berry is accepted, and its unpaid
	# share is added to the first one's rather than replacing it.
	_tick(game, 3.1)
	check.call(game.dog.healCd == 0.0, "berry: three seconds clears the cooldown")
	var owed_now: float = game.dog.heal_remaining
	game.dog.eat_berry(game)
	check.call(int(game.resources["berries"]) == berries - 1, "berry: the cooldown cleared, a berry is eaten")
	check.call(absf(game.dog.heal_remaining - (owed_now + 10.0)) < 0.001,
		"berry: the new debt adds to the old")


static func _test_no_overshoot(check: Callable) -> void:
	var game := _night_game(95.0 - 3.0)
	game.dog.eat_berry(game)
	check.call(game.dog.hp == game.dog.effective_max_hp(game),
		"berry: the instant share stops at the ceiling")
	game.dog.update(game, 1.0 / 60.0)
	check.call(game.dog.heal_remaining == 0.0, "berry: a spent pool is dropped at the ceiling")
	check.call(game.dog.hp == game.dog.effective_max_hp(game), "berry: and the ceiling holds")


static func _test_refused_eats_cost_nothing(check: Callable) -> void:
	var full := _night_game(95.0)
	full.dog.hp = full.dog.effective_max_hp(full)
	full.dog.eat_berry(full)
	check.call(int(full.resources["berries"]) == 5, "berry: a full-health refusal spends nothing")
	check.call(full.dog.heal_remaining == 0.0, "berry: and starts no debt")
	check.call(_last_toast(full) == "ALREADY AT FULL HEALTH", "berry: a full dog is told so")

	var empty := _night_game(40.0)
	empty.resources["berries"] = 0
	empty.dog.eat_berry(empty)
	check.call(empty.dog.hp == 40.0, "berry: an empty pouch heals nothing")
	check.call(empty.dog.heal_remaining == 0.0, "berry: and starts no debt")
	check.call(_last_toast(empty) == "NO BERRIES LEFT", "berry: an empty pouch is told so")


## Red Tooth drains a share of the damage a bite dealt. The berry rework must
## leave it exactly where it was.
static func _test_red_tooth_unchanged(check: Callable) -> void:
	var game := _night_game(40.0)
	var gained: float = game.dog._heal_from_bite(game, 20.0, 1)
	check.call(absf(gained - 3.0) < 0.001, "berry: Red Tooth still drains 15% of the bite")
	check.call(absf(game.dog.hp - 43.0) < 0.001, "berry: and lands where it always did")


static func _test_day_regen_unchanged(check: Callable) -> void:
	var game := _game()
	game.phase = "day"
	game.dog.hp = 50.0
	game.dog.update(game, 1.0)
	check.call(absf(game.dog.hp - 50.9) < 0.001, "berry: the daytime regen is still 0.9 a second")
	check.call(game.dog.heal_remaining == 0.0, "berry: and starts no debt of its own")


static func _last_toast(game) -> String:
	if game.toasts.is_empty():
		return ""
	return String(game.toasts[game.toasts.size() - 1]["text"])
