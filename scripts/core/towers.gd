class_name Towers
extends RefCounted
## Building, upgrading, firing and projectile simulation (towers.js).


static func create(game, type: String, pad) -> Tower:
	if not TowerData.DEFS.has(type):
		return null
	var tower := Tower.new(type, pad)
	pad.tower = tower
	Audio.sfx("build")
	Particles.spawn_ring(game, pad.x, pad.y, Palette.C["gold"], 24, 80, 0.4)
	Particles.spawn_particles(game, pad.x, pad.y, 10, {
		"colors": [Palette.C["cream3"], Palette.C["dirt4"], Palette.C["gold"]],
		"speed": 45,
		"gravity": 100,
		"life": 0.5,
		"type": "dust",
	})
	return tower


static func upgrade(game, pad) -> bool:
	var tower: Tower = pad.tower
	if tower == null:
		return false
	var def: Dictionary = TowerData.DEFS[tower.type]
	if tower.level >= (def["levels"] as Array).size():
		return false
	var cost: Dictionary = def["upgrades"][tower.level - 1]
	if not TowerData.can_afford(game.resources, cost):
		return false
	TowerData.pay(game.resources, cost)
	for key in cost.keys():
		tower.spent[key] = int(tower.spent.get(key, 0)) + int(cost[key])
	tower.level += 1
	var stats: Dictionary = def["levels"][tower.level - 1]
	tower.maxHp = stats["hp"]
	tower.hp = stats["hp"]
	Particles.spawn_ring(game, tower.x, tower.y, Palette.C["gold"], 30, 100, 0.5)
	Particles.spawn_particles(game, tower.x, tower.y - 8.0, 12, {
		"colors": [Palette.C["gold"], Palette.C["ember"], Palette.C["cream"]],
		"speed": 50,
		"gravity": -30,
		"life": 0.6,
	})
	Audio.sfx("upgrade")
	PlayLog.event("tower_upgrade", {"type": tower.type, "level": tower.level, "cost": cost})
	return true


## A broken defense is repaired for half of what was spent on it, never the full
## build price.
static func repair_cost(tower: Tower) -> Dictionary:
	var cost := {}
	for key in tower.spent.keys():
		var amount := int(floor(float(tower.spent[key]) * 0.5))
		if amount > 0:
			cost[key] = amount
	if cost.is_empty():
		cost = {"wood": 1}
	return cost


static func repair(game, pad) -> bool:
	var tower: Tower = pad.tower
	if tower == null or not tower.broken:
		return false
	var cost := repair_cost(tower)
	if not TowerData.can_afford(game.resources, cost):
		return false
	TowerData.pay(game.resources, cost)
	tower.broken = false
	tower.hp = tower.maxHp
	game.stats["repaired"] += 1
	PlayLog.event("tower_repair", {"type": tower.type, "cost": cost})
	Particles.spawn_ring(game, tower.x, tower.y, Palette.C["gold"], 28, 90, 0.45)
	Audio.sfx("upgrade")
	return true


static func sell(game, pad) -> bool:
	if pad.tower == null:
		return false
	var refund := 0
	for key in pad.tower.spent.keys():
		var amount := int(floor(float(pad.tower.spent[key]) * 0.5))
		refund += amount
		game.resources[key] = int(game.resources.get(key, 0)) + amount
	Particles.spawn_particles(game, pad.x, pad.y, 10, {
		"colors": [Palette.C["cream3"], Palette.C["gold"], Palette.C["dirt3"]],
		"speed": 40,
		"gravity": 100,
		"life": 0.5,
		"type": "dust",
	})
	PlayLog.event("tower_sell", {"type": String(pad.tower.type), "refund": refund})
	pad.tower = null
	# The pad existed only for this tower; salvage returns the ground too.
	game.world.pads.erase(pad)
	Audio.sfx("build")
	game.toast("SALVAGED HALF THE MATERIALS" if refund > 0 else "TOWER DISMANTLED", Palette.C["cream3"], 2.0)
	return true


static func get_upgrade_cost(tower: Tower):
	if tower == null:
		return null
	var def: Dictionary = TowerData.DEFS[tower.type]
	if tower.level >= (def["levels"] as Array).size():
		return null
	return def["upgrades"][tower.level - 1]


static func _find_target(game, tower: Tower, range_value: float):
	var best = null
	var best_score := INF
	var tent: Vector2 = game.world.tentAttackPoint
	for e in game.enemies:
		if e.dead:
			continue
		var d := Util.dist(tower.x, tower.y, e.x, e.y)
		if d > range_value + e.r:
			continue
		var score := Util.dist(e.x, e.y, tent.x, tent.y)
		if score < best_score:
			best_score = score
			best = e
	return best


## Sum of nearby lantern buffs that cover this tower.
static func support_buff(game, tower: Tower) -> float:
	var buff := 0.0
	for pad in game.world.pads:
		var other = pad.tower
		if other == null or other == tower or other.type != "lantern":
			continue
		var stats: Dictionary = TowerData.DEFS["lantern"]["levels"][other.level - 1]
		if Util.dist(other.x, other.y, tower.x, tower.y) <= float(stats["range"]):
			buff += float(stats["buff"])
	return buff


static func update(game, dt: float) -> void:
	for pad in game.world.pads:
		var tower: Tower = pad.tower
		if tower == null:
			continue
		tower.flash = maxf(0.0, tower.flash - dt)
		if tower.broken:
			continue
		var stats: Dictionary = TowerData.DEFS[tower.type]["levels"][tower.level - 1]
		tower.cooldown -= dt
		if tower.type == "lantern":
			continue
		var support := support_buff(game, tower)

		if tower.type == "bramble":
			if tower.cooldown <= 0.0:
				tower.cooldown = float(stats["rate"]) / (1.0 + support)
				var did_hit := false
				for e in game.enemies:
					if e.dead:
						continue
					if Util.dist(tower.x, tower.y, e.x, e.y) > stats["range"] + e.r:
						continue
					e.slowTimer = maxf(e.slowTimer, 0.4)
					e.slowMul = stats["slow"]
					Enemies.damage(game, e, stats["dmg"] * game.tower_damage_mul(), {
						"ignoreArmor": true,
						"silent": true,
					})
					did_hit = true
				if did_hit:
					Particles.spawn_particles(game, tower.x, tower.y - 4.0, 2, {
						"colors": [Palette.C["purple4"], Palette.C["purple3"], Palette.C["green4"]],
						"speed": 22,
						"gravity": -10,
						"life": 0.4,
						"size": 1,
					})
			continue

		if tower.cooldown <= 0.0:
			var target = _find_target(game, tower, stats["range"])
			if target != null:
				tower.cooldown = 1.0 / (float(stats["rate"]) * (1.0 + support))
				tower.flash = 0.15
				var angle := atan2(target.y - 6.0 - (tower.y - 20.0), target.x - tower.x)
				if tower.type == "arrow":
					game.projectiles.append({
						"kind": "arrow",
						"x": tower.x,
						"y": tower.y - 22.0,
						"target": target,
						"speed": 300.0,
						"damage": stats["dmg"] * game.tower_damage_mul(),
						"angle": angle,
						"life": 2.5,
						"dead": false,
					})
					Audio.sfx("arrow")
				elif tower.type == "brazier":
					game.projectiles.append({
						"kind": "fire",
						"x": tower.x,
						"y": tower.y - 18.0,
						"target": target,
						"speed": 150.0,
						"damage": stats["dmg"] * game.tower_damage_mul(),
						"splash": stats["splash"],
						"burn": stats["burn"],
						"burnTime": stats["burnTime"],
						"angle": angle,
						"life": 3.0,
						"dead": false,
					})
					Audio.sfx("fire")


static func update_projectiles(game, dt: float) -> void:
	var keep: Array = []
	for p in game.projectiles:
		if p["dead"]:
			continue
		p["life"] -= dt
		if p["life"] <= 0.0:
			continue

		var target = p["target"]
		var tx: float = target.x if target != null else p["x"] + cos(p["angle"]) * 20.0
		var ty: float = target.y - 5.0 if target != null else p["y"] + sin(p["angle"]) * 20.0
		if target != null and target.dead:
			p["target"] = null
			target = null
			tx = p["x"] + cos(p["angle"]) * 40.0
			ty = p["y"] + sin(p["angle"]) * 40.0
		var desired := atan2(ty - p["y"], tx - p["x"])
		var diff: float = desired - p["angle"]
		while diff > PI:
			diff -= PI * 2.0
		while diff < -PI:
			diff += PI * 2.0
		p["angle"] += diff * minf(1.0, dt * (20.0 if p["kind"] == "arrow" else 7.0))
		p["x"] += cos(p["angle"]) * p["speed"] * dt
		p["y"] += sin(p["angle"]) * p["speed"] * dt

		if p["kind"] == "fire" and randf() < dt * 30.0:
			Particles.spawn_particles(game, p["x"], p["y"], 1, {
				"colors": [Palette.C["orange"], Palette.C["gold"], Palette.C["ember"]],
				"speed": 10,
				"gravity": -20,
				"life": 0.25,
				"size": 1,
			})

		var hit := false
		if target != null and Util.dist(p["x"], p["y"], target.x, target.y - 4.0) < 8.0 + target.r:
			hit = true
		elif target == null and p["life"] < 2.2:
			hit = p["life"] < 2.1

		if hit:
			if p["kind"] == "arrow":
				if target != null and not target.dead:
					Enemies.damage(game, target, p["damage"], {
						"knock": 8,
						"angle": p["angle"],
						"color": Palette.C["cream"],
						"silent": true,
					})
				Particles.spawn_particles(game, p["x"], p["y"], 4, {
					"colors": [Palette.C["cream"], Palette.C["web"], Palette.C["brown2"]],
					"speed": 45,
					"gravity": 120,
					"life": 0.3,
					"size": 1,
				})
			else:
				for e in game.enemies:
					if e.dead:
						continue
					if Util.dist(p["x"], p["y"], e.x, e.y) > p["splash"] + e.r:
						continue
					Enemies.damage(game, e, p["damage"], {
						"knock": 28,
						"angle": p["angle"],
						"color": Palette.C["orange"],
						"silent": true,
					})
					e.burnTimer = maxf(e.burnTimer, p["burnTime"])
					e.burnDps = maxf(e.burnDps, p["burn"])
				Particles.spawn_ring(game, p["x"], p["y"], Palette.C["orange"], p["splash"], 90, 0.35)
				Particles.spawn_particles(game, p["x"], p["y"], 12, {
					"colors": [Palette.C["orange"], Palette.C["gold"], Palette.C["ember"], Palette.C["red"]],
					"speed": 70,
					"gravity": 60,
					"life": 0.5,
					"size": 2,
				})
				Audio.sfx("explode")
				game.shake = maxf(game.shake, 2.5)
			p["dead"] = true
			continue
		keep.append(p)
	game.projectiles = keep
