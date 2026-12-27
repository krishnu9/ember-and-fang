extends RefCounted
## The lantern rules: what light allows, what orders do, and what a save keeps.

const TMP := "user://lantern_test.json"


static func run(check: Callable) -> void:
	var real := LanternSave.path
	LanternSave.path = TMP
	_test_light_gates_towers(check)
	_test_orders(check)
	_test_webs(check)
	_test_spit(check)
	_test_widow_wound(check)
	_test_snapshot(check)
	_test_bad_save(check)
	_test_data(check)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	LanternSave.path = real


## A night with no wave coming, so only what the test spawns is on the field.
static func _quiet_night() -> LanternGame:
	var g := LanternGame.new()
	g.start()
	g.state = "night"
	g.gap = 9999.0
	return g


static func _step(g: LanternGame, seconds: float) -> void:
	for i in int(seconds / 0.05):
		g.update(0.05)


static func _test_light_gates_towers(check: Callable) -> void:
	var g := _quiet_night()
	g.embers = 500
	g.build(1, "arrow")
	var f := g.spawn("armored", 0, 330.0)
	f.speed = 0.0
	_step(g, 3.0)
	check.call(is_equal_approx(f.hp, f.max_hp), "an arrow tower ignores a spider in the dark")
	g.build(0, "lantern")
	_step(g, 3.0)
	check.call(f.lit and f.hp < f.max_hp, "a lamp post lets the arrow tower shoot it")


static func _test_orders(check: Callable) -> void:
	var g := _quiet_night()
	g.send(Vector2(300, 300))
	_step(g, 4.0)
	check.call(g.pip.pos.distance_to(Vector2(300, 300)) < 5.0, "Pip runs to the clicked ground")
	var f := g.spawn("crawler", 1, 60.0)
	g.sic(f)
	_step(g, 8.0)
	check.call(f.dead and g.marked == null, "Pip hunts down the clicked spider")
	var held := g.spawn("crawler", 0, 600.0)
	g.send(held.pos)
	g.pip.pos = held.pos
	var before := held.along
	check.call(g.bark() and not g.bark(), "a bark has to recharge")
	_step(g, 0.3)
	check.call(held.along < before, "a bark shoves spiders back down the path")


static func _test_webs(check: Callable) -> void:
	var g := _quiet_night()
	g.build(4, "arrow")
	g.posts[0].web = 9.0
	_step(g, 0.2)
	check.call(g.posts[0].web > 0.0, "a web stays while Pip is away")
	g.send(g.posts[0].pos)
	_step(g, 4.0)
	check.call(g.posts[0].web == 0.0, "Pip tears a webbed tower free")


## A spitter in range of Pip, both far from the camp fire that would heal him.
static func _spitter_aiming(g: LanternGame) -> LanternGame.Foe:
	var f := g.spawn("spitter", 0, 600.0)
	g.pip.pos = f.pos + Vector2(120, 0)
	g.send(g.pip.pos)
	f.spit_cd = 0.0
	_step(g, 0.1)
	return f


static func _test_spit(check: Callable) -> void:
	var g := _quiet_night()
	var f := _spitter_aiming(g)
	check.call(f.windup > 0.0 and g.shots.is_empty(), "a spitter rears back before it spits")
	_step(g, 2.0)
	check.call(g.pip.hp < g.pip.max_hp, "venom hurts Pip if he stays put")
	g = _quiet_night()
	f = _spitter_aiming(g)
	_step(g, 1.0)
	check.call(g.shots.size() == 1, "the venom is in the air after the wind-up")
	g.send(g.pip.pos + Vector2(80, 0))
	_step(g, 1.0)
	check.call(g.shots.is_empty() and g.pip.hp == g.pip.max_hp, "Pip dodges by leaving the ring")
	g = _quiet_night()
	f = _spitter_aiming(g)
	g.bark()
	_step(g, 0.5)
	check.call(f.windup == 0.0 and g.shots.is_empty(), "a bark breaks a spitter's aim")


static func _test_widow_wound(check: Callable) -> void:
	var g := _quiet_night()
	var w := g.spawn("boss", 0, 200.0)
	var calm := g.foe_speed(w)
	g.hit(w, w.max_hp * 0.6)
	check.call(w.wounded and g.foe_speed(w) > calm, "the wounded Widow really is faster")


static func _test_snapshot(check: Callable) -> void:
	var g := LanternGame.new()
	g.start()
	g.embers = 500
	g.build(3, "brazier")
	g.upgrade(g.posts[0])
	g.night = 2
	g.hearts = 6
	g.perks.append("wick")
	LanternSave.put("muted", true)
	LanternSave.put("run", g.snapshot())
	var back := LanternGame.new()
	back.restore(LanternSave.run())
	check.call(back.state == "day" and back.night == 2 and back.hearts == 6, "a run comes back on its day")
	check.call(back.embers == g.embers and back.perks == g.perks, "embers and perks come back")
	check.call(back.posts.size() == 1 and back.posts[0].level == 2 and back.posts[0].spent == g.posts[0].spent,
		"towers come back at their level")
	check.call(bool(LanternSave.read()["muted"]), "saving a run keeps the sound setting")
	LanternSave.record_best(3)
	LanternSave.record_best(1)
	check.call(LanternSave.best() == 3, "the best night never goes down")


static func _test_bad_save(check: Callable) -> void:
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string("[1, 2]")
	f.close()
	check.call(LanternSave.run().is_empty(), "a file of the wrong shape is no run")
	var g := LanternGame.new()
	g.restore({"night": 99, "hearts": 0, "posts": [{"spot": 77, "type": "arrow"}, {"spot": 1, "type": "moat"}]})
	check.call(g.night == g.data["nights"].size() - 1 and g.hearts == 1 and g.posts.is_empty(),
		"a damaged run is clamped to something playable")


static func _test_data(check: Callable) -> void:
	var g := LanternGame.new()
	var nights: Array = g.data["nights"]
	check.call(g.data["night_hp"].size() == nights.size(), "every night has a health scale")
	check.call(g.data["perks"].size() >= nights.size() - 1, "there is a perk to offer every dawn")
	var known := true
	for night in nights:
		for wave in night:
			for group in wave:
				known = known and g.data["enemies"].has(group["type"]) and int(group["lane"]) in [0, 1]
	check.call(known, "every wave uses known spiders and lanes")
