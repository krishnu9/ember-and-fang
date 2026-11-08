extends RefCounted
## Day/night interaction rules:
## 1. a tap (not a hold) on a node commits a gather;
## 2. the bottom wood node is reachable from every side;
## 3. night allows repairs only — no building, upgrades, salvage, camp work or
##    gathering. Dusk still allows all of it.


static func run(check: Callable) -> void:
	_test_tap_gathers(check)
	_test_bottom_node_from_every_side(check)
	_test_night_menus_are_repair_only(check)
	_test_night_blocks_gathering_and_camp(check)


static func _bottom_wood(game):
	for node in game.world.nodes:
		if node.type == "wood" and node.x == 112.0 and node.y == 214.0:
			return node
	return null


## A single press must start the gather; the player should not have to keep E
## held for the whole swing.
static func _test_tap_gathers(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	var node = _bottom_wood(game)
	check.call(node != null, "gather: bottom wood node exists")
	if node == null:
		return
	game.dog.x = node.x
	game.dog.y = node.y + 14.0
	var wood_before: int = game.resources["wood"]
	Input.action_press("interact")
	game.update(1.0 / 60.0)
	Input.action_release("interact")
	for _i in range(90):
		game.update(1.0 / 60.0)
	check.call(node.charges < node.maxCharges, "gather: a tap consumes a charge")
	check.call(game.resources["wood"] > wood_before, "gather: a tap grants wood")


## Reproduces the live report: the bottom tree could not be gathered. Try every
## approach the player can physically reach.
static func _test_bottom_node_from_every_side(check: Callable) -> void:
	var approaches := [
		Vector2(0.0, -22.0),
		Vector2(0.0, 18.0),
		Vector2(-22.0, 0.0),
		Vector2(22.0, 0.0),
	]
	for offset in approaches:
		var game := Game.new()
		game.start_run()
		var node = _bottom_wood(game)
		game.dog.x = node.x + offset.x
		game.dog.y = node.y + offset.y
		var before: int = node.charges
		Input.action_press("interact")
		game.update(1.0 / 60.0)
		Input.action_release("interact")
		for _i in range(90):
			game.update(1.0 / 60.0)
		check.call(node.charges < before, "gather: bottom node reachable at offset %s" % offset)


static func _test_night_menus_are_repair_only(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 999, "stone": 999, "berries": 999, "herbs": 999}
	game.begin_dusk()
	game.begin_night()

	# Empty pad: no menu, only a reminder that defenses are set by day.
	var empty = game.world.pads[0]
	game.dog.x = empty.x
	game.dog.y = empty.y
	game.update_interaction(1.0 / 60.0)
	check.call(game.menu == null, "night: empty pad opens no menu")
	check.call(game.prompt != null and game.prompt["text"].contains("DAY"),
		"night: empty pad explains building is a day action")

	# Damaged tower: a repair row only.
	var pad = game.world.pads[1]
	var tower := Towers.create(game, "arrow", pad)
	tower.hp = 20.0
	game.dog.x = pad.x
	game.dog.y = pad.y
	game.update_interaction(1.0 / 60.0)
	Input.action_press("interact")
	game.update(1.0 / 60.0)
	Input.action_release("interact")
	check.call(game.menu != null, "night: a tower pad opens a menu")
	if game.menu != null:
		var labels: Array = []
		for opt in game.menu["options"]:
			labels.append(String(opt["label"]))
		check.call(labels.size() == 1 and labels[0].contains("REPAIR"),
			"night: damaged tower offers repair only (got %s)" % [labels])
		var hp_before: float = tower.hp
		game.execute_menu_option(0)
		check.call(tower.hp > hp_before, "night: repair restores structure")

	# Full tower: the menu exists but cannot upgrade or salvage.
	game.menu = null
	tower.hp = tower.maxHp
	game.open_pad_menu(pad)
	check.call(game.menu != null and game.menu["options"].size() == 1,
		"night: full tower menu has one row")
	if game.menu != null:
		var labels2: Array = []
		for opt in game.menu["options"]:
			labels2.append(String(opt["label"]))
		check.call(not labels2.has("SALVAGE DEFENSE") and not labels2[0].contains("UPGRADE"),
			"night: full tower cannot upgrade or salvage (got %s)" % [labels2])

	# Direct construction still works at night: tests, the harness and debug flags
	# rely on it. Only the player-facing menu is gated.
	var direct := Towers.create(game, "bramble", game.world.pads[2])
	check.call(direct != null, "night: direct Towers.create still works")


static func _test_night_blocks_gathering_and_camp(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.begin_dusk()
	game.begin_night()

	var node = _bottom_wood(game)
	game.dog.x = node.x
	game.dog.y = node.y
	var charges_before: int = node.charges
	Input.action_press("interact")
	for _i in range(80):
		game.update(1.0 / 60.0)
	Input.action_release("interact")
	check.call(node.charges == charges_before, "night: nodes cannot be gathered")
	check.call(game.menu == null, "night: gathering input opens no menu")

	game.dog.x = game.world.tent.x
	game.dog.y = game.world.tent.y
	Input.action_press("interact")
	game.update(1.0 / 60.0)
	Input.action_release("interact")
	check.call(game.menu == null, "night: tent offers no camp upgrades")

	# Defence in depth: an option without night_ok must be refused by the executor.
	game.menu = {
		"kind": "test",
		"title": "TEST",
		"subtitle": "",
		"options": [{"label": "BUILD", "desc": "", "action": func() -> bool: return true}],
		"index": 0,
	}
	var before: int = game.menu["options"].size()
	game.execute_menu_option(0)
	check.call(game.menu != null and game.menu["options"].size() == before,
		"night: non-repair action is refused")
