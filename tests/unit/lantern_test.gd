extends RefCounted
## The lantern rules: what light allows, what orders do, and what a save keeps.

const TMP := "user://lantern_test.json"


static func run(check: Callable) -> void:
	var real := LanternSave.path
	LanternSave.path = TMP
	_test_light_gates_towers(check)
	_test_tower_pictures(check)
	_test_unlocks(check)
	_test_mirror(check)
	_test_owl(check)
	_test_catapult(check)
	_test_bell(check)
	_test_orders(check)
	_test_webs(check)
	_test_spit(check)
	_test_snuffer(check)
	_test_widow_wound(check)
	_test_snapshot(check)
	_test_bad_save(check)
	_test_data(check)
	_test_long_night(check)
	_test_long_save(check)
	_test_long_waves(check)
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


static func _test_tower_pictures(check: Callable) -> void:
	var g := _quiet_night()
	for type in g.data["towers"]:
		var p := LanternGame.Post.new()
		p.type = type
		var gives_light: bool = g.data["towers"][type].has("light")
		var shoots: bool = g.data["towers"][type].has("rate") or g.data["towers"][type].has("every")
		for level in [1, 2, 3]:
			p.level = level
			var names := {}
			for i in 4:
				names[LanternArt.tower_frame(p, i * 0.26)] = true
				names[LanternArt.tower_frame(p, i * 0.13)] = true
			if shoots:
				for i in 3:
					p.since_shot = LanternArt.SHOT_FRAME * (i + 0.5)
					names[LanternArt.tower_frame(p, 0.0)] = true
				p.since_shot = 9.0
			if gives_light:
				p.smother = 1.0
				check.call(LanternArt.tower_frame(p, 0.0).ends_with("cold"), "a smothered %s looks cold" % type)
				names[LanternArt.tower_frame(p, 0.0)] = true
				p.smother = 0.0
			if type == "mirror":
				p.beaming = true
				names[LanternArt.tower_frame(p, 0.0)] = true
				p.beaming = false
			for name in names:
				check.call(ResourceLoader.exists(LanternArt.DIR + name + ".png"), "picture exists: " + name)


## Puts up a tower whatever the night, at `level`.
static func _put(g: LanternGame, spot: int, type: String, level := 1) -> LanternGame.Post:
	g.embers = 9999
	var night := g.night
	g.night = 4
	g.build(spot, type)
	g.night = night
	var p := g.post_at(spot)
	p.level = level
	return p


static func _test_unlocks(check: Callable) -> void:
	var g := _quiet_night()
	g.embers = 9999
	check.call(not g.build(0, "mirror") and g.embers == 9999, "a mirror cannot be built on night 1")
	g.night = 1
	check.call(g.build(0, "mirror"), "a mirror can be built from night 2")
	check.call(not g.unlocked("owl"), "the owl comes a night later")
	check.call(g.arrival(0) == "" and g.arrival(1) == "mirror" and g.arrival(3) == "bell" and g.arrival(4) == "catapult", "each night brings its defense")
	g.start(true)
	check.call(not g.unlocked("mirror"), "a Long Night starts with four defenses")
	g.watch = 4
	check.call(g.data["towers"].keys().all(g.unlocked), "the fourth camp has them all")


static func _test_mirror(check: Callable) -> void:
	var g := _quiet_night()
	var p := _put(g, 3, "mirror")
	var along := LanternMap.curve(0).get_closest_offset(p.pos)
	var f := g.spawn("armored", 0, along)
	f.speed = 0.0
	g.pip.pos = Vector2(700, 480)
	g.pip.post = g.pip.pos
	_step(g, 1.0)
	check.call(g.beams.is_empty() and not f.lit, "a mirror without Pip's light is dark")
	g.pip.pos = p.pos + Vector2(-90, -20)
	g.pip.post = g.pip.pos
	f.pos = p.pos + Vector2(110, 60)
	g._update_mirrors(5.0)
	check.call(g.beams.size() == 1 and g.is_lit(f.pos), "with Pip beside it, it lights a spider he does not reach")
	check.call(LanternMap.ground_dist(f.pos, g.pip.pos) > g.pip_light(), "that spider really is out of Pip's light")
	check.call(not g.is_lit(p.pos - (f.pos - p.pos) * 1.4), "the beam goes one way only")
	p.web = 5.0
	g._update_mirrors(0.05)
	check.call(g.beams.is_empty(), "a webbed mirror throws nothing")


static func _test_owl(check: Callable) -> void:
	var g := _quiet_night()
	g.pip.pos = Vector2(800, 380)
	g.pip.post = g.pip.pos
	var p := _put(g, 0, "owl")
	for i in 3:
		g.spawn("armored", 0, 120.0 + i * 20.0).speed = 0.0
	_step(g, 0.2)
	var seen := func() -> int: return g.foes.filter(func(f): return f.watched and f.lit).size()
	check.call(seen.call() == 1, "one owl shows one spider to the towers")
	var first: LanternGame.Foe = g.foes.filter(func(f): return f.watched)[0]
	g.spawn("armored", 0, 200.0).speed = 0.0
	_step(g, 0.2)
	check.call(first.watched, "it stays on its spider when another gets ahead")
	p.level = 3
	_step(g, 0.2)
	check.call(seen.call() == 3, "three owls show three")
	p.web = 5.0
	_step(g, 0.2)
	check.call(seen.call() == 0, "webbed owls show none")


static func _test_catapult(check: Callable) -> void:
	var g := _quiet_night()
	g.pip.pos = Vector2(800, 380)
	g.pip.post = g.pip.pos
	_put(g, 0, "catapult")
	var f := g.spawn("armored", 0, 160.0)
	f.speed = 0.0
	var hp := f.hp
	_step(g, 3.0)
	check.call(f.hp == hp, "a catapult leaves dark spiders alone")
	g.sic(f)
	g.pip.ko = 99.0
	_step(g, 2.0)
	check.call(f.hp < hp, "it throws at Pip's prey in the dark")
	check.call(f.armor < float(g.data["enemies"]["armored"]["armor"]), "a stone takes armour off")
	_step(g, 20.0)
	check.call(f.armor >= 0.0, "armour never goes below nothing")


static func _test_bell(check: Callable) -> void:
	var g := _quiet_night()
	g.pip.pos = Vector2(60, 480)
	g.pip.post = g.pip.pos
	var b := _put(g, 6, "bell")
	var near := _put(g, 7, "arrow")
	var far := _put(g, 0, "arrow")
	near.web = 9.0
	far.web = 9.0
	_step(g, 0.6)
	check.call(near.web <= 0.0 and far.web > 0.0, "a bell frees webbed neighbours only")
	near.web = 9.0
	_step(g, 2.0)
	check.call(near.web > 0.0, "it needs time before it rings again")
	var lamp := _put(g, 4, "lantern")
	b.cooldown = 99.0
	near.web = 0.0
	var f := g.spawn("snuffer", 1, 200.0)
	f.hp = 9999.0
	f.max_hp = 9999.0
	check.call(_until(g, func(): return f.clinging), "a snuffer takes the lamp by the bell")
	b.pos = lamp.pos + Vector2(60, 0)
	b.cooldown = 0.0
	_step(g, 0.1)
	check.call(not f.clinging, "the bell throws it off")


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


## A snuffer passing a lamp post, with Pip out of the way.
static func _snuffer_by_lamp(g: LanternGame) -> LanternGame.Foe:
	g.embers = 500
	g.build(1, "lantern")
	return g.spawn("snuffer", 0, 200.0)


static func _until(g: LanternGame, done: Callable, limit := 15.0) -> bool:
	while limit > 0.0 and not done.call():
		g.update(0.05)
		limit -= 0.05
	return done.call()


static func _test_snuffer(check: Callable) -> void:
	var g := _quiet_night()
	var f := _snuffer_by_lamp(g)
	var lamp: LanternGame.Post = g.posts[0]
	var full := g.post_light(lamp)
	check.call(_until(g, func(): return lamp.smother >= 1.0), "a snuffer leaves the path and smothers a lamp")
	check.call(g.post_light(lamp) == 0.0 and not g.is_lit(lamp.pos + Vector2(40, 0)), "a smothered lamp lights nothing")
	g.pip.pos = lamp.pos + Vector2(100, 0)
	g.pip.post = g.pip.pos
	check.call(g.bark() and not f.clinging, "a bark shakes a snuffer off")
	_step(g, 0.8)
	check.call(is_equal_approx(g.post_light(lamp), full), "the lamp burns again once it is let go")
	g = _quiet_night()
	f = _snuffer_by_lamp(g)
	lamp = g.posts[0]
	_until(g, func(): return f.clinging)
	g.sic(f)
	check.call(_until(g, func(): return not f.clinging, 6.0) and not lamp.out, "Pip bites a snuffer off a lamp")
	g = _quiet_night()
	f = _snuffer_by_lamp(g)
	lamp = g.posts[0]
	check.call(_until(g, func(): return lamp.out, 30.0), "left alone, it puts the lamp out")
	_until(g, func(): return not f.astray)
	check.call(not f.astray and f.prey == null, "then it walks back to the path")
	g.send(lamp.pos)
	check.call(_until(g, func(): return not lamp.out) and _until(g, func(): return g.post_light(lamp) == full, 2.0),
		"Pip relights a lamp by passing it")
	g = _quiet_night()
	f = _snuffer_by_lamp(g)
	_until(g, func(): return f.clinging)
	g.sell(g.posts[0])
	_step(g, 0.2)
	check.call(not f.clinging and f.prey == null, "selling the lamp under a snuffer drops it")
	var first: Array = g.data["nights"][3][0]
	check.call(first[0]["type"] == "snuffer" and first[0]["count"] == 1 and float(first[1]["delay"]) >= 6.0,
		"the first snuffer comes alone")
	var looks := {}
	for kind in g.data["enemies"]:
		looks[str(LanternArt.EYES.get(kind, kind))] = true
		check.call(LanternArt.EYES.has(kind), "%s has eyes in the dark" % kind)
	check.call(looks.size() == g.data["enemies"].size(), "no two spiders have the same eyes")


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


## Clears the wave being fought by killing everything as soon as it appears.
static func _clear_wave(g: LanternGame) -> void:
	var target := g.cleared + 1
	for i in 4000:
		g.gap = 0.0
		g.update(0.05)
		for f in g.foes:
			g.hit(f, 1e9)
		if g.cleared >= target or g.state != "night":
			return


static func _at_camp(seed_value: int, hearts: int) -> LanternGame:
	var g := LanternGame.new()
	g.start(true)
	g.run_seed = seed_value
	g.hearts = hearts
	g.begin_night()
	for i in g.wave_count():
		_clear_wave(g)
	return g


static func _test_long_night(check: Callable) -> void:
	var g := _at_camp(7, 6)
	check.call(g.state == "camp" and g.cleared == 5 and g.watch == 1, "camp comes after the fifth wave")
	check.call(g.hearts == 6 and g.drops.is_empty(), "camp picks up the embers but does not mend the tent")
	check.call(g.dark > 0.9, "camp stays dark")
	var before := [g.embers, g.hearts]
	_step(g, 30.0)
	check.call(g.state == "camp" and [g.embers, g.hearts] == before, "waiting at camp gives nothing")
	check.call(g.build(1, "lantern"), "towers can be built at camp")
	check.call(g.offer.size() == 3 and g.offer.has("mend"), "a hurt tent can be offered mending")
	g.pick_gift("mend")
	check.call(g.hearts == 10 and g.offer.is_empty(), "one gift is taken and the rest are gone")
	g.pick_gift("supplies")
	check.call(g.offer.is_empty() and g.embers == before[0] - 35, "a second gift is refused")
	g.begin_night()
	_clear_wave(g)
	check.call(g.state == "night" and g.cleared == 6 and g.long_wave() == 6, "the count goes on after camp")
	g.hearts = 1
	g.gap = 0.0
	_step(g, 1.0)
	g.spawn("crawler", 0, 1e5)
	_step(g, 0.1)
	check.call(g.state == "lost" and g.cleared == 6, "a lost wave is not counted")


static func _test_long_save(check: Callable) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	var g := _at_camp(11, 8)
	var campaign := LanternGame.new()
	campaign.start()
	LanternSave.put("run", campaign.snapshot())
	LanternSave.put("long_run", g.snapshot())
	var back := LanternGame.new()
	back.restore(LanternSave.run(true))
	check.call(back.state == "camp" and back.long_night and back.cleared == 5 and back.embers == g.embers,
		"a Long Night comes back at its camp")
	check.call(back.offer == g.offer and back.next_wave() == g.next_wave(), "a reload cannot re-roll gifts or waves")
	back.pick_gift(back.offer[0])
	back.restore(back.snapshot())
	check.call(back.offer.is_empty(), "a gift already taken stays taken")
	LanternSave.put("long_run", {})
	check.call(LanternSave.run(true).is_empty() and not LanternSave.run().is_empty(), "each mode has its own run")
	LanternSave.record_best(12, true)
	check.call(LanternSave.best(true) == 12 and LanternSave.best() == 0, "each mode has its own record")
	g.restore({"night": 1})
	check.call(not g.long_night and g.state == "day" and g.wave_count() == 3, "five nights play as before after a Long Night")


static func _test_long_waves(check: Callable) -> void:
	var g := LanternGame.new()
	g.start(true)
	g.run_seed = 3
	var cfg: Dictionary = g.data["long_night"]
	var good := true
	var lanes := {}
	for n in range(1, 61):
		var boss := false
		for group in g._compose(n):
			good = good and g.data["enemies"].has(group["type"]) and int(group["lane"]) in [0, 1] and int(group["count"]) >= 1
			boss = boss or group["type"] == "boss"
			lanes[int(group["lane"])] = true
		good = good and boss == (n % 10 == 0)
	check.call(good, "sixty waves use known spiders, with the Widow on every tenth")
	check.call(lanes.size() == 2, "both paths are used")
	var last := 0.0
	var rises := true
	for n in range(1, 101):
		rises = rises and Endless.hp_mul(n, cfg) > last
		last = Endless.hp_mul(n, cfg)
	check.call(rises, "spiders get tougher every wave")
	g._make_camp()
	g.hearts = 10
	g.perks.assign(g.data["perks"].keys())
	check.call(g._gifts() == (["supplies"] as Array[String]), "there is always a gift when Pip knows every trick")
