extends RefCounted
## Story 08a: the cycle boundary. What carries over is deliberate — camp
## upgrades and build slots live on, defenses are salvaged at half value, the
## stock restarts from the dawn cache, and a tent loss inside the cycle rewinds
## to the morning it began instead of ending the run.


static func run(check: Callable) -> void:
	_test_carryover(check)
	_test_salvage(check)
	_test_dawn_cache_boundary(check)
	_test_checkpoint_restore(check)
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
	# Free placement starts with no pads; this test stands its towers on the
	# legacy anchors so the per-pad assertions keep their meaning.
	for p in WorldLayout.PADS:
		game.world.pads.append(GameWorld.Pad.new(p.x, p.y))
	return game


static func _test_carryover(check: Callable) -> void:
	var game := _ended_cycle()
	game.resources = {"wood": 20, "stone": 10, "berries": 0, "herbs": 0}
	game.try_build("arrow", game.world.pads[0])
	# try_build spends the arrow cost (12 wood, 4 stone): the stock plus the
	# salvage refund is what the dawn cache is measured against.
	game.resources = {"wood": 16, "stone": 4, "berries": 0, "herbs": 0}
	game._begin_new_cycle()

	check.call(game.cycle == 2, "cycle: the boundary opens cycle 2")
	check.call(game.day == 1, "cycle: the day counter resets")
	check.call(game.phase == "day", "cycle: the new cycle starts in the day")
	check.call(game.slots_total == 4, "cycle: earned build slots carry over")
	check.call(game.upgrades["weapon"] == 1 and game.upgrades["armor"] == 2
		and game.upgrades["fire"] == 3 and game.upgrades["tent"] == 1,
		"cycle: camp upgrades carry over")
	check.call(game.world.tent.maxHp == WorldLayout.TENT_MAX_HP + 40.0,
		"cycle: the tent keeps its level")
	check.call(is_equal_approx(game.world.tent.hp, game.world.tent.maxHp),
		"cycle: the tent is rebuilt to full")
	check.call(game.rowan_order == "" and game.rowan_streak == 0,
		"cycle: Rowan's orders reset")
	check.call(not game.checkpoint.is_empty(), "cycle: the new cycle is checkpointed")


static func _test_salvage(check: Callable) -> void:
	var game := _ended_cycle()
	game.resources = {"wood": 20, "stone": 10, "berries": 0, "herbs": 0}
	game.try_build("arrow", game.world.pads[0])
	var spent: Dictionary = game.world.pads[0].tower.spent.duplicate()
	check.call(not spent.is_empty(), "cycle: the tower records what it cost")
	game.resources = {"wood": 16, "stone": 4, "berries": 0, "herbs": 0}
	game._begin_new_cycle()

	check.call(game.world.pads.is_empty(), "cycle: defenses are dismantled and pads cleared")
	# 16 wood + floor(12 / 2) salvage = 22; a quarter is 5 (floor). Stone:
	# 4 + 2 = 6; a quarter is 1. Then the starting stock is added back.
	check.call(game.resources["wood"] == 6 + 5, "cycle: salvage pays half, then caches")
	check.call(game.resources["stone"] == 3 + 1, "cycle: stone salvage follows the same rule")


static func _test_dawn_cache_boundary(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.day = 5
	game.phase = "night"
	game.resources = {"wood": 100, "stone": 40, "berries": 3, "herbs": 0}
	game._begin_new_cycle()

	var start: Dictionary = GameData.economy()["start"]
	var cap := int(GameData.economy()["dawn_cache_cap"])
	check.call(game.resources["wood"] == int(start["wood"]) + cap,
		"cycle: the dawn cache caps a hoard")
	check.call(game.resources["stone"] == int(start["stone"]) + cap,
		"cycle: the cache applies per resource")
	check.call(game.resources["berries"] == int(start["berries"]),
		"cycle: a quarter of three floors to nothing")
	check.call(game.resources["herbs"] == int(start["herbs"]),
		"cycle: an empty pile caches nothing")


static func _test_checkpoint_restore(check: Callable) -> void:
	var empty := Game.new()
	empty.start_run()
	check.call(not empty.restore_checkpoint(), "checkpoint: there is none at a fresh run")

	var game := _ended_cycle()
	game._begin_new_cycle()
	var at_dawn: Dictionary = game.checkpoint.duplicate(true)
	check.call(int(at_dawn["cycle"]) == 2, "checkpoint: it records the cycle")
	check.call(int(at_dawn["day"]) == 1, "checkpoint: it records the day")
	check.call(int(at_dawn["slots_total"]) == 4, "checkpoint: it records the slots")
	var dawn_resources: Dictionary = at_dawn["resources"]
	check.call(int(dawn_resources["wood"]) == int(game.resources["wood"]),
		"checkpoint: it records the stock")

	# Something goes badly wrong later in the cycle.
	game.day = 3
	game.resources = {"wood": 0, "stone": 0, "berries": 0, "herbs": 0}
	game.upgrades = {"weapon": 9, "armor": 9, "fire": 9, "tent": 9}
	game.slots_total = 1
	game.world.tent.hp = 0.0
	game.resources = {"wood": 20, "stone": 10, "berries": 0, "herbs": 0}
	var late_pad := GameWorld.Pad.new(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	game.world.pads.append(late_pad)
	check.call(game.try_build("arrow", late_pad), "checkpoint: a later tower was built")

	check.call(game.restore_checkpoint(), "checkpoint: a saved cycle restores")
	check.call(game.cycle == 2 and game.day == 1, "checkpoint: time rewinds to the cycle dawn")
	check.call(int(game.resources["wood"]) == int(dawn_resources["wood"]),
		"checkpoint: the wood comes back")
	check.call(int(game.resources["stone"]) == int(dawn_resources["stone"]),
		"checkpoint: the stone comes back")
	check.call(game.upgrades["weapon"] == 1 and game.upgrades["tent"] == 1,
		"checkpoint: the camp comes back")
	check.call(game.slots_total == 4, "checkpoint: the slots come back")
	check.call(game.world.pads.is_empty(), "checkpoint: the rewound dawn has no pads")
	check.call(is_equal_approx(game.world.tent.hp, game.world.tent.maxHp),
		"checkpoint: the tent is whole again")
	check.call(game.phase == "day", "checkpoint: the run resumes in the day")

	# No nested restore: a checkpoint must never rewind itself mid-restore.
	game._restoring_checkpoint = true
	check.call(not game.restore_checkpoint(), "checkpoint: a nested restore is refused")
	game._restoring_checkpoint = false


static func _test_tent_loss_rewinds(check: Callable) -> void:
	var game := _ended_cycle()
	game._begin_new_cycle()
	game.day = 3
	game.phase = "night"
	game.damage_tent(9999.0)
	check.call(game.phase == "day", "checkpoint: a tent loss rewinds the cycle")
	check.call(game.day == 1, "checkpoint: the rewind returns to the cycle dawn")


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
