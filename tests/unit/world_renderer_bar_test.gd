extends RefCounted
## Story 005 self-check: `HealthBars.build` returns the AC-9 geometry, emits no
## record for a broken or zero-health tower, and names the AC-13 colours.


## A game with no pads and no enemies. `Game.new` builds its own world, so the
## lane data an `Enemy` reads in its constructor is present.
static func _game() -> Game:
	var game := Game.new()
	game.world.pads = []
	game.enemies = []
	return game


## The tower on a pad at `(x, y)`, one point damaged so its bar shows.
static func _tower(game: Game, x: float, y: float) -> Tower:
	var tower := Tower.new("lantern", {"x": x, "y": y})
	tower.hp = tower.maxHp - 1.0
	game.world.pads = [{"tower": tower, "x": x, "y": y}]
	return tower


## The first record of `kind`, or an empty dictionary when there is none.
static func _record(records: Array, kind: String) -> Dictionary:
	for r in records:
		if r["kind"] == kind:
			return r
	return {}


static func run(check: Callable) -> void:
	_ac9_geometry(check)
	_ac9_box(check)
	_ac10_no_record(check)
	_ac13_colours(check)
	_ac13_mark(check)
	_ui4_fill_clamps(check)
	_ui8_null_game(check)


## AC-9: every record is in render pixels (simulation value times the render
## scale), with `x` the fill's left edge, `y` the fill's top edge and `w` the
## fill's width.
static func _ac9_geometry(check: Callable) -> void:
	var tower_game := _game()
	_tower(tower_game, 120.0, 200.0)
	var tower := _record(HealthBars.build(tower_game), "tower")
	check.call(tower.get("x") == 240.0 - 16.0 and tower.get("y") == 400.0 - 92.0
		and tower.get("w") == 32.0,
		"tower at (120, 200) fills at x 224, y 308, w 32: got %s" % [tower])

	var crawler_game := _game()
	var crawler := Enemy.new(crawler_game, "crawler", 0, 200.0, 190.0)
	crawler.hp = crawler.maxHp - 1.0
	crawler_game.enemies = [crawler]
	var enemy := _record(HealthBars.build(crawler_game), "enemy")
	check.call(enemy.get("x") == 400.0 - 16.0 and enemy.get("y") == 380.0 - 34.0
		and enemy.get("w") == 32.0,
		"crawler at (200, 190) fills at x 384, y 346, w 32: got %s" % [enemy])

	var boss_game := _game()
	boss_game.enemies = [Enemy.new(boss_game, "boss", 0, 240.0, 200.0)]
	var boss := _record(HealthBars.build(boss_game), "boss")
	check.call(boss.get("x") == 480.0 - 40.0 and boss.get("y") == 400.0 - 68.0
		and boss.get("w") == 80.0,
		"boss at (240, 200) fills at x 440, y 332, w 80: got %s" % [boss])

	var armored_game := _game()
	var armored := Enemy.new(armored_game, "armored", 0, 100.0, 100.0)
	armored.hp = armored.maxHp + 10.0
	armored_game.enemies = [armored]
	var full := _record(HealthBars.build(armored_game), "enemy")
	check.call(full.get("pct") == 1.0,
		"an armored enemy above maxHp fills to exactly 1.0: got %s" % [full.get("pct")])


## AC-9: the bar box is a 4-pixel fill inside a 2-pixel border on every side.
static func _ac9_box(check: Callable) -> void:
	check.call(HealthBars.FILL_H == 4 and HealthBars.BORDER == 2,
		"the fill is 4 render pixels tall inside a 2-pixel border: got %d and %d"
			% [HealthBars.FILL_H, HealthBars.BORDER])


## AC-10: a broken tower and a tower with `maxHp <= 0` emit no record; a healthy
## armored enemy and a healthy boss each emit exactly one.
static func _ac10_no_record(check: Callable) -> void:
	var broken_game := _game()
	_tower(broken_game, 120.0, 200.0).broken = true
	check.call(HealthBars.build(broken_game).is_empty(),
		"a broken tower produces no record")

	var zero_game := _game()
	var zero := Tower.new("lantern", {"x": 120.0, "y": 200.0})
	zero.maxHp = 0.0
	# `hp` below `maxHp` would already skip on the damage test, so the record's
	# absence here is the `maxHp <= 0` guard alone.
	zero.hp = 0.0
	zero_game.world.pads = [{"tower": zero, "x": 120.0, "y": 200.0}]
	check.call(HealthBars.build(zero_game).is_empty(),
		"a tower with maxHp 0 produces no record")

	var full_tower_game := _game()
	_tower(full_tower_game, 120.0, 200.0).hp = 999.0
	check.call(HealthBars.build(full_tower_game).is_empty(),
		"a tower above maxHp shows no bar")

	var dead_game := _game()
	var dead := Enemy.new(dead_game, "armored", 0, 100.0, 100.0)
	dead.dead = true
	dead_game.enemies = [dead]
	check.call(HealthBars.build(dead_game).is_empty(),
		"a dead enemy produces no record")

	var armored_game := _game()
	armored_game.enemies = [Enemy.new(armored_game, "armored", 0, 100.0, 100.0)]
	check.call(HealthBars.build(armored_game).size() == 1,
		"a healthy armored enemy produces one record")

	var boss_game := _game()
	boss_game.enemies = [Enemy.new(boss_game, "boss", 0, 100.0, 100.0)]
	check.call(HealthBars.build(boss_game).size() == 1,
		"a healthy boss produces one record")


## AC-13: a tower records cream on ink and neither green4 nor red; an enemy
## records eye; the boss records red. `Palette.C` has no `green` key, so the
## green family is asserted through `green4`, the value the old bar used.
static func _ac13_colours(check: Callable) -> void:
	var game := _game()
	_tower(game, 120.0, 200.0)
	var crawler := Enemy.new(game, "crawler", 0, 200.0, 190.0)
	crawler.hp = crawler.maxHp - 1.0
	game.enemies = [crawler, Enemy.new(game, "boss", 0, 240.0, 200.0)]
	var records := HealthBars.build(game)
	var tower := _record(records, "tower")
	var enemy := _record(records, "enemy")
	var boss := _record(records, "boss")

	check.call(tower.get("color") == Palette.C["cream"],
		"a tower bar records cream: got %s" % [tower.get("color")])
	check.call(tower.get("color") != Palette.C["green4"] and tower.get("color") != Palette.C["red"],
		"a tower bar records neither green4 nor red")
	check.call(enemy.get("color") == Palette.C["eye"],
		"an enemy bar records eye: got %s" % [enemy.get("color")])
	check.call(boss.get("color") == Palette.C["red"],
		"a boss bar records red: got %s" % [boss.get("color")])


## UI-4: the fill width is clamped to the bar, and a nearly empty bar rounds
## down to no fill rather than past the border.
static func _ui4_fill_clamps(check: Callable) -> void:
	check.call(HealthBars.fill_width(32.0, 1.0) == 32.0,
		"a full bar fills its whole width")
	check.call(HealthBars.fill_width(32.0, 0.001) == 0.0,
		"a nearly empty bar rounds to a zero-width fill")
	check.call(HealthBars.fill_width(32.0, 0.0) == 0.0
		and HealthBars.fill_width(32.0, -1.0) == 0.0,
		"the fill width is never negative")


## AC-13: the 40% mark is 2 render pixels wide at `left + roundf(0.4 · w)`. A
## still cannot confirm the width, so it is asserted here.
static func _ac13_mark(check: Callable) -> void:
	check.call(HealthBars.MARK_W == 2.0,
		"the 40% mark is 2 render pixels wide: got %s" % [HealthBars.MARK_W])
	check.call(HealthBars.mark_left(224.0, 32.0) == 237.0,
		"the mark starts 13 pixels into a 32-wide tower fill: got %s"
			% [HealthBars.mark_left(224.0, 32.0)])
	check.call(HealthBars.mark_left(440.0, 80.0) == 472.0,
		"the mark starts 32 pixels into an 80-wide boss fill: got %s"
			% [HealthBars.mark_left(440.0, 80.0)])


## UI-8: a null game emits no record, so the node draws nothing before the scene
## hands it one.
static func _ui8_null_game(check: Callable) -> void:
	check.call(HealthBars.build(null).is_empty(),
		"a null game produces no record")
