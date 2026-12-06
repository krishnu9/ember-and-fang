extends RefCounted
## End-to-end feature playthrough: every v1.1 feature exercised through night 5.
##
## This is a wiring test, not a balance test: it grants materials and a strong
## tent so it always reaches night 5. Balance lives in balance_sim.gd.

const BalanceSim = preload("res://tests/balance_sim.gd")

const PLAN := ["arrow", "bramble", "brazier", "arrow", "brazier", "lantern", "brazier"]
const ORDERS := ["gather", "fortify", "scout", "rest", "gather"]


static func run(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "playthrough: data loads")

	var was_suspended := SaveGame.suspended
	SaveGame.suspended = true
	var sim := BalanceSim.new()
	var game := Game.new()
	game.start_run()
	_place_pads(game)
	game.input_enabled = false
	game.resources = {"wood": 9999, "stone": 9999, "berries": 9999, "herbs": 9999}
	game.dog.maxHp = 2000.0
	game.dog.hp = 2000.0
	game.world.tent.maxHp = 5000.0
	game.world.tent.hp = 5000.0

	var seen := {}
	var dawn_towers: Array = []
	for night in range(1, 6):
		game.rowan_order = ORDERS[night - 1]
		game.rowan_last_order = ""
		game.rowan_streak = 0
		game._apply_rowan_order()
		check.call(String(game.rowan_order) == ORDERS[night - 1],
			"playthrough: night %d Rowan order applied" % night)
		if game.rowan_order == "scout":
			check.call(game.next_wave_preview != "", "playthrough: scout preview on night %d" % night)
		if game.rowan_order == "rest":
			check.call(game.dog.bonus_hp > 0.0, "playthrough: rest buff on night %d" % night)

		_build(game)
		game.phase = "dusk"
		game.begin_night()
		var t := 0.0
		while game.phase == "night" and t < 240.0:
			sim.autopilot(game)
			game.update(0.05)
			t += 0.05
			for e in game.enemies:
				seen[e.type] = true

		check.call(game.phase != "gameover", "playthrough: survived night %d" % night)
		check.call(game.night_name() == String(GameData.nights[str(night)]["name"]),
			"playthrough: night %d name" % night)
		if game.phase == "gameover":
			break

		game.phaseTime = 0.0
		if night == 5:
			dawn_towers = Towers.snapshot(game)
		game.finish_dawn()
		if night < 5:
			game.world.tent.hp = game.world.tent.maxHp

	check.call(seen.has("spitter"), "playthrough: spitters appeared")
	check.call(seen.has("splitter"), "playthrough: splitters appeared")
	check.call(seen.has("armored"), "playthrough: carapaces appeared")
	check.call(seen.has("boss"), "playthrough: The Widow appeared")
	check.call(game.phase == "day", "playthrough: night 5 opens the next cycle")
	check.call(game.cycle == 2 and game.day == 1, "playthrough: the next cycle starts at day 1")
	check.call(not game.checkpoint.is_empty(), "playthrough: the cycle start is checkpointed")
	check.call(Towers.snapshot(game) == dawn_towers,
		"playthrough: every standing tower survives the rollover exactly")
	check.call(game.world.pads.size() == dawn_towers.size(),
		"playthrough: the rollover does not add or drop occupied pads")
	for row in dawn_towers:
		var at := Vector2(float(row["x"]), float(row["y"]))
		var pad = _pad_at(game, at)
		check.call(pad != null and pad.tower != null
			and pad.tower.type == String(row["type"])
			and pad.tower.level == int(row["level"]),
			"playthrough: the defense at (%.1f, %.1f) survives" % [at.x, at.y])
	check.call((game.checkpoint.get("towers", []) as Array) == dawn_towers,
		"playthrough: the cycle checkpoint snapshots the carried towers")
	sim.free()
	SaveGame.suspended = was_suspended


## Free placement leaves the world without pads; this wiring test stands its
## whole plan on the legacy anchors so the existing per-pad plan keeps working.
static func _place_pads(game: Game) -> void:
	for p in WorldLayout.PADS:
		game.world.pads.append(GameWorld.Pad.new(p.x, p.y))


static func _build(game: Game) -> void:
	for i in range(game.world.pads.size()):
		var pad = game.world.pads[i]
		if pad.tower == null:
			Towers.create(game, PLAN[i % PLAN.size()], pad)
		while pad.tower != null and pad.tower.level < 3:
			if not Towers.upgrade(game, pad):
				break


static func _pad_at(game: Game, at: Vector2):
	for pad in game.world.pads:
		if is_equal_approx(pad.x, at.x) and is_equal_approx(pad.y, at.y):
			return pad
	return null
