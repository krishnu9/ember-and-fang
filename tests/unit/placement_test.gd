extends RefCounted
## Free placement: the day marks buildable ground, the dog chooses a spot, the
## tower is bought there, and salvaging return the ground to the world.


static func run(check: Callable) -> void:
	_test_ground_rules(check)
	_test_placement_mode_gate(check)
	_test_spot_selection(check)
	_test_place_build_refusals(check)
	_test_salvage_returns_the_ground(check)
	_test_placement_blocks_other_interaction(check)
	_test_tutorial_marks_ground(check)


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


## Every generated spot keeps its distance from the lanes and the camp.
static func _test_ground_rules(check: Callable) -> void:
	var game := _game()
	check.call(game.world.pads.is_empty(), "placement: a run starts with no pads")
	check.call(game.world.build_spots.size() > 7, "placement: ground is generated")
	var bad_lane := 0
	for spot in game.world.build_spots:
		var d: float = WorldLayout._distance_to_lanes(spot)
		if d < WorldLayout.BUILD_LANE_MIN or d > WorldLayout.BUILD_LANE_MAX:
			bad_lane += 1
	check.call(bad_lane == 0, "placement: every spot sits beside a lane (%d bad)" % bad_lane)


static func _test_placement_mode_gate(check: Callable) -> void:
	var game := _game()
	check.call(game.begin_placement(), "placement: the day allows it")
	check.call(game.placing, "placement: the mode is on")
	game.cancel_placement()
	check.call(not game.placing and game.placement_spot == null,
		"placement: cancelling clears the mode and the spot")

	game.phase = "dusk"
	check.call(game.begin_placement(), "placement: dusk still allows it")
	game.cancel_placement()

	game.phase = "night"
	check.call(not game.begin_placement(), "placement: night refuses it")

	game.phase = "day"
	game.paused = true
	check.call(not game.begin_placement(), "placement: paused refuses it")
	game.paused = false

	game.menu = {"options": []}
	check.call(not game.begin_placement(), "placement: an open menu refuses it")
	game.menu = null

	game.slots_total = 0
	check.call(not game.begin_placement(), "placement: a full budget refuses it")


static func _test_spot_selection(check: Callable) -> void:
	var game := _game()
	var spot: Vector2 = _spots(game, 1)[0]
	game.dog.x = -400.0
	game.dog.y = -400.0
	game.begin_placement()
	check.call(game.placement_spot == null, "placement: no spot is in reach far from the lanes")
	check.call(game.prompt != null and game.prompt["text"] == "MOVE TO A MARKED SPOT",
		"placement: the prompt asks for a marked spot")

	game.dog.x = spot.x
	game.dog.y = spot.y
	game.update_placement()
	check.call(game.placement_spot == spot, "placement: standing on a spot selects it")
	check.call(game.prompt != null and game.prompt["text"] == "E — BUILD HERE",
		"placement: the prompt offers the build")


static func _test_place_build_refusals(check: Callable) -> void:
	var game := _game()
	var spots := _spots(game, 2)
	check.call(spots.size() == 2, "placement: the world offers two spread spots")

	var wood_before: int = game.resources["wood"]
	check.call(not game.try_place_build("arrow", Vector2(5.0, 5.0)),
		"placement: ground that was not marked is refused")
	check.call(game.world.pads.is_empty(), "placement: the refused spot makes no pad")
	check.call(game.resources["wood"] == wood_before, "placement: a refusal costs nothing")

	check.call(game.try_place_build("arrow", spots[0]), "placement: a marked spot builds")
	check.call(game.world.pads.size() == 1, "placement: building creates the pad")
	check.call(game.world.pads[0].tower != null, "placement: the pad holds its tower")
	check.call(not game.try_place_build("arrow", spots[0]),
		"placement: the same spot cannot be used twice")
	check.call(game.world.pads.size() == 1, "placement: the repeated spot makes no pad")

	game.phase = "night"
	check.call(not game.try_place_build("arrow", spots[1]), "placement: night refuses a build")
	game.phase = "day"

	game.resources = {"wood": 0, "stone": 0, "berries": 0, "herbs": 0}
	check.call(not game.try_place_build("arrow", spots[1]),
		"placement: an unaffordable tower is refused")
	check.call(game.world.pads.size() == 1, "placement: a failed build erases its pad")


static func _test_salvage_returns_the_ground(check: Callable) -> void:
	var game := _game()
	var spot: Vector2 = _spots(game, 1)[0]
	check.call(game.try_place_build("arrow", spot), "placement: a tower stands")
	var pad = game.world.pads[0]
	game.open_pad_menu(pad)
	check.call(game.menu != null and game.menu["options"].size() == 2,
		"placement: a built pad offers upgrade and salvage")
	game.execute_menu_option(1)
	check.call(pad.tower == null, "placement: salvage removes the tower")
	check.call(game.world.pads.is_empty(), "placement: salvage returns the ground")
	check.call(game.menu == null, "placement: salvage closes the menu")
	check.call(game.has_free_slot(), "placement: salvage returns the slot")
	check.call(game.try_place_build("arrow", spot),
		"placement: the returned ground can be built on again")


static func _test_placement_blocks_other_interaction(check: Callable) -> void:
	var game := _game()
	var node = game.world.nodes[0]
	game.dog.x = node.x
	game.dog.y = node.y
	game.begin_placement()
	Input.action_press("interact")
	for _i in range(20):
		game.update(1.0 / 60.0)
	Input.action_release("interact")
	check.call(game.gatherTarget == null, "placement: gathering is blocked while placing")
	check.call(node.charges == 3, "placement: the node keeps its charges while placing")


static func _test_tutorial_marks_ground(check: Callable) -> void:
	var game := _game()
	var tutorial := Tutorial.new()
	game.hints["gathered"] = true
	tutorial.update(game)
	var target: Vector2 = tutorial.target(game)
	check.call(target.is_finite(), "placement: the tutorial build beat has a target")
	check.call(game.world.build_spots.has(target),
		"placement: the tutorial build beat marks a build spot")
