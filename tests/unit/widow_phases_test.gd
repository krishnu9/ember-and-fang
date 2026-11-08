extends RefCounted
## The Widow's two phases: enrage threshold, brood density, and the web.
##
## The boss is placed in melee range with a huge attack cooldown so only the
## phase logic runs; that keeps each assertion about one timer, not combat.


static func run(check: Callable) -> void:
	_test_phase_one_calls_two(check)
	_test_enrage_triggers_once(check)
	_test_phase_two_calls_three_faster(check)
	_test_web_telegraphs_then_slows(check)
	_test_web_waits_for_its_cooldown(check)
	_test_slow_expires(check)


static func _game_with_boss() -> Array:
	var game := Game.new()
	game.start_run()
	game.day = 5
	game.dog.x = 240.0
	game.dog.y = 135.0
	var boss := Enemies.create(game, "boss", 0, game.dog.x + 10.0, game.dog.y)
	boss.spawnGrace = 0.0
	boss.attackCd = 999.0
	boss.specialCd = 999.0
	game.enemies.append(boss)
	return [game, boss]


static func _crawlers(game) -> int:
	var total := 0
	for e in game.enemies:
		if e.type == "crawler":
			total += 1
	return total


static func _test_phase_one_calls_two(check: Callable) -> void:
	var setup := _game_with_boss()
	var game = setup[0]
	var boss = setup[1]
	boss.specialCd = 0.0
	Enemies.update(game, 1.0 / 60.0)
	check.call(_crawlers(game) == 2, "widow: phase one summons two crawlers")
	check.call(is_equal_approx(boss.specialCd, 8.0), "widow: phase one waits eight seconds")


static func _test_enrage_triggers_once(check: Callable) -> void:
	var setup := _game_with_boss()
	var game = setup[0]
	var boss = setup[1]
	var dmg_before: float = boss.dmg
	boss.hp = boss.maxHp * 0.4
	Enemies.update(game, 1.0 / 60.0)
	check.call(boss.enraged, "widow: enrages below half health")
	check.call(boss.dmg > dmg_before, "widow: enraged bites harder")
	check.call(game.banner != null and String(game.banner["title"]).contains("SCREAMS"),
		"widow: enrage shows a banner")

	var dmg_after: float = boss.dmg
	Enemies.update(game, 1.0 / 60.0)
	check.call(is_equal_approx(boss.dmg, dmg_after), "widow: enrage fires only once")


static func _test_phase_two_calls_three_faster(check: Callable) -> void:
	var setup := _game_with_boss()
	var game = setup[0]
	var boss = setup[1]
	boss.enraged = true
	boss.specialCd = 0.0
	Enemies.update(game, 1.0 / 60.0)
	check.call(_crawlers(game) == 3, "widow: phase two summons three crawlers")
	check.call(is_equal_approx(boss.specialCd, 5.0), "widow: phase two waits five seconds")


static func _test_web_telegraphs_then_slows(check: Callable) -> void:
	var setup := _game_with_boss()
	var game = setup[0]
	var boss = setup[1]
	boss.enraged = true
	boss.web_cd = 0.0
	game.dog.invuln = 5.0

	Enemies.update(game, 1.0 / 60.0)
	check.call(boss.web_windup > 0.0, "widow: web winds up before it lands")
	check.call(is_equal_approx(boss.web_x, game.dog.x), "widow: web targets the dog's spot")
	check.call(game.dog.slowTimer == 0.0, "widow: the windup alone does not slow")

	# The dog does not move; the web lands and sticks despite i-frames.
	Enemies.update(game, 0.7)
	check.call(boss.web_windup == 0.0, "widow: the web lands after the windup")
	check.call(game.dog.slowTimer > 0.0, "widow: the web slows the dog")
	check.call(is_equal_approx(game.dog.slowMul, 0.55), "widow: web cuts speed to 55%")


static func _test_web_waits_for_its_cooldown(check: Callable) -> void:
	var setup := _game_with_boss()
	var game = setup[0]
	var boss = setup[1]
	boss.enraged = true
	boss.web_cd = 0.0
	Enemies.update(game, 1.0 / 60.0)
	Enemies.update(game, 0.7)
	check.call(boss.web_cd > 5.0, "widow: the web goes on cooldown after landing")
	Enemies.update(game, 1.0 / 60.0)
	check.call(boss.web_windup == 0.0, "widow: a second web waits for the cooldown")


static func _test_slow_expires(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.dog.apply_web(0.55, 1.0)
	check.call(game.dog.slowMul < 1.0, "widow: apply_web slows immediately")
	game.dog.update(game, 1.2)
	check.call(game.dog.slowMul == 1.0, "widow: the slow wears off")
