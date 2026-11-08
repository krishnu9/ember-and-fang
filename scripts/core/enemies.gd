class_name Enemies
extends RefCounted
## Spider spawning, steering, attacks and damage (enemies.js).


static func create(game, type: String, lane_index: int, x: float = NAN, y: float = NAN) -> Enemy:
	return Enemy.new(game, type, lane_index, x, y)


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
	dog.hurt(game, e.dmg, e.x, e.y)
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
		e.attackCd = maxf(0.0, e.attackCd - dt)
		e.localCd = maxf(0.0, e.localCd - dt)
		e.spawnGrace = maxf(0.0, e.spawnGrace - dt)

		if e.burnTimer > 0.0:
			damage(game, e, e.burnDps * dt, {"ignoreArmor": true, "silent": true})
			if e.dead:
				continue
			if randf() < dt * 6.0:
				Particles.spawn_particles(game, e.x, e.y - 4.0, 1, {
					"colors": [Palette.C["orange"], Palette.C["ember"]],
					"speed": 12,
					"gravity": -40,
					"life": 0.35,
					"size": 1,
				})

		if e.stun > 0.0:
			e.vx *= 0.9
			e.vy *= 0.9
			continue

		e.knockX *= pow(0.002, dt)
		e.knockY *= pow(0.002, dt)

		var dog_dist: float = Util.dist(e.x, e.y, dog.x, dog.y) if dog.alive else INF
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
				e.specialCd -= dt
				if e.specialCd <= 0.0:
					e.specialCd = 8.0
					game.toast("THE WIDOW CALLS HER BROOD!", Palette.C["purple4"], 2.2)
					Audio.sfx("boss")
					for _i in range(2):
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

	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].dead:
			enemies.remove_at(i)


static func damage(game, e: Enemy, amount: float, opts: Dictionary = {}) -> void:
	if e.dead:
		return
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
		game.shake = maxf(game.shake, 10.0)
		game.toast("THE WIDOW IS SLAIN!", Palette.C["gold"], 3.0)
		Audio.sfx("dawn")
		for i in range(7):
			var a := randf() * PI * 2.0
			var r := 8.0 + randf() * 18.0
			game.pickups.append({
				"kind": "herb" if i % 3 == 0 else "berry",
				"x": e.x + cos(a) * r,
				"y": e.y + sin(a) * r,
				"life": 30.0,
			})
		game.resources["stone"] += 6
		game.resources["wood"] += 6
		game.resources["herbs"] += 2
	elif randf() < 0.16:
		game.pickups.append({
			"kind": "herb" if randf() < 0.25 else "berry",
			"x": e.x,
			"y": e.y,
			"life": 18.0,
		})
	if e.type == "armored" and randf() < 0.5:
		game.pickups.append({"kind": "stone", "x": e.x + 4.0, "y": e.y, "life": 20.0})
