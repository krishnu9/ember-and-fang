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


## The one persistent row shape shared by saves, checkpoints and cycle rollover:
## x, y, type, level, hp, maxHp, broken and a deep-copied spent dictionary.
## Empty pads are runtime scaffolding, not defenses, so they are never emitted.
static func snapshot(game) -> Array:
	var rows: Array = []
	if game == null or game.world == null:
		return rows
	for pad in game.world.pads:
		var tower: Tower = pad.tower
		if tower == null:
			continue
		rows.append({
			"x": pad.x,
			"y": pad.y,
			"type": tower.type,
			"level": tower.level,
			"hp": tower.hp,
			"maxHp": tower.maxHp,
			"broken": tower.broken,
			"spent": tower.spent.duplicate(true),
		})
	return rows


## True when every row can be restored; this never touches the game state.
static func validate(rows) -> bool:
	return bool(_stage_rows(rows).get("ok", false))


## Replace every current defense with the supplied snapshot. Every row is
## validated and every replacement object is built before the live pad list is
## touched, so a malformed or duplicate row cannot leave a partial restore.
static func restore_snapshot(game, rows) -> bool:
	if game == null or game.world == null:
		return false
	var staged := _stage_rows(rows)
	if not bool(staged.get("ok", false)):
		return false
	var pads: Array = staged["pads"]
	game.world.pads.clear()
	for pad in pads:
		game.world.pads.append(pad)
	return true

## Keep occupied pads and their towers exactly as they are across a cycle
## boundary. Empty pads are dropped and every surviving tower has only its
## per-frame timers reset; materials are settled by the caller's cache rules.
static func retain_cycle_defenses(game) -> bool:
	if game == null or game.world == null:
		return false
	var kept: Array = []
	for pad in game.world.pads:
		var tower: Tower = pad.tower
		if tower == null:
			continue
		tower.reset_transients()
		kept.append(pad)
	game.world.pads.clear()
	for pad in kept:
		game.world.pads.append(pad)
	return true


## Stage every row as a fresh Pad/Tower pair. The dictionary result is either
## `{ok: true, pads: [...]}` or `{ok: false}`; no live state is mutated.
static func _stage_rows(rows) -> Dictionary:
	if typeof(rows) != TYPE_ARRAY:
		return {"ok": false}
	var pads: Array = []
	for entry in rows:
		if typeof(entry) != TYPE_DICTIONARY:
			return {"ok": false}
		var parsed := _stage_row(entry as Dictionary)
		if not bool(parsed.get("ok", false)):
			return {"ok": false}
		var pad: GameWorld.Pad = parsed["pad"]
		for other_entry in pads:
			var other: GameWorld.Pad = other_entry
			if is_equal_approx(other.x, pad.x) and is_equal_approx(other.y, pad.y):
				return {"ok": false}
		pads.append(pad)
	return {"ok": true, "pads": pads}


static func _stage_row(row: Dictionary) -> Dictionary:
	var x := 0.0
	var y := 0.0
	var has_x := row.has("x")
	var has_y := row.has("y")
	if has_x and has_y:
		if not _is_number(row["x"]) or not _is_number(row["y"]):
			return {"ok": false}
		x = float(row["x"])
		y = float(row["y"])
		if not is_finite(x) or not is_finite(y):
			return {"ok": false}
	elif not has_x and not has_y and row.has("pad"):
		# Legacy saves addressed fixed anchors by index. Resolve that index to
		# the same coordinate pair a v5 save would have stored.
		if not _is_number(row["pad"]):
			return {"ok": false}
		var index_value := float(row["pad"])
		if not is_finite(index_value) or index_value != floor(index_value):
			return {"ok": false}
		var pad_index := int(index_value)
		if pad_index < 0 or pad_index >= WorldLayout.PADS.size():
			return {"ok": false}
		var anchor: Vector2 = WorldLayout.PADS[pad_index]
		x = anchor.x
		y = anchor.y
	else:
		return {"ok": false}

	if not row.has("type") or not _is_text(row["type"]):
		return {"ok": false}
	var type := String(row["type"])
	if not TowerData.DEFS.has(type):
		return {"ok": false}

	if not row.has("level") or not _is_number(row["level"]):
		return {"ok": false}
	var level_value := float(row["level"])
	if not is_finite(level_value) or level_value != floor(level_value):
		return {"ok": false}
	var level := int(level_value)
	var levels: Array = TowerData.DEFS[type]["levels"]
	if level < 1 or level > levels.size():
		return {"ok": false}
	var stats: Dictionary = levels[level - 1]

	var max_hp := float(stats["hp"])
	if row.has("maxHp"):
		if not _is_number(row["maxHp"]):
			return {"ok": false}
		max_hp = float(row["maxHp"])
		if not is_finite(max_hp) or max_hp <= 0.0:
			return {"ok": false}

	var broken := false
	if row.has("broken"):
		if typeof(row["broken"]) != TYPE_BOOL:
			return {"ok": false}
		broken = bool(row["broken"])

	var hp := 0.0 if broken else max_hp
	if row.has("hp"):
		if not _is_number(row["hp"]):
			return {"ok": false}
		hp = float(row["hp"])
		if not is_finite(hp) or hp < 0.0:
			return {"ok": false}
	if hp > max_hp:
		return {"ok": false}
	# A broken defense always rests at zero HP; a nonzero value in the row cannot
	# leak back into a repaired-looking broken tower.
	if broken:
		hp = 0.0

	var spent: Dictionary = {}
	if row.has("spent"):
		if typeof(row["spent"]) != TYPE_DICTIONARY:
			return {"ok": false}
		for key in (row["spent"] as Dictionary).keys():
			if not _is_text(key):
				return {"ok": false}
			var key_text := String(key)
			if key_text.is_empty():
				return {"ok": false}
			var value = (row["spent"] as Dictionary)[key]
			if not _is_number(value):
				return {"ok": false}
			var amount := float(value)
			if not is_finite(amount) or amount < 0.0:
				return {"ok": false}
			spent[key_text] = int(amount)

	var pad := GameWorld.Pad.new(x, y)
	var tower := Tower.new(type, pad)
	tower.level = level
	tower.maxHp = max_hp
	tower.hp = hp
	tower.spent = spent
	tower.broken = broken
	tower.reset_transients()
	pad.tower = tower
	return {"ok": true, "pad": pad}


static func _is_number(value) -> bool:
	var kind := typeof(value)
	return kind == TYPE_INT or kind == TYPE_FLOAT


static func _is_text(value) -> bool:
	var kind := typeof(value)
	return kind == TYPE_STRING or kind == TYPE_STRING_NAME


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
