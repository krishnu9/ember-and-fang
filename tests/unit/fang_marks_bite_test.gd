extends RefCounted
## Story 004: the bite family. Cinder Fang burns, Wide Fang reaches, Red Tooth
## heals. Each test arranges its own Game so nothing leaks between cases.


const DOG_EYE_OFFSET := -6.0


static func run(check: Callable) -> void:
	_test_cinder_fang(check)
	_test_burn_rate(check)
	_test_wide_fang_reach(check)
	_test_wide_fang_arc(check)
	_test_red_tooth(check)
	_test_stack_caps(check)
	_test_burn_kill_counts_once(check)


static func _new_game() -> Game:
	var game := Game.new()
	game.start_run()
	game.dog.aim = 0.0
	game.dog.facing = 1
	game.mouse["inside"] = false
	return game


## Place an enemy at `angle` and `distance` from the bite's origin.
static func _place(game: Game, distance: float, angle: float = 0.0) -> Enemy:
	var dog = game.dog
	var e := Enemies.create(game, "crawler", 0,
		dog.x + cos(angle) * distance,
		dog.y - 2.0 + sin(angle) * distance)
	game.enemies.append(e)
	return e


static func _test_cinder_fang(check: Callable) -> void:
	var game := _new_game()
	game.marks = {"cinder_fang": 2}
	var e := _place(game, 10.0)
	game.dog.try_bite(game)
	check.call(e.burnTimer == 3.0, "bite: Cinder Fang lights a three-second burn")
	check.call(e.burnDps == 8.0, "bite: Cinder Fang stacks multiply the burn rate")

	# A brazier's stronger burn is not weakened by a weaker bite.
	e.burnTimer = 0.8
	e.burnDps = 20.0
	game.marks = {"cinder_fang": 1}
	game.dog.biteCd = 0.0
	game.dog.try_bite(game)
	check.call(e.burnDps == 20.0, "bite: a burn refresh keeps the stronger rate")
	check.call(e.burnTimer == 3.0, "bite: a burn refresh keeps the longer time")


static func _test_burn_rate(check: Callable) -> void:
	var game := _new_game()
	game.marks = {"cinder_fang": 1}
	var e := _place(game, 10.0)
	game.dog.try_bite(game)
	var after_bite: float = e.hp
	e.stun = 10.0
	for _i in range(60):
		Enemies.update(game, 1.0 / 60.0)
	var burned: float = after_bite - e.hp
	check.call(absf(burned - 4.0) < 0.05,
		"bite: a 4 dps burn deals four damage over one second, not sixty")


static func _test_wide_fang_reach(check: Callable) -> void:
	var base := _new_game()
	var far := _place(base, 34.0)
	var base_hp: float = far.hp
	base.dog.try_bite(base)
	check.call(far.hp == base_hp, "bite: the base bite cannot reach 34 pixels")

	var wide := _new_game()
	wide.marks = {"wide_fang": 1}
	var reached := _place(wide, 34.0)
	var wide_hp: float = reached.hp
	wide.dog.try_bite(wide)
	check.call(reached.hp < wide_hp, "bite: Wide Fang reaches eight pixels further")

	var twice := _new_game()
	twice.marks = {"wide_fang": 2}
	var further := _place(twice, 44.0)
	var further_hp: float = further.hp
	twice.dog.try_bite(twice)
	check.call(further.hp < further_hp, "bite: two Wide Fang stacks reach sixteen further")


static func _test_wide_fang_arc(check: Callable) -> void:
	var base := _new_game()
	var edge := _place(base, 15.0, 1.35)
	var base_hp: float = edge.hp
	base.dog.try_bite(base)
	check.call(edge.hp == base_hp, "bite: the base arc misses a target at 1.35 rad")

	var wide := _new_game()
	wide.marks = {"wide_fang": 1}
	var caught := _place(wide, 15.0, 1.35)
	var wide_hp: float = caught.hp
	wide.dog.try_bite(wide)
	check.call(caught.hp < wide_hp, "bite: Wide Fang widens the arc by 0.35 rad")


static func _test_red_tooth(check: Callable) -> void:
	var game := _new_game()
	game.marks = {"red_tooth": 2}
	game.dog.hp = 30.0
	var e := _place(game, 10.0)
	seed(99)
	game.dog.try_bite(game)
	# Knockback does not change hp, so the loss is exactly what the bite dealt.
	var dealt: float = e.maxHp - e.hp
	var gained: float = game.dog.hp - 30.0
	check.call(gained > 0.0, "bite: Red Tooth heals the dog from its own bite")
	check.call(absf(gained - dealt * 0.30) < 0.01,
		"bite: two Red Tooth stacks heal fifteen percent each, of the damage dealt")

	var one := _new_game()
	one.marks = {"red_tooth": 1}
	one.dog.hp = 30.0
	_place(one, 10.0)
	seed(99)
	one.dog.try_bite(one)
	var one_gain: float = one.dog.hp - 30.0
	check.call(absf(one_gain - gained * 0.5) < 0.01,
		"bite: a second Red Tooth stack doubles the heal")


static func _test_stack_caps(check: Callable) -> void:
	var marks := {}
	for _i in range(10):
		marks = FangMarks.apply(marks, "cinder_fang")
	check.call(int(marks["cinder_fang"]) == 3, "bite: value marks stop at three stacks")


static func _test_burn_kill_counts_once(check: Callable) -> void:
	var game := _new_game()
	var e := Enemies.create(game, "splitter", 0, 200.0, 200.0)
	e.hp = 1.0
	e.burnTimer = 0.5
	e.burnDps = 10.0
	e.stun = 10.0
	game.enemies.append(e)
	var kills: int = game.stats["kills"]
	Enemies.update(game, 0.2)
	check.call(e.dead, "bite: a burn tick can kill")
	check.call(int(game.stats["kills"]) == kills + 1, "bite: a burn kill counts once")
	var crawlers := 0
	for other in game.enemies:
		if other.type == "crawler":
			crawlers += 1
	check.call(crawlers == 2, "bite: a burning splitter still splits")
	Enemies.update(game, 0.2)
	check.call(int(game.stats["kills"]) == kills + 1, "bite: a dead enemy cannot be killed twice")
