extends RefCounted
## Story 005 self-check: the new content is data-driven and wired in.


static func run(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "content: data loads")
	check.call(GameData.enemies.size() == 6, "content: six enemy types")
	check.call(GameData.towers.size() == 4, "content: four towers")

	var spitter: Dictionary = GameData.enemies.get("spitter", {})
	check.call(spitter.has("ranged"), "content: spitter attacks at range")
	var splitter: Dictionary = GameData.enemies.get("splitter", {})
	check.call(splitter.has("split"), "content: splitter changes the board on death")

	var w3 := WaveRunner.build_waves(3)
	var has_spitter := false
	for wave in w3:
		for g in wave["groups"]:
			if g["type"] == "spitter":
				has_spitter = true
	check.call(has_spitter, "content: spitters appear from night 3")

	var w1 := WaveRunner.build_waves(1)
	for wave in w1:
		for g in wave["groups"]:
			check.call(g["type"] != "splitter", "content: splitters wait until night 4")

	# A lantern buffs a tower it covers.
	var game := Game.new()
	game.start_run()
	var arrow_pad := GameWorld.Pad.new(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	var lantern_pad := GameWorld.Pad.new(WorldLayout.PADS[6].x, WorldLayout.PADS[6].y)
	game.world.pads.append(arrow_pad)
	game.world.pads.append(lantern_pad)
	Towers.create(game, "arrow", arrow_pad)
	Towers.create(game, "lantern", lantern_pad)
	var arrow = arrow_pad.tower
	var buff := Towers.support_buff(game, arrow)
	check.call(buff > 0.0, "content: lantern buffs a nearby tower")
	var lantern = lantern_pad.tower
	check.call(Towers.support_buff(game, lantern) == 0.0, "content: lantern does not buff itself")
