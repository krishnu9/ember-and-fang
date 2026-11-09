extends RefCounted
## Build slots are a budget across placed defenses, not a per-pad lock.
## They start low, are earned on the first clear of a qualifying night, never
## re-award, and are freed by salvaging.


static func run(check: Callable) -> void:
	_test_starts_low(check)
	_test_awards_once(check)
	_test_cap(check)
	_test_full_budget_refuses_without_spending(check)
	_test_sell_frees_a_slot(check)


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 200, "stone": 200, "berries": 20, "herbs": 200}
	return game


## Spots far enough apart that placing at one does not block the next.
static func _spots(game: Game, count: int) -> Array:
	var picked: Array = []
	for spot in game.world.build_spots:
		var clear := true
		for other in picked:
			if Util.dist(spot.x, spot.y, other.x, other.y) < WorldLayout.PAD_SPACING:
				clear = false
				break
		if clear:
			picked.append(spot)
			if picked.size() == count:
				break
	return picked


static func _test_starts_low(check: Callable) -> void:
	var game := _game()
	check.call(game.slots_total == 2, "slots: a run starts with two")
	check.call(game.slots_used() == 0, "slots: nothing is built yet")
	check.call(game.has_free_slot(), "slots: the first build is allowed")


static func _test_awards_once(check: Callable) -> void:
	var game := _game()
	game.award_slots_for_night(1)
	check.call(game.slots_total == 2, "slots: night 1 pays no award")
	game.award_slots_for_night(2)
	check.call(game.slots_total == 3, "slots: night 2 pays a slot")
	game.award_slots_for_night(2)
	check.call(game.slots_total == 3, "slots: night 2 does not pay twice")
	game.award_slots_for_night(4)
	game.award_slots_for_night(5)
	check.call(game.slots_total == 5, "slots: nights 4 and 5 complete the budget")
	# A new cycle replays the same nights; the budget must not grow again.
	game.award_slots_for_night(2)
	game.award_slots_for_night(4)
	game.award_slots_for_night(5)
	check.call(game.slots_total == 5, "slots: a cycle reset never re-awards")


static func _test_cap(check: Callable) -> void:
	var game := _game()
	game.slots_total = 5
	game.award_slots_for_night(5)
	check.call(game.slots_total == 5, "slots: the budget caps at five")


static func _test_full_budget_refuses_without_spending(check: Callable) -> void:
	var game := _game()
	var spots := _spots(game, 3)
	check.call(spots.size() == 3, "slots: the world offers three spread build spots")
	check.call(game.try_place_build("arrow", spots[0]), "slots: first build succeeds")
	check.call(game.try_place_build("arrow", spots[1]), "slots: second build succeeds")
	check.call(game.slots_used() == 2, "slots: two defenses count")
	check.call(not game.has_free_slot(), "slots: the budget is full")

	var wood_before: int = game.resources["wood"]
	check.call(not game.try_place_build("arrow", spots[2]),
		"slots: a third placement is refused")
	check.call(game.world.pads.size() == 2,
		"slots: the refused placement creates no pad")
	check.call(game.resources["wood"] == wood_before,
		"slots: a refused placement costs nothing")
	check.call(not game.begin_placement(), "slots: placement mode will not start when full")


static func _test_sell_frees_a_slot(check: Callable) -> void:
	var game := _game()
	var spots := _spots(game, 3)
	check.call(game.try_place_build("bramble", spots[0]), "slots: first bramble placed")
	check.call(game.try_place_build("bramble", spots[1]), "slots: second bramble placed")
	check.call(not game.has_free_slot(), "slots: budget full before salvage")
	var pad = game.world.pads[0]
	check.call(Towers.sell(game, pad), "slots: a defense can be salvaged")
	check.call(game.has_free_slot(), "slots: salvage frees the slot")
	check.call(game.world.pads.size() == 1, "slots: salvage removes the pad")
	check.call(game.try_place_build("bramble", spots[2]),
		"slots: the freed slot can be spent")
	check.call(game.slots_used() == 2, "slots: the budget is full again")
