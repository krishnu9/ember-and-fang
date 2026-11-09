extends RefCounted
## Story 007: the Widow's three signatures — how they are earned, what carries
## across a cycle, and what each one does.


static func run(check: Callable) -> void:
	_test_carry_over(check)
	_test_kill_claims(check)
	_test_all_owned_claims_nothing(check)
	_test_rewind_keeps_the_claim(check)
	_test_replayed_cycle_grants_again(check)
	_test_merchant_never_sells_a_signature(check)
	_test_widows_kiss(check)
	_test_widows_veil(check)
	_test_widows_brood(check)


static func _signature_of(marks: Dictionary) -> String:
	for id in marks:
		if String(FangMarks.mark(String(id)).get("family", "")) == "widow":
			return String(id)
	return ""


static func _new_game() -> Game:
	var game := Game.new()
	game.start_run()
	game.dog.aim = 0.0
	game.mouse["inside"] = false
	return game


static func _test_carry_over(check: Callable) -> void:
	var game := _new_game()
	game.marks = {"cinder_fang": 2, "guard": 1, "widows_kiss": 1}
	game.widow_claimed_cycle = game.cycle
	game._begin_new_cycle()
	check.call(game.cycle == 2, "widow: the cycle advances")
	check.call(game.marks.size() == 1 and game.marks.has("widows_kiss"),
		"widow: only the signature carries across the rollover")
	check.call(game.widow_claimed_cycle == 0, "widow: the next cycle may claim again")
	check.call((game.checkpoint["marks"] as Dictionary).has("widows_kiss"),
		"widow: the checkpoint starts the cycle with the signature")
	check.call(int(game.checkpoint["widow_claimed_cycle"]) == 0,
		"widow: the checkpoint does not remember the old claim")


static func _test_kill_claims(check: Callable) -> void:
	var game := _new_game()
	game.capture_checkpoint()
	var boss := Enemies.create(game, "boss", 0, 200.0, 200.0)
	boss.hp = 1.0
	Enemies.damage(game, boss, 99.0, {"silent": true})
	check.call(boss.dead, "widow: the boss died")
	check.call(game.widow_claimed_cycle == game.cycle,
		"widow: the first Widow kill claims her signature")
	check.call(int(game.checkpoint["widow_claimed_cycle"]) == game.cycle,
		"widow: the claim is written into the checkpoint")

	var granted := _signature_of(game.marks)
	check.call(granted != "", "widow: the kill grants a signature for free")
	check.call(int(game.marks.get(granted, 0)) == 1,
		"widow: the granted signature arrives at one stack")
	check.call((game.checkpoint["marks"] as Dictionary).has(granted),
		"widow: the granted signature is written into the checkpoint")

	var after := game.marks.duplicate()
	var second := Enemies.create(game, "boss", 0, 200.0, 200.0)
	second.hp = 1.0
	Enemies.damage(game, second, 99.0, {"silent": true})
	check.call(game.marks == after, "widow: a second kill this cycle grants nothing")


static func _test_all_owned_claims_nothing(check: Callable) -> void:
	var game := _new_game()
	game.capture_checkpoint()
	game.marks = {"widows_kiss": 1, "widows_veil": 1, "widows_brood": 1}
	var before := game.marks.duplicate()
	var boss := Enemies.create(game, "boss", 0, 200.0, 200.0)
	boss.hp = 1.0
	Enemies.damage(game, boss, 99.0, {"silent": true})
	check.call(game.widow_claimed_cycle == game.cycle,
		"widow: a full collection still claims the cycle")
	check.call(game.marks == before,
		"widow: a full collection grants no duplicate")


static func _test_rewind_keeps_the_claim(check: Callable) -> void:
	var game := _new_game()
	game.capture_checkpoint()
	var boss := Enemies.create(game, "boss", 0, 200.0, 200.0)
	boss.hp = 1.0
	Enemies.damage(game, boss, 99.0, {"silent": true})
	var claimed: int = game.widow_claimed_cycle
	var granted := game.marks.duplicate()
	game.widow_claimed_cycle = 0
	game.marks = {}
	check.call(game.restore_checkpoint(), "widow: a checkpoint exists to rewind to")
	check.call(game.widow_claimed_cycle == claimed,
		"widow: a rewind restores the claim so the night can be replayed")
	check.call(game.marks == granted,
		"widow: a rewind keeps the signature the Widow already granted")


static func _test_replayed_cycle_grants_again(check: Callable) -> void:
	var game := _new_game()
	var expected := FangMarks.signature_to_grant(game.marks, game.world_seed, game.cycle)
	game.claim_widow_signature()
	check.call(game.marks.has(expected),
		"widow: the kill earns the cycle's named signature")
	# A cycle played again from a state with no claim still earns it.
	game.widow_claimed_cycle = 0
	game.marks = {}
	game.claim_widow_signature()
	check.call(game.marks.has(expected),
		"widow: a replayed cycle earns the same signature again")


static func _test_merchant_never_sells_a_signature(check: Callable) -> void:
	var game := _new_game()
	var before := FangMarks.merchant_offers(game.world_seed, game.cycle, game.day, game.marks)
	check.call(not _has_signature(before), "widow: the shelf never holds a signature")
	game.claim_widow_signature()
	var after := FangMarks.merchant_offers(game.world_seed, game.cycle, game.day, game.marks)
	check.call(not _has_signature(after),
		"widow: the shelf still holds no signature after the claim")


static func _has_signature(ids: Array) -> bool:
	for id in ids:
		if String(FangMarks.mark(String(id)).get("family", "")) == "widow":
			return true
	return false


static func _test_widows_kiss(check: Callable) -> void:
	var game := _new_game()
	game.marks = {"widows_kiss": 1}
	var e := Enemies.create(game, "crawler", 0, game.dog.x + 10.0, game.dog.y - 2.0)
	game.enemies.append(e)
	game.dog.try_bite(game)
	check.call(e.venomTimer == 4.0, "widow: Kiss sets a four-second venom")
	check.call(e.venomDps == 3.0, "widow: Kiss does three damage per second")
	var after: float = e.hp
	e.stun = 10.0
	for _i in range(60):
		Enemies.update(game, 1.0 / 60.0)
	check.call(absf((after - e.hp) - 3.0) < 0.05,
		"widow: venom deals its rate over a second, not per frame")

	# Venom and Cinder Fang are separate states and stack.
	var both := _new_game()
	both.marks = {"widows_kiss": 1, "cinder_fang": 1}
	var target := Enemies.create(both, "armored", 0, both.dog.x + 10.0, both.dog.y - 2.0)
	both.enemies.append(target)
	both.dog.try_bite(both)
	check.call(target.venomTimer > 0.0 and target.burnTimer > 0.0,
		"widow: venom and burn coexist on one enemy")


static func _test_widows_veil(check: Callable) -> void:
	var game := _new_game()
	game.marks = {"widows_veil": 1}
	var e := Enemies.create(game, "crawler", 0, game.dog.x, game.dog.y - 2.0)
	game.enemies.append(e)
	game.dog.try_dash(game, Vector2.RIGHT)
	check.call(e.slowTimer == 3.0, "widow: Veil snares for three seconds")
	check.call(e.slowMul == 0.55, "widow: Veil slows to fifty-five percent")

	var far := _new_game()
	far.marks = {"widows_veil": 1}
	var outside := Enemies.create(far, "crawler", 0, far.dog.x + 60.0, far.dog.y - 2.0)
	far.enemies.append(outside)
	far.dog.try_dash(far, Vector2.RIGHT)
	check.call(outside.slowTimer == 0.0, "widow: Veil only snares inside its radius")


static func _test_widows_brood(check: Callable) -> void:
	var plain := _new_game()
	seed(1)
	var no_mark_heals := 0
	for _i in range(50):
		plain.dog.hp = 10.0
		var prey := Enemies.create(plain, "crawler", 0, 200.0, 200.0)
		Enemies.kill(plain, prey)
		if plain.dog.hp > 10.0:
			no_mark_heals += 1
	check.call(no_mark_heals == 0, "widow: kills heal nothing without Brood")

	var game := _new_game()
	game.marks = {"widows_brood": 1}
	seed(1)
	var heals := 0
	for _i in range(50):
		game.dog.hp = 10.0
		var prey := Enemies.create(game, "crawler", 0, 200.0, 200.0)
		Enemies.kill(game, prey)
		if game.dog.hp > 10.0:
			heals += 1
	check.call(heals > 0, "widow: Brood sometimes heals on a kill")
	check.call(heals < 50, "widow: Brood is a chance, not every kill")
