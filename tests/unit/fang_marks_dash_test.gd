extends RefCounted
## Story 005, dash family: Thorncoat answers a blow, Echo Step strikes twice,
## Silk-Sever cuts the web. Also the no-flat-damage rule for every mark.


static func run(check: Callable) -> void:
	_test_thorncoat(check)
	_test_echo_step(check)
	_test_silk_sever(check)
	_test_no_flat_bite_damage(check)


static func _new_game() -> Game:
	var game := Game.new()
	game.start_run()
	game.dog.aim = 0.0
	game.dog.facing = 1
	game.mouse["inside"] = false
	return game


static func _place(game: Game, distance: float) -> Enemy:
	var e := Enemies.create(game, "crawler", 0,
		game.dog.x + distance, game.dog.y - 2.0)
	game.enemies.append(e)
	return e


static func _test_thorncoat(check: Callable) -> void:
	var plain := _new_game()
	var plain_enemy := _place(plain, 8.0)
	plain.dog.invuln = 0.0
	plain.dog.hurt(plain, 9.0, plain_enemy.x, plain_enemy.y, plain_enemy)
	check.call(plain_enemy.hp == plain_enemy.maxHp,
		"dash: without Thorncoat a blow is not answered")

	var game := _new_game()
	game.marks = {"thorncoat": 2}
	var attacker := _place(game, 8.0)
	var dog_hp: float = game.dog.hp
	var attacker_hp: float = attacker.hp
	game.dog.invuln = 0.0
	game.dog.hurt(game, 9.0, attacker.x, attacker.y, attacker)
	check.call(attacker.hp == attacker_hp - 14.0,
		"dash: Thorncoat reflects seven damage per stack")
	check.call(game.dog.hp == dog_hp - 9.0,
		"dash: Thorncoat does not reduce the blow it answers")


static func _test_echo_step(check: Callable) -> void:
	var game := _new_game()
	game.marks = {"echo_step": 1}
	var e := _place(game, 5.0)
	var start_x: float = game.dog.x
	var start_y: float = game.dog.y
	var hp: float = e.hp
	game.dog.try_dash(game, Vector2.RIGHT)
	check.call(game.echoes.size() == 1, "dash: Echo Step queues exactly one strike")
	check.call(game.echoes[0]["x"] == start_x and game.echoes[0]["y"] == start_y,
		"dash: Echo Step strikes where the dash began")
	check.call(is_equal_approx(float(game.echoes[0]["damage"]), 10.2),
		"dash: Echo Step deals sixty percent of a dash hit")

	game.update_echoes(0.29)
	check.call(e.hp == hp, "dash: the echo waits for its delay")
	check.call(game.echoes.size() == 1, "dash: the echo is still pending")
	game.update_echoes(0.02)
	check.call(e.hp == hp - 10.2, "dash: the echo lands for its queued damage")
	check.call(game.echoes.is_empty(), "dash: the echo fires once")

	# Without the mark no echo is queued.
	var plain := _new_game()
	plain.dog.try_dash(plain, Vector2.RIGHT)
	check.call(plain.echoes.is_empty(), "dash: no echo without Echo Step")


static func _test_silk_sever(check: Callable) -> void:
	var plain := _new_game()
	plain.dog.apply_web(0.55, 3.0, plain)
	check.call(plain.dog.slowTimer == 3.0, "dash: a web lasts its full three seconds")

	var game := _new_game()
	game.marks = {"silk_sever": 1}
	game.dog.apply_web(0.55, 3.0, game)
	check.call(game.dog.slowTimer == 2.0, "dash: Silk-Sever cuts one second off the web")

	game.dog.apply_web(0.55, 0.5, game)
	check.call(game.dog.slowTimer == 2.0,
		"dash: a short web is cut away without shortening the older one")

	var webbed := _new_game()
	webbed.marks = {"silk_sever": 1}
	webbed.dog.apply_web(0.55, 3.0, webbed)
	webbed.dog.slowMul = 0.55
	webbed.dog.try_dash(webbed, Vector2.RIGHT)
	check.call(webbed.dog.slowTimer == 0.0, "dash: a dash clears an active web")
	check.call(webbed.dog.slowMul == 1.0, "dash: clearing the web restores full speed")


## Every non-Widow mark must leave the bite's own damage alone. Marks change
## timing, reach, or a resource; none of them is a flat damage rune.
static func _test_no_flat_bite_damage(check: Callable) -> void:
	var control := _bite_once({})
	var checked := 0
	for id in FangMarks.order:
		if String((FangMarks.defs[id] as Dictionary)["family"]) == "widow":
			continue
		var dealt := _bite_once({String(id): 1})
		check.call(dealt == control, "dash: %s does not change bite damage" % id)
		checked += 1
	check.call(checked == 9, "dash: all nine family marks were checked")


static func _bite_once(marks: Dictionary) -> float:
	var game := _new_game()
	game.marks = marks
	var e := _place(game, 10.0)
	seed(1234)
	game.dog.try_bite(game)
	return e.maxHp - e.hp
