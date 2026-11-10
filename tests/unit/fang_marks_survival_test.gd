extends RefCounted
## Story 005, survival family: Guard rewards standing still, Regrow improves
## healing, Scavenge brings drops in. Numbers come from `data/fang_marks.json`.


static func run(check: Callable) -> void:
	_test_guard(check)
	_test_regrow(check)
	_test_scavenge(check)


static func _new_game() -> Game:
	var game := Game.new()
	game.start_run()
	game.dog.aim = 0.0
	game.dog.facing = 1
	game.mouse["inside"] = false
	return game


static func _test_guard(check: Callable) -> void:
	var plain := _new_game()
	plain.dog.invuln = 0.0
	plain.dog.hp = 50.0
	plain.dog.hurt(plain, 20.0)
	check.call(plain.dog.hp == 30.0, "survival: an unguarded blow is taken in full")

	var still_too_short := _new_game()
	still_too_short.marks = {"guard": 2}
	still_too_short.dog.invuln = 0.0
	still_too_short.dog.hp = 50.0
	still_too_short.dog.stillTime = 0.5
	still_too_short.dog.hurt(still_too_short, 20.0)
	check.call(still_too_short.dog.hp == 30.0,
		"survival: Guard needs the dog to stand still for the full threshold")

	var guarded := _new_game()
	guarded.marks = {"guard": 2}
	guarded.dog.invuln = 0.0
	guarded.dog.hp = 50.0
	guarded.dog.stillTime = 0.6
	guarded.dog.hurt(guarded, 20.0)
	check.call(guarded.dog.hp == 40.0,
		"survival: two Guard stacks halve a blow taken while still")

	var one := _new_game()
	one.marks = {"guard": 1}
	one.dog.invuln = 0.0
	one.dog.hp = 50.0
	one.dog.stillTime = 0.6
	one.dog.hurt(one, 20.0)
	check.call(one.dog.hp == 35.0, "survival: one Guard stack cuts a quarter")

	# The clock resets the moment the dog moves or dashes.
	var moving := _new_game()
	moving.marks = {"guard": 2}
	moving.dog.stillTime = 2.0
	moving.dog.try_dash(moving, Vector2.RIGHT)
	check.call(moving.dog.stillTime == 0.0, "survival: a dash resets the Guard clock")


static func _test_regrow(check: Callable) -> void:
	var plain := _new_game()
	plain.dog.hp = 30.0
	plain.resources["berries"] = 5
	plain.dog.eat_berry(plain)
	# Half the twenty-point pool lands at once; the rest is owed over four seconds.
	check.call(plain.dog.hp == 40.0, "survival: a plain berry heals ten at once")

	var game := _new_game()
	game.marks = {"regrow": 3}
	game.dog.hp = 30.0
	game.resources["berries"] = 5
	game.dog.eat_berry(game)
	# A fifty-point pool, so twenty-five lands at once and twenty-five is owed.
	check.call(game.dog.hp == 55.0, "survival: three Regrow stacks widen the instant share")

	var regen := _new_game()
	regen.marks = {"regrow": 3}
	regen.phase = "day"
	regen.dog.hp = 50.0
	var before: float = regen.dog.hp
	regen.dog.update(regen, 1.0)
	check.call(absf(regen.dog.hp - (before + 1.95)) < 0.001,
		"survival: Regrow mends 1.95 health per daytime second")


static func _test_scavenge(check: Callable) -> void:
	var near := _new_game()
	near.dog.x = 200.0
	near.dog.y = 150.0
	var near_before: int = int(near.resources["berries"])
	near.pickups.append({"kind": "berry", "x": 217.0, "y": 150.0, "life": 5.0})
	near.update_pickups(1.0 / 60.0)
	check.call(int(near.resources["berries"]) == near_before,
		"survival: without Scavenge a drop at seventeen pixels is out of reach")

	var game := _new_game()
	game.marks = {"scavenge": 1}
	game.dog.x = 200.0
	game.dog.y = 150.0
	var before: int = int(game.resources["berries"])
	game.pickups.append({"kind": "berry", "x": 217.0, "y": 150.0, "life": 5.0})
	game.update_pickups(1.0 / 60.0)
	check.call(int(game.resources["berries"]) == before + 1,
		"survival: Scavenge collects from its wider radius")
	check.call(game.pickups.is_empty(), "survival: a collected drop leaves the ground")

	var pulled := _new_game()
	pulled.marks = {"scavenge": 1}
	pulled.dog.x = 200.0
	pulled.dog.y = 150.0
	var stone_before: int = int(pulled.resources["stone"])
	pulled.pickups.append({"kind": "stone", "x": 236.0, "y": 150.0, "life": 5.0})
	var start: float = pulled.pickups[0]["x"]
	pulled.update_pickups(1.0 / 60.0)
	check.call(float(pulled.pickups[0]["x"]) < start,
		"survival: Scavenge drags a distant drop toward the dog")
	check.call(int(pulled.resources["stone"]) == stone_before,
		"survival: a dragged drop is not collected from across the map")

	# A pulled drop still yields exactly one berry: Scavenge changes timing only.
	var loops := 0
	while not pulled.pickups.is_empty() and loops < 400:
		pulled.update_pickups(1.0 / 60.0)
		loops += 1
	check.call(int(pulled.resources["stone"]) == stone_before + 1,
		"survival: a dragged drop still yields exactly one")
