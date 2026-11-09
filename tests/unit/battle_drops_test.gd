extends RefCounted
## Battle drops are a data table, not a branch: each enemy's `drops` groups roll
## independently and pay out as pickups, the Widow pays a direct bounty, and the
## loader refuses a table it could not pay. Wood is collectable so night repair
## is reachable from the battlefield.


static func run(check: Callable) -> void:
	_test_tables_live_in_data(check)
	_test_group_pays_its_picks(check)
	_test_chance_zero_never_pays(check)
	_test_wood_pickup_pays_one(check)
	_test_boss_bounty_is_direct(check)
	_test_enemy_without_a_table(check)
	_test_dawn_clears_uncollected_drops(check)
	_test_loader_refuses_a_bad_table(check)


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	return game


## Swap one enemy's definition for the duration of a case, then put it back: the
## loader's table is shared state, and a test must not leak into the next one.
static func _with_def(type: String, def: Dictionary, body: Callable) -> void:
	var saved: Dictionary = GameData.enemies[type]
	GameData.enemies[type] = def
	body.call()
	GameData.enemies[type] = saved


static func _kill(game: Game, type: String) -> void:
	var e := Enemies.create(game, type, 0, 120.0, 120.0)
	Enemies.kill(game, e)


static func _test_tables_live_in_data(check: Callable) -> void:
	for id in ["crawler", "runner", "spitter", "splitter", "armored"]:
		var groups: Array = GameData.enemies[id].get("drops", [])
		check.call(_has_group(groups, 0.16, "berry"), "%s: the 16%% berry/herb roll is data" % id)
		check.call(_has_group(groups, 0.12, "wood"), "%s: the 12%% wood roll is data" % id)
	var carapace: Array = GameData.enemies["armored"].get("drops", [])
	check.call(_has_group(carapace, 0.5, "stone"), "drops: carapace keeps its 50% stone roll")


## True when some group with this exact chance can pay out this kind.
static func _has_group(groups: Array, chance: float, kind: String) -> bool:
	for g in groups:
		if not is_equal_approx(float(g.get("chance", -1.0)), chance):
			continue
		for p in g.get("pick", []):
			if String(p.get("kind", "")) == kind:
				return true
	return false


static func _test_group_pays_its_picks(check: Callable) -> void:
	var game := _game()
	_with_def("crawler", {
		"name": "Crawler", "hp": 30.0, "speed": 25.0, "dmg": 7.0,
		"r": 6.0, "armor": 0.0, "bounty": 1,
		"drops": [{"chance": 1.0, "count": 2, "life": 12.0,
			"pick": [{"kind": "wood", "weight": 1.0}]}],
	}, func() -> void:
		_kill(game, "crawler")
	)
	check.call(game.pickups.size() == 2, "drops: a certain group pays its count")
	check.call(String(game.pickups[0]["kind"]) == "wood", "drops: the group's kind is paid")
	check.call(is_equal_approx(float(game.pickups[0]["life"]), 12.0),
		"drops: the group's life is paid")


static func _test_chance_zero_never_pays(check: Callable) -> void:
	var game := _game()
	_with_def("crawler", {
		"name": "Crawler", "hp": 30.0, "speed": 25.0, "dmg": 7.0,
		"r": 6.0, "armor": 0.0, "bounty": 1,
		"drops": [{"chance": 0.0, "count": 1,
			"pick": [{"kind": "wood", "weight": 1.0}]}],
	}, func() -> void:
		_kill(game, "crawler")
	)
	check.call(game.pickups.is_empty(), "drops: a zero chance never pays")


static func _test_wood_pickup_pays_one(check: Callable) -> void:
	var game := _game()
	_with_def("crawler", {
		"name": "Crawler", "hp": 30.0, "speed": 25.0, "dmg": 7.0,
		"r": 6.0, "armor": 0.0, "bounty": 1,
		"drops": [{"chance": 1.0, "count": 1,
			"pick": [{"kind": "wood", "weight": 1.0}]}],
	}, func() -> void:
		_kill(game, "crawler")
	)
	if game.pickups.is_empty():
		check.call(false, "drops: the wood drop exists to collect")
		return
	var wood_before: int = int(game.resources["wood"])
	var drop: Dictionary = game.pickups[0]
	game.dog.x = float(drop["x"])
	game.dog.y = float(drop["y"]) + 4.0
	game.update_pickups(1.0 / 60.0)
	check.call(int(game.resources["wood"]) == wood_before + 1,
		"drops: a wood pickup is worth exactly one wood")
	check.call(game.pickups.is_empty(), "drops: a collected wood pickup is consumed")


static func _test_boss_bounty_is_direct(check: Callable) -> void:
	var game := _game()
	var before: Dictionary = game.resources.duplicate()
	_kill(game, "boss")
	for kind in GameData.enemies["boss"]["bounty_resources"].keys():
		var paid: int = int(GameData.enemies["boss"]["bounty_resources"][kind])
		check.call(int(game.resources[kind]) == int(before[kind]) + paid,
			"drops: the Widow pays %d %s directly" % [paid, String(kind)])
	var groups: Array = GameData.enemies["boss"]["drops"]
	var expected := 0
	for g in groups:
		expected += int(g["count"])
	check.call(game.pickups.size() == expected,
		"drops: the Widow still scatters her pickups")


static func _test_enemy_without_a_table(check: Callable) -> void:
	var game := _game()
	_with_def("crawler", {
		"name": "Crawler", "hp": 30.0, "speed": 25.0, "dmg": 7.0,
		"r": 6.0, "armor": 0.0, "bounty": 1,
	}, func() -> void:
		_kill(game, "crawler")
	)
	check.call(game.stats["kills"] == 1, "drops: an enemy with no table still dies")
	check.call(game.pickups.is_empty(), "drops: an enemy with no table drops nothing")


static func _test_dawn_clears_uncollected_drops(check: Callable) -> void:
	var game := _game()
	game.pickups.append({"kind": "wood", "x": 10.0, "y": 10.0, "life": 30.0})
	game.finish_dawn()
	check.call(game.pickups.is_empty(), "drops: dawn clears every uncollected pickup")
	check.call(game.phase == "day", "drops: dawn returns to the day")


static func _test_loader_refuses_a_bad_table(check: Callable) -> void:
	# A refusal leaves its message in `last_error`, and `ensure_loaded` reports
	# that field once the loader has run. Putting it back keeps the rest of the
	# suite from seeing a stale failure.
	var saved_error: String = GameData.last_error
	var entry := {
		"name": "x", "hp": 1.0, "speed": 1.0, "dmg": 1.0, "r": 1.0, "armor": 0.0, "bounty": 0,
	}
	var unknown_kind := entry.duplicate(true)
	unknown_kind["drops"] = [{"chance": 1.0, "count": 1,
		"pick": [{"kind": "gold", "weight": 1.0}]}]
	check.call(not GameData._validate_drops("x", unknown_kind),
		"drops: an unknown pickup kind is refused")

	var bad_chance := entry.duplicate(true)
	bad_chance["drops"] = [{"chance": 1.5, "count": 1,
		"pick": [{"kind": "wood", "weight": 1.0}]}]
	check.call(not GameData._validate_drops("x", bad_chance),
		"drops: a chance outside 0-1 is refused")

	var zero_count := entry.duplicate(true)
	zero_count["drops"] = [{"chance": 1.0, "count": 0,
		"pick": [{"kind": "wood", "weight": 1.0}]}]
	check.call(not GameData._validate_drops("x", zero_count),
		"drops: a non-positive count is refused")

	var no_picks := entry.duplicate(true)
	no_picks["drops"] = [{"chance": 1.0, "count": 1, "pick": []}]
	check.call(not GameData._validate_drops("x", no_picks),
		"drops: a group with no picks is refused")

	var bad_bounty := entry.duplicate(true)
	bad_bounty["bounty_resources"] = {"gold": 2}
	check.call(not GameData._validate_bounty("x", bad_bounty),
		"drops: a bounty naming an unknown resource is refused")

	check.call(GameData._validate_drops("x", entry),
		"drops: an enemy with no table passes the loader")
	GameData.last_error = saved_error
