extends RefCounted
## v1.7 cycle-boundary regression coverage.
##
## Standing defenses are no longer auto-salvaged at rollover: they carry their
## exact persistent state into the next cycle, empty pad scaffolding is dropped,
## leftovers are cached without a refund, and the checkpoint owns an immutable
## tower snapshot that can rewind upgrades, repairs, damage, salvage and builds.

const TOWER_ROW_KEYS := ["x", "y", "type", "level", "hp", "maxHp", "broken", "spent"]


static func run(check: Callable) -> void:
	_test_tower_persistence(check)
	_test_empty_pads_dropped(check)
	_test_no_auto_refund_and_cache(check)
	_test_dawn_cache_cap(check)
	_test_manual_salvage(check)
	_test_checkpoint_exact_and_immutable(check)
	_test_checkpoint_restores_after_changes(check)
	_test_checkpoint_missing_towers(check)
	_test_malformed_checkpoint_fails_closed(check)
	_test_tent_loss_rewinds(check)
	_test_camp_tier_cap(check)


## A cycle that has earned slots, upgraded the camp and ended on night 5.
static func _ended_cycle() -> Game:
	var game := Game.new()
	game.start_run()
	game.day = 5
	game.phase = "night"
	game.slots_total = 4
	game.slot_awards_claimed = [2, 4]
	game.upgrades = {"weapon": 1, "armor": 2, "fire": 3, "tent": 1}
	game.resources = {"wood": 10, "stone": 4, "berries": 0, "herbs": 0}
	return game


static func _add_tower(game: Game, type: String, at: Vector2) -> Tower:
	var pad := GameWorld.Pad.new(at.x, at.y)
	game.world.pads.append(pad)
	return Towers.create(game, type, pad)


static func _add_empty_pad(game: Game, at: Vector2) -> void:
	game.world.pads.append(GameWorld.Pad.new(at.x, at.y))


static func _pad_at(game: Game, at: Vector2):
	for pad in game.world.pads:
		if is_equal_approx(pad.x, at.x) and is_equal_approx(pad.y, at.y):
			return pad
	return null


static func _tower_at(game: Game, at: Vector2) -> Tower:
	var pad = _pad_at(game, at)
	return pad.tower if pad != null else null


static func _row_at(rows: Array, at: Vector2) -> Dictionary:
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		if is_equal_approx(float(row.get("x", INF)), at.x) \
				and is_equal_approx(float(row.get("y", INF)), at.y):
			return row
	return {}


static func _has_duplicate_coordinates(pads: Array) -> bool:
	for i in range(pads.size()):
		for j in range(i + 1, pads.size()):
			var a = pads[i]
			var b = pads[j]
			if is_equal_approx(a.x, b.x) and is_equal_approx(a.y, b.y):
				return true
	return false


static func _spent_equal(a, b) -> bool:
	if typeof(a) != TYPE_DICTIONARY or typeof(b) != TYPE_DICTIONARY:
		return false
	if (a as Dictionary).size() != (b as Dictionary).size():
		return false
	for key in (a as Dictionary).keys():
		if not (b as Dictionary).has(key):
			return false
		if int((a as Dictionary)[key]) != int((b as Dictionary)[key]):
			return false
	return true


## Compare snapshots by coordinate, not by pad-array order.
static func _assert_rows_equal(check: Callable, expected: Array, actual: Array,
		label: String) -> void:
	check.call(actual.size() == expected.size(), "%s: snapshot size" % label)
	if actual.size() != expected.size():
		return
	for expected_row in expected:
		var at := Vector2(float(expected_row["x"]), float(expected_row["y"]))
		var actual_row := _row_at(actual, at)
		check.call(not actual_row.is_empty(),
			"%s: row at (%.1f, %.1f)" % [label, at.x, at.y])
		if actual_row.is_empty():
			continue
		var keys: Array = actual_row.keys()
		keys.sort()
		var wanted_keys: Array = TOWER_ROW_KEYS.duplicate()
		wanted_keys.sort()
		check.call(keys == wanted_keys, "%s: canonical row keys at (%.1f, %.1f)" % [
			label, at.x, at.y])
		for key in TOWER_ROW_KEYS:
			if key == "spent":
				check.call(_spent_equal(actual_row.get(key), expected_row.get(key)),
					"%s: spent at (%.1f, %.1f)" % [label, at.x, at.y])
			else:
				check.call(actual_row.get(key) == expected_row.get(key),
					"%s: %s at (%.1f, %.1f)" % [label, key, at.x, at.y])


static func _test_tower_persistence(check: Callable) -> void:
	var game := _ended_cycle()
	var intact_at := Vector2(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	var damaged_at := Vector2(WorldLayout.PADS[1].x, WorldLayout.PADS[1].y)
	var broken_at := Vector2(WorldLayout.PADS[2].x, WorldLayout.PADS[2].y)

	var intact := _add_tower(game, "arrow", intact_at)
	intact.hp = intact.maxHp
	intact.cooldown = 9.0
	intact.flash = 0.75

	var damaged := _add_tower(game, "bramble", damaged_at)
	damaged.level = 2
	damaged.maxHp = 130.0
	damaged.hp = 41.5
	damaged.spent = {"wood": 18, "herbs": 4}
	damaged.cooldown = 8.0
	damaged.flash = 0.5

	var broken := _add_tower(game, "brazier", broken_at)
	broken.maxHp = 80.0
	broken.hp = 0.0
	broken.broken = true
	broken.spent = {"wood": 6, "stone": 10, "herbs": 1}
	broken.cooldown = 7.0
	broken.flash = 0.25

	var expected := Towers.snapshot(game)
	game._begin_new_cycle()

	check.call(game.world.pads.size() == 3, "cycle: all occupied pads survive")
	check.call(not _has_duplicate_coordinates(game.world.pads),
		"cycle: carried towers have unique coordinates")
	_assert_rows_equal(check, expected, Towers.snapshot(game), "cycle: persistent towers")
	check.call(_tower_at(game, intact_at).type == "arrow"
		and _tower_at(game, intact_at).level == 1
		and is_equal_approx(_tower_at(game, intact_at).hp, 70.0),
		"cycle: the intact tower keeps type, level and hp")
	check.call(_tower_at(game, damaged_at).type == "bramble"
		and _tower_at(game, damaged_at).level == 2
		and is_equal_approx(_tower_at(game, damaged_at).hp, 41.5)
		and is_equal_approx(_tower_at(game, damaged_at).maxHp, 130.0),
		"cycle: the damaged tower keeps its exact hp and maxHp")
	check.call(_tower_at(game, broken_at).type == "brazier"
		and _tower_at(game, broken_at).broken
		and is_equal_approx(_tower_at(game, broken_at).hp, 0.0)
		and is_equal_approx(_tower_at(game, broken_at).maxHp, 80.0),
		"cycle: the broken tower stays broken at zero hp")
	for at in [intact_at, damaged_at, broken_at]:
		var tower := _tower_at(game, at)
		check.call(tower.cooldown == Tower.DEFAULT_COOLDOWN and tower.flash == 0.0,
			"cycle: transient timers reset at (%.1f, %.1f)" % [at.x, at.y])


static func _test_empty_pads_dropped(check: Callable) -> void:
	var game := _ended_cycle()
	var empty_before := Vector2(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	var occupied_a := Vector2(WorldLayout.PADS[1].x, WorldLayout.PADS[1].y)
	var empty_between := Vector2(WorldLayout.PADS[2].x, WorldLayout.PADS[2].y)
	var occupied_b := Vector2(WorldLayout.PADS[3].x, WorldLayout.PADS[3].y)

	# An empty pad ahead of the first occupied pad is the regression case: the
	# old "erase while iterating" shape could skip the next defense.
	_add_empty_pad(game, empty_before)
	_add_tower(game, "arrow", occupied_a)
	_add_empty_pad(game, empty_between)
	_add_tower(game, "bramble", occupied_b)
	var expected := Towers.snapshot(game)

	game._begin_new_cycle()

	check.call(game.world.pads.size() == 2, "cycle: empty pads are removed")
	check.call(_pad_at(game, empty_before) == null,
		"cycle: an empty pad before an occupied pad is dropped")
	check.call(_pad_at(game, empty_between) == null,
		"cycle: an empty pad between occupied pads is dropped")
	check.call(_tower_at(game, occupied_a) != null and _tower_at(game, occupied_b) != null,
		"cycle: both occupied pads survive the drop")
	_assert_rows_equal(check, expected, Towers.snapshot(game), "cycle: occupied pads only")


static func _test_no_auto_refund_and_cache(check: Callable) -> void:
	var game := _ended_cycle()
	var at := Vector2(WorldLayout.PADS[4].x, WorldLayout.PADS[4].y)
	var arrow := _add_tower(game, "arrow", at)
	var spent: Dictionary = arrow.spent.duplicate(true)
	# 16 wood and 4 stone are the leftovers. A half-value refund would add 6
	# wood and 2 stone before the cache, which this exact result rules out.
	game.resources = {"wood": 16, "stone": 4, "berries": 3, "herbs": 0}

	game._begin_new_cycle()

	var start: Dictionary = GameData.economy()["start"]
	check.call(int(game.resources["wood"]) == int(start["wood"]) + 4,
		"cycle: no automatic refund — 16 wood caches 4")
	check.call(int(game.resources["stone"]) == int(start["stone"]) + 1,
		"cycle: no automatic refund — 4 stone caches 1")
	check.call(int(game.resources["berries"]) == int(start["berries"]),
		"cycle: three berries cache nothing")
	check.call(int(game.resources["herbs"]) == int(start["herbs"]),
		"cycle: an empty pile adds nothing")
	check.call(_tower_at(game, at) != null, "cycle: the un-salvaged tower remains")
	check.call(_tower_at(game, at).spent == spent,
		"cycle: leftovers do not rewrite the tower's spent record")


static func _test_dawn_cache_cap(check: Callable) -> void:
	var game := _ended_cycle()
	game.resources = {"wood": 100, "stone": 40, "berries": 3, "herbs": 0}
	game._begin_new_cycle()

	var start: Dictionary = GameData.economy()["start"]
	var cap := int(GameData.economy()["dawn_cache_cap"])
	check.call(int(game.resources["wood"]) == int(start["wood"]) + cap,
		"cycle: the dawn cache caps a hoard")
	check.call(int(game.resources["stone"]) == int(start["stone"]) + cap,
		"cycle: the cache applies per resource")
	check.call(int(game.resources["berries"]) == int(start["berries"]),
		"cycle: a quarter of three berries floors to nothing")
	check.call(int(game.resources["herbs"]) == int(start["herbs"]),
		"cycle: an empty pile caches nothing")


static func _test_manual_salvage(check: Callable) -> void:
	var game := _ended_cycle()
	game.phase = "day"
	game.resources = {"wood": 20, "stone": 10, "berries": 0, "herbs": 0}
	var at := Vector2(WorldLayout.PADS[5].x, WorldLayout.PADS[5].y)
	var pad := GameWorld.Pad.new(at.x, at.y)
	game.world.pads.append(pad)
	check.call(game.try_build("arrow", pad), "salvage: an arrow tower builds")
	check.call(_spent_equal(pad.tower.spent, {"wood": 12, "stone": 4}),
		"salvage: the build records its cost")

	game.open_pad_menu(pad)
	check.call(game.menu != null and game.menu["options"].size() == 2,
		"salvage: the day menu still offers upgrade and salvage")
	game.execute_menu_option(1)

	check.call(_pad_at(game, at) == null, "salvage: the pad is removed")
	check.call(Towers.snapshot(game).is_empty(), "salvage: no tower row is emitted")
	check.call(int(game.resources["wood"]) == 8 + 6,
		"salvage: half of the 12 wood is refunded")
	check.call(int(game.resources["stone"]) == 6 + 2,
		"salvage: half of the 4 stone is refunded")


static func _test_checkpoint_exact_and_immutable(check: Callable) -> void:
	var game := _ended_cycle()
	game.cycle = 2
	game.total_nights = 7
	var intact_at := Vector2(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	var damaged_at := Vector2(WorldLayout.PADS[1].x, WorldLayout.PADS[1].y)
	var broken_at := Vector2(WorldLayout.PADS[2].x, WorldLayout.PADS[2].y)

	_add_tower(game, "arrow", intact_at)
	var damaged := _add_tower(game, "bramble", damaged_at)
	damaged.level = 2
	damaged.maxHp = 130.0
	damaged.hp = 41.5
	damaged.spent = {"wood": 18, "herbs": 4}
	var broken := _add_tower(game, "brazier", broken_at)
	broken.maxHp = 80.0
	broken.hp = 0.0
	broken.broken = true
	broken.spent = {"wood": 6, "stone": 10, "herbs": 1}

	game.capture_checkpoint()
	var frozen: Array = (game.checkpoint["towers"] as Array).duplicate(true)
	var expected := Towers.snapshot(game)
	check.call(frozen == expected, "checkpoint: it stores the canonical snapshot")
	check.call(_row_at(frozen, damaged_at).get("level") == 2,
		"checkpoint: a damaged tower's level is captured")
	check.call(_row_at(frozen, broken_at).get("broken") == true,
		"checkpoint: a broken tower is captured as broken")

	# Mutate every persistent dimension the snapshot must protect.
	game.resources = {"wood": 200, "stone": 200, "berries": 20, "herbs": 200}
	var intact_pad = _pad_at(game, intact_at)
	check.call(Towers.upgrade(game, intact_pad), "checkpoint: a later upgrade applies")
	_tower_at(game, damaged_at).hp = 12.0
	var broken_pad = _pad_at(game, broken_at)
	check.call(Towers.repair(game, broken_pad), "checkpoint: a later repair applies")
	check.call(Towers.sell(game, broken_pad), "checkpoint: a later salvage applies")
	var built_at := Vector2(WorldLayout.PADS[4].x, WorldLayout.PADS[4].y)
	var built_pad := GameWorld.Pad.new(built_at.x, built_at.y)
	game.world.pads.append(built_pad)
	check.call(game.try_build("lantern", built_pad), "checkpoint: a later build applies")

	check.call(Towers.snapshot(game) != expected,
		"checkpoint: the live defenses changed after capture")
	check.call(game.checkpoint["towers"] == frozen,
		"checkpoint: later upgrades, repairs, damage, salvage and builds cannot mutate it")

	check.call(game.restore_checkpoint(), "checkpoint: the rewind succeeds")
	_assert_rows_equal(check, expected, Towers.snapshot(game), "checkpoint: restored towers")
	check.call(not _has_duplicate_coordinates(game.world.pads),
		"checkpoint: restore replaces the live set instead of appending")
	check.call(game.world.pads.size() == 3, "checkpoint: exactly three original pads return")
	check.call(_tower_at(game, built_at) == null,
		"checkpoint: a tower built after capture is removed")
	check.call(typeof(_tower_at(game, intact_at).spent["wood"]) == TYPE_INT,
		"checkpoint: restored spent values are integers")

	check.call(game.restore_checkpoint(), "checkpoint: a second rewind also succeeds")
	_assert_rows_equal(check, expected, Towers.snapshot(game), "checkpoint: second restore")
	check.call(not _has_duplicate_coordinates(game.world.pads),
		"checkpoint: repeated restores never duplicate pads")


static func _test_checkpoint_restores_after_changes(check: Callable) -> void:
	var game := _ended_cycle()
	game.cycle = 2
	var arrow_at := Vector2(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	var bramble_at := Vector2(WorldLayout.PADS[1].x, WorldLayout.PADS[1].y)
	_add_tower(game, "arrow", arrow_at)
	_add_tower(game, "bramble", bramble_at)
	game.capture_checkpoint()
	var expected := Towers.snapshot(game)

	game.resources = {"wood": 200, "stone": 200, "berries": 20, "herbs": 200}
	check.call(Towers.upgrade(game, _pad_at(game, arrow_at)),
		"checkpoint: the arrow upgrades after capture")
	_tower_at(game, bramble_at).hp = 3.0
	check.call(Towers.sell(game, _pad_at(game, bramble_at)),
		"checkpoint: the damaged bramble is salvaged after capture")
	var new_at := Vector2(WorldLayout.PADS[2].x, WorldLayout.PADS[2].y)
	var new_pad := GameWorld.Pad.new(new_at.x, new_at.y)
	game.world.pads.append(new_pad)
	check.call(game.try_build("brazier", new_pad),
		"checkpoint: a new brazier is built after capture")

	check.call(game.restore_checkpoint(), "checkpoint: upgrade/damage/salvage/build rewinds")
	_assert_rows_equal(check, expected, Towers.snapshot(game),
		"checkpoint: the pre-change towers return exactly")
	check.call(_tower_at(game, new_at) == null,
		"checkpoint: the post-capture build is gone")


static func _test_checkpoint_missing_towers(check: Callable) -> void:
	var game := _ended_cycle()
	var at := Vector2(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	_add_tower(game, "arrow", at)
	game.capture_checkpoint()
	game.checkpoint.erase("towers")

	check.call(game.restore_checkpoint(),
		"checkpoint: a pre-v1.7 checkpoint without a tower key still rewinds")
	check.call(game.world.pads.is_empty(),
		"checkpoint: a missing tower snapshot means an empty defense set")


static func _test_malformed_checkpoint_fails_closed(check: Callable) -> void:
	var game := _ended_cycle()
	var at := Vector2(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	_add_tower(game, "arrow", at)
	game.capture_checkpoint()
	var before := Towers.snapshot(game)
	var before_day := game.day
	var before_resources: Dictionary = game.resources.duplicate(true)
	var row: Dictionary = before[0]
	# Duplicate coordinates are a malformed snapshot: restore must reject the
	# whole set rather than applying one row and leaving a partial state.
	game.checkpoint["towers"] = [row, row.duplicate(true)]
	check.call(not Towers.validate(game.checkpoint["towers"]),
		"checkpoint: duplicate rows fail validation")

	check.call(not game.restore_checkpoint(),
		"checkpoint: a malformed snapshot refuses the rewind")
	_assert_rows_equal(check, before, Towers.snapshot(game),
		"checkpoint: a malformed snapshot leaves live towers untouched")
	check.call(game.day == before_day, "checkpoint: a failed rewind does not advance time")
	check.call(game.resources == before_resources,
		"checkpoint: a failed rewind does not touch resources")
	check.call(not game._restoring_checkpoint,
		"checkpoint: a failed rewind clears its re-entry guard")


static func _test_tent_loss_rewinds(check: Callable) -> void:
	var game := _ended_cycle()
	var tower_at := Vector2(WorldLayout.PADS[4].x, WorldLayout.PADS[4].y)
	var spare_at := Vector2(WorldLayout.PADS[5].x, WorldLayout.PADS[5].y)
	_add_tower(game, "arrow", tower_at)
	_add_tower(game, "bramble", spare_at)
	game._begin_new_cycle()
	var expected := Towers.snapshot(game)
	check.call(expected.size() == 2, "checkpoint: the dawn snapshot owns the carried towers")

	game.day = 3
	game.phase = "night"
	game.resources = {"wood": 200, "stone": 200, "berries": 20, "herbs": 200}
	check.call(Towers.upgrade(game, _pad_at(game, tower_at)),
		"checkpoint: the tower upgrades inside the cycle")
	check.call(Towers.sell(game, _pad_at(game, spare_at)),
		"checkpoint: the spare is salvaged inside the cycle")
	var late_at := Vector2(WorldLayout.PADS[6].x, WorldLayout.PADS[6].y)
	var late_pad := GameWorld.Pad.new(late_at.x, late_at.y)
	game.world.pads.append(late_pad)
	check.call(game.try_build("lantern", late_pad),
		"checkpoint: a late tower is built inside the cycle")

	game.damage_tent(9999.0)

	check.call(game.phase == "day", "checkpoint: a tent loss rewinds the cycle")
	check.call(game.day == 1, "checkpoint: the rewind returns to the cycle dawn")
	_assert_rows_equal(check, expected, Towers.snapshot(game),
		"checkpoint: the tent-loss rewind restores the dawn towers")
	check.call(_tower_at(game, late_at) == null,
		"checkpoint: the late build does not survive the rewind")
	check.call(not _has_duplicate_coordinates(game.world.pads),
		"checkpoint: the tent-loss rewind does not duplicate towers")


static func _test_camp_tier_cap(check: Callable) -> void:
	var cycles: Dictionary = GameData.difficulty()["cycles"]
	var ceiling := int(cycles["max_camp_tier"])
	var game := Game.new()
	game.start_run()
	check.call(game.camp_tier_cap() == 2, "cycle: cycle 1 caps camp upgrades at two")
	game.cycle = 2
	check.call(game.camp_tier_cap() == 3, "cycle: cycle 2 unlocks a third tier")
	game.cycle = 3
	check.call(game.camp_tier_cap() == 4, "cycle: cycle 3 reaches the ceiling")
	game.cycle = 9
	check.call(game.camp_tier_cap() == ceiling, "cycle: the ceiling never grows past the data")
