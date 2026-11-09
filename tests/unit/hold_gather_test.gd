extends RefCounted
## Holding E keeps gathering until the node runs dry, and no further: the chain
## stops at the empty node and needs a fresh press. A tap is still one swing.


static func run(check: Callable) -> void:
	_test_hold_chains(check)
	_test_hold_stops_at_depletion(check)
	_test_tap_is_one_swing(check)
	_test_release_cancels(check)
	_test_menus_do_not_repeat(check)


## The bottom wood node, used by every case: it is reachable from the camp and
## carries three charges.
static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	return game


static func _bottom_wood(game):
	for node in game.world.nodes:
		if node.type == "wood" and node.x == 112.0 and node.y == 214.0:
			return node
	return null


static func _stand_at(game, node) -> void:
	game.dog.x = node.x
	game.dog.y = node.y + 14.0


static func _test_hold_chains(check: Callable) -> void:
	var game := _game()
	var node = _bottom_wood(game)
	check.call(node != null, "hold: the bottom wood node exists")
	if node == null:
		return
	_stand_at(game, node)
	var wood_before: int = int(game.resources["wood"])
	var charges_before: int = int(node.charges)
	Input.action_press("interact")
	for _i in range(240):
		game.update(1.0 / 60.0)
	Input.action_release("interact")
	check.call(int(node.charges) == 0, "hold: the node is emptied in one hold")
	check.call(int(game.resources["wood"]) - wood_before == charges_before * int(node.amount),
		"hold: every charge paid its usual yield")


static func _test_hold_stops_at_depletion(check: Callable) -> void:
	var game := _game()
	var node = _bottom_wood(game)
	_stand_at(game, node)
	Input.action_press("interact")
	for _i in range(240):
		game.update(1.0 / 60.0)
	check.call(node.charges == 0, "hold: the hold empties the node")
	var gathered: int = int(game.stats["gathered"])
	# Still holding E: nothing new may be started, here or at the next node.
	for _i in range(120):
		game.update(1.0 / 60.0)
	check.call(int(game.stats["gathered"]) == gathered,
		"hold: an emptied node does not restart while E is held")
	var neighbour = null
	for other in game.world.nodes:
		if other.type == "wood" and other != node and other.charges > 0:
			neighbour = other
			break
	if neighbour != null:
		_stand_at(game, neighbour)
		for _i in range(120):
			game.update(1.0 / 60.0)
		check.call(int(neighbour.charges) == int(neighbour.maxCharges),
			"hold: a full node does not start while E is still held")
		check.call(int(game.stats["gathered"]) == gathered,
			"hold: holding E through a depletion gathers nothing more")
	Input.action_release("interact")
	game.update(1.0 / 60.0)
	if neighbour != null:
		Input.action_press("interact")
		for _i in range(120):
			game.update(1.0 / 60.0)
		Input.action_release("interact")
		check.call(int(neighbour.charges) < int(neighbour.maxCharges),
			"hold: a fresh press starts gathering again")


static func _test_tap_is_one_swing(check: Callable) -> void:
	var game := _game()
	var node = _bottom_wood(game)
	_stand_at(game, node)
	var before: int = int(node.charges)
	Input.action_press("interact")
	game.update(1.0 / 60.0)
	Input.action_release("interact")
	for _i in range(120):
		game.update(1.0 / 60.0)
	check.call(int(node.charges) == before - 1, "hold: a tap commits exactly one swing")


static func _test_release_cancels(check: Callable) -> void:
	var game := _game()
	var node = _bottom_wood(game)
	_stand_at(game, node)
	Input.action_press("interact")
	for _i in range(10):
		game.update(1.0 / 60.0)
	# Walk away mid-swing: the swing must not land on a node out of reach.
	game.dog.x = 240.0
	game.dog.y = 240.0
	for _i in range(120):
		game.update(1.0 / 60.0)
	Input.action_release("interact")
	check.call(int(node.charges) == int(node.maxCharges),
		"hold: walking out of range cancels the swing")

	# Opening a menu or marking ground also ends the swing.
	var second := _game()
	var other = _bottom_wood(second)
	_stand_at(second, other)
	Input.action_press("interact")
	for _i in range(10):
		second.update(1.0 / 60.0)
	second.open_merchant_menu()
	second.update(1.0 / 60.0)
	check.call(second.gatherTarget == null, "hold: a menu cancels the swing")
	second.menu = null
	second.begin_placement()
	for _i in range(10):
		second.update(1.0 / 60.0)
	check.call(second.gatherTarget == null, "hold: placement cancels the swing")
	check.call(int(other.charges) == int(other.maxCharges),
		"hold: no cancelled swing spends a charge")
	Input.action_release("interact")


static func _test_menus_do_not_repeat(check: Callable) -> void:
	var game := _game()
	# Stand at the tent with E held: the merchant opens once, not every frame.
	game.dog.x = game.world.tent.x
	game.dog.y = game.world.tent.y + 20.0
	Input.action_press("interact")
	game.update(1.0 / 60.0)
	check.call(game.menu != null and game.menu["kind"] == "merchant",
		"hold: E at the tent opens the trading post")
	if game.menu == null:
		Input.action_release("interact")
		return
	game.execute_menu_option(game.menu["options"].size() - 1)
	check.call(game.menu == null, "hold: leaving closes it")
	Input.action_release("interact")
