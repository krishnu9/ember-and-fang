class_name Enemies
extends RefCounted
## Spider spawning, steering, attacks and damage (enemies.js).


static func create(game, type: String, lane_index: int, x: float = NAN, y: float = NAN) -> Enemy:
	return Enemy.new(game, type, lane_index, x, y)


## Spiders still standing, for the endless crowd limits.
static func live_count(game) -> int:
	var n := 0
	for e in game.enemies:
		if not e.dead:
			n += 1
	return n


static func spawn(game, type: String, gate_index: int) -> Enemy:
	var gate: Dictionary = game.world.gates[gate_index % game.world.gates.size()]
	var lane: Array = game.world.lanes[gate["lane"]]
	var jitter := (randf() - 0.5) * 10.0
	var lane_start: Vector2 = lane[0]
	var x := lane_start.x
	if lane_start.x < 20.0:
		x += 6.0
	elif lane_start.x > 460.0:
		x -= 6.0
	else:
		x += jitter
	var y := lane_start.y
	if lane_start.y < 20.0:
		y += 6.0
	elif lane_start.y > 250.0:
		y -= 6.0
	else:
		y += jitter
	var e := create(game, type, gate["lane"], x, y)
	game.enemies.append(e)
	PlayLog.event("enemy_spawn", {"type": type, "gate": gate_index})
	Particles.spawn_particles(game, x, y, 7, {
		"colors": [Palette.C["green3"], Palette.C["brown2"], Palette.C["dirt3"]],
		"speed": 30,
		"gravity": -20,
		"life": 0.6,
		"type": "dust",
	})
	if type == "boss":
		game.toast("THE WIDOW EMERGES FROM THE DEEP WOODS", Palette.C["eye"], 4.0)
		Audio.sfx("boss")
		game.shake = maxf(game.shake, 6.0)
	return e


static func _attack_dog(game, e: Enemy, dog) -> void:
	dog.hurt(game, e.dmg, e.x, e.y, e)
	Particles.spawn_particles(game, dog.x, dog.y - 6.0, 5, {
		"colors": [Palette.C["red"], Palette.C["cream"], Palette.C["web"]],
		"speed": 50,
		"gravity": 100,
		"life": 0.35,
	})
	e.attackCd = 1.05
	game.shake = maxf(game.shake, 2.2)


static func _attack_tower(game, e: Enemy, tower: Tower) -> void:
	tower.hp -= e.dmg
	tower.flash = 0.18
	e.attackCd = 1.1
	Particles.spawn_particles(game, tower.x + (randf() - 0.5) * 10.0, tower.y - 8.0, 6, {
		"colors": [Palette.C["brown2"], Palette.C["stone2"], Palette.C["cream3"]],
		"speed": 45,
		"gravity": 120,
		"life": 0.4,
	})
	game.shake = maxf(game.shake, 2.0)
	Audio.sfx("biteHit")
	if tower.hp <= 0.0:
		tower.hp = 0.0
		tower.broken = true
		Particles.spawn_particles(game, tower.x, tower.y - 8.0, 20, {
			"colors": [Palette.C["brown2"], Palette.C["brown3"], Palette.C["stone2"], Palette.C["orange"]],
			"speed": 80,
			"gravity": 140,
			"life": 0.8,
			"size": 2,
		})
		Particles.spawn_ring(game, tower.x, tower.y, Palette.C["orange"], 26, 90, 0.5)
		game.toast("A DEFENSE IS BROKEN — REPAIR IT (E)", Palette.C["eye"], 3.0)
		Audio.sfx("explode")
		game.shake = maxf(game.shake, 5.0)


static func _attack_tent(game, e: Enemy) -> void:
	game.damage_tent(e.dmg * 0.9)
	e.attackCd = 1.15
	var tent = game.world.tent
	Particles.spawn_particles(game, tent.x + (randf() - 0.5) * 26.0, tent.y - 12.0, 6, {
		"colors": [Palette.C["cream3"], Palette.C["brown2"], Palette.C["red2"]],
		"speed": 45,
		"gravity": 110,
		"life": 0.45,
	})
	Audio.sfx("biteHit")
	game.shake = maxf(game.shake, 2.4)


static func _nearest_tower(game, e: Enemy):
	var best = null
	var best_d := INF
	for pad in game.world.pads:
		if pad.tower == null or pad.tower.broken:
			continue
		var d := Util.dist(e.x, e.y, pad.tower.x, pad.tower.y)
		if d < 18.0 + e.r and d < best_d:
			best = pad.tower
			best_d = d
	return best


## The Widow fights in two phases. Below `enrage_at` she screams once, calls a
## denser brood on a shorter timer, and starts throwing a telegraphed web.
## Values live in `data/difficulty.json` under `boss`.
static func _update_boss(game, e: Enemy, dt: float) -> void:
	var cfg: Dictionary = GameData.boss_config()
	e.specialCd -= dt
	if e.specialCd <= 0.0:
		var count: int = int(cfg.get("phase2_summons", 3)) if e.enraged else int(cfg.get("phase1_summons", 2))
		e.specialCd = float(cfg.get("phase2_interval", 5.0)) if e.enraged else float(cfg.get("phase1_interval", 8.0))
		game.toast("THE WIDOW CALLS HER BROOD!", Palette.C["purple4"], 2.2)
		PlayLog.event("boss_summon", {"count": count, "hp": roundi(e.hp)})
		Audio.sfx("boss")
		for _i in range(count):
			if game.mode == "endless" and live_count(game) >= int(GameData.endless().get("summon_cap", 50)):
				break
			var minion := create(game, "crawler", e.laneIndex,
				e.x + (randf() - 0.5) * 20.0, e.y + (randf() - 0.5) * 20.0)
			minion.spawnGrace = 0.4
			minion.hp *= 0.8
			minion.maxHp *= 0.8
			game.enemies.append(minion)
			Particles.spawn_particles(game, minion.x, minion.y, 6, {
				"colors": [Palette.C["purple3"], Palette.C["purple4"], Palette.C["web"]],
				"speed": 40,
				"gravity": -30,
				"life": 0.5,
			})


## Enrage is checked every frame, not only while she is standing still: the
## phase must turn the instant her health crosses the line, wherever she is.
static func _check_boss_enrage(game, e: Enemy) -> void:
	if e.enraged:
		return
	var cfg: Dictionary = GameData.boss_config()
	if e.hp > e.maxHp * float(cfg.get("enrage_at", 0.5)):
		return
	e.enraged = true
	PlayLog.event("boss_enrage", {"hp": roundi(e.hp), "of": roundi(e.maxHp)})
	e.dmg *= 1.2
	e.specialCd = 0.8
	e.web_cd = minf(e.web_cd, 1.2)
	game.show_banner("THE WIDOW SCREAMS", "HER BROOD ANSWERS", 2.6)
	game.toast("SHE IS WOUNDED — AND FASTER", Palette.C["eye"], 3.0)
	game.shake = maxf(game.shake, 9.0)
	Audio.sfx("boss")
	Particles.spawn_ring(game, e.x, e.y, Palette.C["purple3"], 42, 110, 0.6)


## Web is the phase-two pressure: a stationary boss that only summons is a fixed
## damage check. Tying Sir Pip's feet makes the brood catch him. The windup lives
## outside the movement branch so a frozen boss cannot park a telegraph forever.
static func _update_boss_web(game, e: Enemy, dog, dog_dist: float, dt: float) -> void:
	var cfg: Dictionary = GameData.boss_config()
	e.web_cd = maxf(0.0, e.web_cd - dt)
	if e.web_windup > 0.0:
		e.web_windup = maxf(0.0, e.web_windup - dt)
		if e.web_windup == 0.0:
			_web_lands(game, e, dog, cfg)
		return
	if e.enraged and e.web_cd == 0.0 and dog.alive and dog_dist <= float(cfg.get("web_range", 90.0)):
		e.web_cd = float(cfg.get("web_cooldown", 6.0))
		e.web_windup = 0.6
		e.web_x = dog.x
		e.web_y = dog.y
		game.toast("THE WIDOW SPINS A WEB!", Palette.C["web"], 1.6)
		Audio.sfx("boss")


static func _web_lands(game, e: Enemy, dog, cfg: Dictionary) -> void:
	Particles.spawn_ring(game, e.web_x, e.web_y, Palette.C["web"], 28, 44, 0.35)
	Audio.sfx("hurt")
	if not dog.alive or Util.dist(dog.x, dog.y, e.web_x, e.web_y) > 26.0:
		return
	dog.apply_web(float(cfg.get("web_slow", 0.55)), float(cfg.get("web_slow_time", 3.0)), game)
	game.toast("STICKY WEB — SIR PIP IS SLOWED", Palette.C["purple3"], 2.2)
	Particles.spawn_particles(game, dog.x, dog.y - 6.0, 10, {
		"colors": [Palette.C["web"], Palette.C["purple3"], Palette.C["purple4"]],
		"speed": 45,
		"gravity": 70,
		"life": 0.55,
	})


static func update(game, dt: float) -> void:
	var dog = game.dog
	var enemies: Array = game.enemies

	for e in enemies:
		if e.dead:
			continue
		e.flash = maxf(0.0, e.flash - dt)
		e.stun = maxf(0.0, e.stun - dt)
		var was_slowed: bool = e.slowTimer > 0.0
		e.slowTimer = maxf(0.0, e.slowTimer - dt)
		if was_slowed and e.slowTimer == 0.0:
			e.slowMul = 1.0
		e.burnTimer = maxf(0.0, e.burnTimer - dt)
		e.venomTimer = maxf(0.0, e.venomTimer - dt)
		e.attackCd = maxf(0.0, e.attackCd - dt)
		e.localCd = maxf(0.0, e.localCd - dt)
		e.spawnGrace = maxf(0.0, e.spawnGrace - dt)

		if e.burnTimer > 0.0:
			# Burn is a rate, not a hit: subtract the frame's share directly.
			# Going through damage() would let its one-point floor turn a 4 dps
			# burn into roughly 60 dps at 60 fps.
			e.hp -= e.burnDps * dt
			if e.hp <= 0.0:
				kill(game, e)
				continue
			if randf() < dt * 6.0:
				Particles.spawn_particles(game, e.x, e.y - 4.0, 1, {
					"colors": [Palette.C["orange"], Palette.C["ember"]],
					"speed": 12,
					"gravity": -40,
					"life": 0.35,
					"size": 1,
				})

		if e.venomTimer > 0.0:
			# Venom is a rate too; see the burn note above.
			e.hp -= e.venomDps * dt
			if e.hp <= 0.0:
				kill(game, e)
				continue
			if randf() < dt * 4.0:
				Particles.spawn_particles(game, e.x, e.y - 5.0, 1, {
					"colors": [Palette.C["green5"], Palette.C["purple4"]],
					"speed": 10,
					"gravity": -22,
					"life": 0.4,
					"size": 1,
				})

		if e.stun > 0.0:
			e.vx *= 0.9
			e.vy *= 0.9
			continue

		e.knockX *= pow(0.002, dt)
		e.knockY *= pow(0.002, dt)

		var dog_dist: float = Util.dist(e.x, e.y, dog.x, dog.y) if dog.alive else INF
		if e.type == "boss":
			_check_boss_enrage(game, e)
			_update_boss_web(game, e, dog, dog_dist, dt)
		var aggro_range := 72.0 if e.type == "boss" else 58.0
		var mode := "lane"
		var target_x := 0.0
		var target_y := 0.0
		var tower = null

		if dog.alive and dog_dist < aggro_range and e.spawnGrace <= 0.0:
			mode = "dog"
			target_x = dog.x
			target_y = dog.y - 4.0
		else:
			tower = _nearest_tower(game, e)
			if tower != null:
				mode = "tower"
				target_x = tower.x
				target_y = tower.y
			else:
				var lane: Array = game.world.lanes[e.laneIndex]
				if e.wpIndex >= lane.size():
					mode = "tent"
					target_x = game.world.tentAttackPoint.x
					target_y = game.world.tentAttackPoint.y
				else:
					var wp: Vector2 = lane[e.wpIndex]
					target_x = wp.x
					target_y = wp.y
					if Util.dist(e.x, e.y, wp.x, wp.y) < 9.0:
						e.wpIndex += 1

		var dx: float = target_x - e.x
		var dy: float = target_y - e.y
		var d := sqrt(dx * dx + dy * dy)
		if d == 0.0:
			d = 1.0
		var slow: float = e.slowMul if e.slowTimer > 0.0 else 1.0
		var ranged: bool = e.ranged_range > 0.0
		var attack_range: float = e.ranged_range if ranged else (e.r + 8.0 if mode == "dog" else (e.r + 9.0 if mode == "tower" else 18.0))

		var should_move: bool = d > attack_range or mode == "lane"
		if should_move:
			var speed: float = e.speed * slow
			var nx: float = (dx / d) * speed
			var ny: float = (dy / d) * speed

			# Soft separation so the swarm reads as individuals.
			var sx := 0.0
			var sy := 0.0
			for o in enemies:
				if o == e or o.dead:
					continue
				var dd := Util.dist(e.x, e.y, o.x, o.y)
				var minimum: float = e.r + o.r
				if dd > 0.01 and dd < minimum:
					sx += ((e.x - o.x) / dd) * (minimum - dd) * 0.7
					sy += ((e.y - o.y) / dd) * (minimum - dd) * 0.7
			var vx: float = nx + sx * 8.0 + e.knockX
			var vy: float = ny + sy * 8.0 + e.knockY
			e.x = clampf(e.x + vx * dt, 4.0, 476.0)
			e.y = clampf(e.y + vy * dt, 4.0, 266.0)
			e.vx = vx
			e.vy = vy
			if not e.atTent and mode != "lane":
				e.atTent = true
		else:
			e.vx *= 0.8
			e.vy *= 0.8
			if e.attackCd <= 0.0:
				if ranged and d <= e.ranged_range and mode != "lane":
					if mode == "dog":
						_attack_dog(game, e, dog)
					elif mode == "tower" and tower != null:
						_attack_tower(game, e, tower)
					elif mode == "tent":
						_attack_tent(game, e)
					e.attackCd = e.ranged_cd
				elif mode == "dog":
					if dog_dist <= e.r + 12.0:
						_attack_dog(game, e, dog)
				elif mode == "tower" and tower != null:
					if Util.dist(e.x, e.y, tower.x, tower.y) <= e.r + 14.0:
						_attack_tower(game, e, tower)
				elif mode == "tent":
					if Util.dist(e.x, e.y, game.world.tentAttackPoint.x, game.world.tentAttackPoint.y) <= 22.0:
						_attack_tent(game, e)
			if e.type == "boss":
				_update_boss(game, e, dt)

	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].dead:
			enemies.remove_at(i)


## Apply damage and return what actually landed. Callers that only want the hit
## can ignore the result; lifesteal and reflection use it.
static func damage(game, e: Enemy, amount: float, opts: Dictionary = {}) -> float:
	if e.dead:
		return 0.0
	var armor: float = 0.0 if opts.get("ignoreArmor", false) else e.armor
	var dmg: float = maxf(1.0, amount - armor)
	e.hp -= dmg
	e.flash = 0.14
	if opts.has("stun"):
		e.stun = maxf(e.stun, opts["stun"])
	if opts.has("knock"):
		var a: float = opts["angle"] if opts.has("angle") else atan2(e.y - game.dog.y, e.x - game.dog.x)
		var k: float = opts["knock"] / (3.5 if e.type == "boss" else 1.0)
		e.knockX += cos(a) * k
		e.knockY += sin(a) * k
		e.x += cos(a) * 1.5
		e.y += sin(a) * 1.5
	if not opts.get("silent", false):
		if opts.get("crit", false) or e.type == "boss":
			var suffix := "!" if opts.get("crit", false) else ""
			Particles.spawn_text(game, "%d%s" % [roundi(dmg), suffix], e.x, e.y - 20.0,
				opts.get("color", Palette.C["cream"]), {"scale": 1})
		if randf() < 0.45:
			Particles.spawn_particles(game, e.x, e.y - 5.0, 1, {
				"colors": [Palette.C["web"], Palette.C["purple4"]],
				"speed": 20,
				"gravity": 90,
				"life": 0.3,
				"size": 1,
			})
	if e.hp <= 0.0:
		kill(game, e)
	return dmg


static func kill(game, e: Enemy) -> void:
	if e.dead:
		return
	e.dead = true
	if e.split_type != "" and e.split_count > 0 and GameData.enemies.has(e.split_type):
		for _i in range(e.split_count):
			var minion := create(game, e.split_type, e.laneIndex,
				e.x + (randf() - 0.5) * 12.0, e.y + (randf() - 0.5) * 12.0)
			minion.spawnGrace = 0.4
			minion.hp *= 0.8
			minion.maxHp *= 0.8
			game.enemies.append(minion)
	game.stats["kills"] += 1
	var by_type: Dictionary = game.stats["byType"]
	by_type[e.type] = by_type.get(e.type, 0) + 1
	PlayLog.event("enemy_kill", {"type": e.type, "hp_left": roundi(game.dog.hp)})

	# Widow's Brood: the brood sometimes leaves a morsel worth swallowing at once.
	if FangMarks.stacks(game.marks, "widows_brood") > 0 \
			and randf() < float(FangMarks.param("widows_brood", "chance", 0.2)):
		var heal: float = float(FangMarks.param("widows_brood", "heal", 8.0))
		if game.dog.alive:
			game.dog.hp = minf(game.dog.effective_max_hp(game), game.dog.hp + heal)
			Particles.spawn_text(game, "+%d" % roundi(heal), game.dog.x, game.dog.y - 24.0,
				Palette.C["green5"], {"scale": 1})
			Particles.spawn_particles(game, e.x, e.y - 4.0, 6, {
				"colors": [Palette.C["green5"], Palette.C["gold"], Palette.C["cream"]],
				"speed": 45,
				"gravity": -25,
				"life": 0.5,
			})
	Particles.spawn_particles(game, e.x, e.y - 4.0, 30 if e.type == "boss" else 9, {
		"colors": [Palette.C["purple3"], Palette.C["purple2"], Palette.C["web"], Palette.C["cream2"]],
		"speed": 110.0 if e.type == "boss" else 60.0,
		"gravity": 130,
		"life": 0.65,
		"size": 2.0 if e.type == "boss" else 1.0,
	})
	Particles.spawn_ring(game, e.x, e.y,
		Palette.C["red"] if e.type == "boss" else Palette.C["purple4"],
		34.0 if e.type == "boss" else 12.0, 70, 0.3)
	Audio.sfx("biteHit")

	if e.type == "boss":
		# Her death opens one of her signatures for this dawn's merchant row.
		game.claim_widow_signature()
		game.shake = maxf(game.shake, 10.0)
		game.toast("THE WIDOW IS SLAIN!", Palette.C["gold"], 3.0)
		Audio.sfx("dawn")
	_drop_loot(game, e)


## Pay out an enemy's loot table: the direct `bounty_resources` first, then each
## independent chance group rolled once and scattered as loose pickups at the
## body. Every number lives in `data/enemies.json`; an enemy with no table drops
## nothing and does not error.
static func _drop_loot(game, e: Enemy) -> void:
	var def: Dictionary = GameData.enemies.get(e.type, {})
	var bounty: Dictionary = def.get("bounty_resources", {})
	for kind in bounty.keys():
		game.resources[kind] = int(game.resources.get(kind, 0)) + int(bounty[kind])
	for group in def.get("drops", []):
		if randf() >= float(group["chance"]):
			continue
		var life := float(group.get("life", 18.0))
		for _i in range(int(group["count"])):
			var a := randf() * Util.TAU
			var r := randf() * 8.0
			game.pickups.append({
				"kind": _pick_kind(group["pick"]),
				"x": e.x + cos(a) * r,
				"y": e.y + sin(a) * r,
				"life": life,
				"uid": game.alloc_pickup_uid(),
			})


## One weighted draw from a group's `pick` list. The loader guarantees a
## non-empty list of positive weights, so the fallback only guards the engine.
static func _pick_kind(picks: Array) -> String:
	var total := 0.0
	for p in picks:
		total += float(p["weight"])
	var roll := randf() * total
	for p in picks:
		roll -= float(p["weight"])
		if roll <= 0.0:
			return String(p["kind"])
	return String(picks[picks.size() - 1]["kind"])
