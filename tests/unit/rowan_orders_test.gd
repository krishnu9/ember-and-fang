extends RefCounted
## Story 003 self-check: Sir Rowan's four day orders and their rules.


static func run(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "rowan: orders load")
	# `_sleep` is a settings block, not a fifth order. Count order keys only.
	var order_keys := _order_keys()
	check.call(order_keys.size() == 4, "rowan: four orders")
	check.call(order_keys.has("gather") and order_keys.has("fortify")
		and order_keys.has("rest") and order_keys.has("scout"),
		"rowan: the counted keys are the real, non-underscore orders")

	var game := Game.new()
	game.start_run()
	check.call(game.rowan != null, "rowan: exists at run start")

	# Gather, full value then diminishing returns.
	game.rowan_order = "gather"
	game.rowan_last_order = ""
	game.rowan_streak = 0
	var wood := int(game.resources["wood"])
	game._apply_rowan_order()
	check.call(int(game.resources["wood"]) > wood, "rowan: gather adds wood")
	check.call(int(game.rowan_gain["wood"]) == 2, "rowan: full value on first use")
	game._apply_rowan_order()
	check.call(int(game.rowan_gain["wood"]) == 1, "rowan: repeat declines")
	game._apply_rowan_order()
	game._apply_rowan_order()
	check.call(int(game.rowan_gain["wood"]) == 0, "rowan: fourth repeat gives nothing")

	# Fortify repairs the tent.
	game.rowan_last_order = ""
	game.rowan_streak = 0
	game.world.tent.hp = 10.0
	game.rowan_order = "fortify"
	game._apply_rowan_order()
	check.call(game.world.tent.hp > 10.0, "rowan: fortify repairs the tent")
	check.call(game.world.tent.hp <= game.world.tent.maxHp, "rowan: repair caps at max")

	# Rest raises the dog's effective max HP.
	game.rowan_last_order = ""
	game.rowan_streak = 0
	game.rowan_order = "rest"
	game._apply_rowan_order()
	var base: float = game.dog.maxHp + game.upgrades["armor"] * 18.0
	check.call(game.dog.effective_max_hp(game) > base, "rowan: rest raises max hp")

	# Scout reveals the next night's first wave.
	game.rowan_last_order = ""
	game.rowan_streak = 0
	game.rowan_order = "scout"
	game._apply_rowan_order()
	check.call(game.next_wave_preview != "", "rowan: scout reveals a wave")
	check.call(game.next_wave_preview.begins_with("SCOUT: 3 WAVES"),
		"rowan: scout reports the wave count")
	check.call(not _mentions_an_enemy(game.next_wave_preview),
		"rowan: scout names no enemy, only the mood")

	# One order per day: the menu is open before a choice and read-only after.
	game.rowan_order = ""
	game.open_rowan_menu()
	check.call(game.menu != null and game.menu["options"].size() == 4, "rowan: menu has four orders")
	game.menu = null
	game.rowan_order = "gather"
	game.open_rowan_menu()
	check.call(not game.menu["options"][1].has("action"), "rowan: menu is read-only after choosing")
	game.menu = null

	# Walking to the job.
	game.rowan.assign("gather", Vector2(120, 120))
	check.call(game.rowan.state == "walking", "rowan: walks to the job")

	# Gather is delivered in visible instalments while he works.
	var g2 := Game.new()
	g2.start_run()
	g2.rowan_order = "gather"
	g2.rowan_last_order = ""
	g2.rowan_streak = 0
	g2.rowan_gain = {}
	g2.resources["wood"] = 0
	g2.resources["stone"] = 0
	g2.rowan.assign("gather", Vector2(120, 120))
	g2.rowan.state = "working"
	g2.rowan.work_time = 99.0
	g2.rowan.work_ticks = 0
	g2._update_rowan_work(1.0 / 60.0)
	check.call(g2.resources["wood"] == 2, "rowan: wood arrives while he works")
	check.call(g2.resources["stone"] == 1, "rowan: stone arrives while he works")
	check.call(int(g2.rowan_gain.get("wood", 0)) == 2, "rowan: visible gain tracks instalments")
	var wood_at_dusk: int = g2.resources["wood"]
	g2._apply_rowan_order()
	check.call(g2.resources["wood"] == wood_at_dusk, "rowan: dusk does not pay gathered wood twice")

	# A day cut short still pays the remainder at dusk.
	var g3 := Game.new()
	g3.start_run()
	g3.rowan_order = "gather"
	g3.rowan_last_order = ""
	g3.rowan_streak = 0
	g3.rowan_gain = {"wood": 0, "stone": 0}
	g3.resources["wood"] = 0
	g3.resources["stone"] = 0
	g3.rowan.state = "walking"
	g3._apply_rowan_order()
	check.call(g3.resources["wood"] == 2 and g3.resources["stone"] == 1,
		"rowan: dusk pays what he did not deliver")

	_test_gather_targets_a_node(check)
	_test_depleted_node_is_skipped(check)
	_test_no_node_falls_back(check)
	_test_walking_retargets(check)
	_test_working_finishes_first(check)
	_test_save_round_trip(check)
	_test_wave_flavor(check)


## True when a line counts an enemy kind. No player-facing wave text may.
static func _mentions_an_enemy(line: String) -> bool:
	for word in ["CRAWLER", "SKITTERER", "CARAPACE", "SPITTER", "SPLITTER"]:
		if line.to_upper().contains(word):
			return true
	return false


## Wave banners read their atmosphere from `data/waves.json`; a wave with no
## subtitle renders nothing rather than falling back to a headcount.
static func _test_wave_flavor(check: Callable) -> void:
	var waves := WaveRunner.build_waves(1)
	check.call(waves.size() == 3, "waves: three waves a night")
	for wave in waves:
		check.call(wave.has("subtitle"), "waves: every built wave carries a subtitle")
		check.call(not _mentions_an_enemy(String(wave["subtitle"])),
			"waves: the banner names no enemy")
	var runner := WaveRunner.new(1, 1)
	check.call(runner.wave_flavor(waves[0]) == String(GameData.waves[0]["subtitle"]),
		"waves: the flavour comes from the data")
	check.call(runner.wave_flavor({"groups": []}) == "",
		"waves: a wave with no subtitle renders nothing")


## The gather order walks him to a real wood or stone node — the nearest one
## that still has charges — and working it costs it nothing.
static func _test_gather_targets_a_node(check: Callable) -> void:
	var game := _game()
	game.assign_rowan_order("gather")
	var index: int = game.rowan.target_node
	check.call(index >= 0, "rowan: gather walks him to a resource node")
	if index < 0:
		return
	var node = game.world.nodes[index]
	check.call(node.type in ["wood", "stone"], "rowan: gather picks wood or stone")
	check.call(node.charges > 0, "rowan: gather never picks an empty node")
	check.call(is_equal_approx(game.rowan.target.x, node.x)
		and is_equal_approx(game.rowan.target.y, node.y),
		"rowan: the walk target is the node itself")
	check.call(game.rowan.state == "walking", "rowan: the order starts him walking")

	var chosen_d := Util.dist(game.rowan.x, game.rowan.y, node.x, node.y)
	for i in range(game.world.nodes.size()):
		var other = game.world.nodes[i]
		if not (other.type in ["wood", "stone"]) or other.charges <= 0:
			continue
		check.call(Util.dist(game.rowan.x, game.rowan.y, other.x, other.y) >= chosen_d,
			"rowan: no nearer node was passed over")

	var before: int = int(node.charges)
	game.rowan.state = "working"
	game.rowan.work_time = 99.0
	game._update_rowan_work(1.0 / 60.0)
	check.call(int(node.charges) == before, "rowan: working a node spends no charges")
	check.call(int(game.resources["wood"]) >= 2,
		"rowan: the payout is the same as any gather")


static func _test_depleted_node_is_skipped(check: Callable) -> void:
	var game := _game()
	game.assign_rowan_order("gather")
	var first: int = game.rowan.target_node
	if first < 0:
		return
	game.world.nodes[first].charges = 0
	game.assign_rowan_order("gather")
	check.call(game.rowan.target_node != first,
		"rowan: an emptied node is not assigned again")
	check.call(game.rowan.target_node >= 0,
		"rowan: another node is available to assign")


static func _test_no_node_falls_back(check: Callable) -> void:
	var game := _game()
	for node in game.world.nodes:
		if node.type in ["wood", "stone"]:
			node.charges = 0
	game.assign_rowan_order("gather")
	check.call(game.rowan.target_node == -1,
		"rowan: with no node left he has a point target")
	var point: Array = GameData.rowan_orders["gather"]["target"]
	check.call(is_equal_approx(game.rowan.target.x, float(point[0]))
		and is_equal_approx(game.rowan.target.y, float(point[1])),
		"rowan: the fallback is the order's own point")
	var before: int = int(game.resources["wood"])
	game._apply_rowan_order()
	check.call(int(game.resources["wood"]) > before,
		"rowan: the order still pays out with no node left")


static func _test_walking_retargets(check: Callable) -> void:
	var game := _game()
	game.assign_rowan_order("gather")
	var first: int = game.rowan.target_node
	if first < 0:
		return
	game.world.nodes[first].charges = 0
	game.rowan.state = "walking"
	game._update_rowan_work(1.0 / 60.0)
	check.call(game.rowan.target_node != first,
		"rowan: a node emptying underfoot sends him elsewhere")


static func _test_working_finishes_first(check: Callable) -> void:
	var game := _game()
	game.assign_rowan_order("gather")
	var index: int = game.rowan.target_node
	if index < 0:
		return
	game.rowan.state = "working"
	game.rowan.work_time = 0.0
	game.rowan.work_ticks = 0
	game.resources["wood"] = 0
	game.resources["stone"] = 0
	game.rowan_gain = {}
	game.world.nodes[index].charges = 0
	game._update_rowan_work(1.0 / 60.0)
	check.call(game.rowan.target_node == index,
		"rowan: a node emptying while he works does not move him")
	check.call(int(game.resources["wood"]) == 0,
		"rowan: the first instalment has not come due yet")


static func _test_save_round_trip(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = false
	var had_run := SaveGame.has_run()
	var backup := FileAccess.get_file_as_string(SaveGame.RUN_PATH) if had_run else ""
	var game := _game()
	game.day = 3
	game.phase = "day"
	game.assign_rowan_order("gather")
	var index: int = game.rowan.target_node
	check.call(SaveGame.save_run(game), "rowan: the run saves at a day boundary")

	var restored := Game.new()
	check.call(restored.try_resume(), "rowan: the run resumes")
	check.call(restored.rowan_order == "gather", "rowan: the order round-trips")
	check.call(restored.rowan.target_node == index,
		"rowan: the node index round-trips")
	check.call(restored.rowan.target == game.rowan.target,
		"rowan: the walk target round-trips")

	# A rewind to a save whose node has since been picked clean drops the index.
	restored.world.nodes[index].charges = 0
	restored.rowan.target_node = index
	check.call(not restored._rowan_node_usable(index),
		"rowan: an emptied restored node is refused")

	if had_run:
		var f := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		SaveGame.clear_run()
	SaveGame.suspended = was_suspended


## Order keys only: keys starting with "_" are settings, never orders.
static func _order_keys() -> Array:
	var keys: Array = []
	for id in GameData.rowan_orders:
		if String(id).begins_with("_"):
			continue
		keys.append(String(id))
	return keys


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 0, "stone": 0, "berries": 0, "herbs": 0}
	return game
