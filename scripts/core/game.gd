class_name Game
extends RefCounted
## The whole game state and update loop (game.js).
##
## Rendering lives in GameView. Everything the original kept on `Game` is kept
## here with the same names and numbers, so balancing stays identical.

const RESOURCE_LABELS := {"wood": "WOOD", "stone": "STONE", "berries": "BERRIES", "herbs": "HERBS"}

# --- Timeline ------------------------------------------------------------
var time: float = 0.0
var dayLength: float = 72.0
var duskLength: float = 4.5
var dawnLength: float = 5.0
var paused: bool = false
var phase: String = "title"
var phaseTime: float = 0.0

# --- Run state -----------------------------------------------------------
var world: GameWorld
var dog: Dog
var resources := {"wood": 0, "stone": 0, "berries": 0, "herbs": 0}
var upgrades := {"weapon": 0, "armor": 0, "fire": 0, "tent": 0}
var enemies: Array = []
var projectiles: Array = []
var pickups: Array = []
var particles: Array = []
var floaters: Array = []
var stats: Dictionary = {}
var day: int = 1
var banner = null
var toasts: Array = []
var menu = null
var prompt = null
var gatherProgress: float = 0.0
var gatherTarget = null
var nearNode = null
var waveRunner = null
var shake: float = 0.0
var ambientTimer: float = 0.0
var emberTimer: float = 0.0
var cricketTimer: float = 2.0
var skipHold: float = 0.0
var hints: Dictionary = {}
var victoryPending: bool = false

# --- Per-frame input (filled by Main) ------------------------------------
var mouse := {"x": 240.0, "y": 135.0, "inside": false, "down": false, "clicked": false}
## Tests and future cutscenes can disable player input without changing state.
var input_enabled: bool = true


func _init() -> void:
	setup_title()


func setup_title() -> void:
	world = GameWorld.create(11)
	dog = Dog.new(222, 166)
	dog.facing = 1
	resources = {"wood": 0, "stone": 0, "berries": 0, "herbs": 0}
	upgrades = {"weapon": 0, "armor": 0, "fire": 0, "tent": 0}
	enemies = []
	projectiles = []
	pickups = []
	particles = []
	floaters = []
	stats = fresh_stats()
	day = 1
	phase = "title"
	phaseTime = 0.0
	Events.phase_changed.emit(phase)
	banner = null
	toasts = []
	menu = null
	prompt = null
	gatherProgress = 0.0
	gatherTarget = null
	nearNode = null
	waveRunner = null
	shake = 0.0
	ambientTimer = 0.0
	emberTimer = 0.0
	cricketTimer = 2.0
	skipHold = 0.0
	hints = {}
	victoryPending = false
	paused = false


func fresh_stats() -> Dictionary:
	return {"kills": 0, "gathered": 0, "towersBuilt": 0, "dashes": 0, "byType": {}}


func start_run() -> void:
	world = GameWorld.create(7 + int(floor(randf() * 900.0)))
	dog = Dog.new(WorldLayout.SPAWN_DOG.x, WorldLayout.SPAWN_DOG.y)
	resources = {"wood": 8, "stone": 4, "berries": 3, "herbs": 2}
	upgrades = {"weapon": 0, "armor": 0, "fire": 0, "tent": 0}
	enemies = []
	projectiles = []
	pickups = []
	particles = []
	floaters = []
	stats = fresh_stats()
	day = 1
	phase = "day"
	phaseTime = dayLength
	Events.phase_changed.emit(phase)
	time = 0.0
	toasts = []
	menu = null
	prompt = null
	gatherProgress = 0.0
	gatherTarget = null
	nearNode = null
	waveRunner = null
	banner = null
	shake = 0.0
	skipHold = 0.0
	hints = {}
	victoryPending = false
	paused = false
	Audio.set_night(false)
	show_banner("DAY 1", "GATHER AND FORTIFY BEFORE NIGHTFALL", 3.4)
	toast("HOLD E BESIDE TREES, ROCKS, BUSHES AND HERBS", Palette.C["cream2"], 5.0)


# --------------------------------------------------------------------------
# Input shortcuts
# --------------------------------------------------------------------------

func pressed(action: StringName) -> bool:
	return input_enabled and Input.is_action_just_pressed(action)


func down(action: StringName) -> bool:
	return input_enabled and Input.is_action_pressed(action)


func axis() -> Vector2:
	var v := Vector2.ZERO
	if not input_enabled:
		return v
	if down("move_left"):
		v.x -= 1.0
	if down("move_right"):
		v.x += 1.0
	if down("move_up"):
		v.y -= 1.0
	if down("move_down"):
		v.y += 1.0
	if v.x != 0.0 and v.y != 0.0:
		v *= 0.7071067811865476
	return v


# --------------------------------------------------------------------------
# Update
# --------------------------------------------------------------------------

func update(dt: float) -> void:
	time += dt
	shake = maxf(0.0, shake - dt * 22.0)
	Particles.update(self, dt)
	update_toasts(dt)
	if banner != null:
		banner["life"] -= dt
		if banner["life"] <= 0.0:
			banner = null

	if pressed("mute"):
		var muted: bool = Audio.toggle_mute()
		toast("SOUND MUTED (M)" if muted else "SOUND ON (M)", Palette.C["cream3"], 1.6)

	if phase == "title":
		update_ambient(dt)
		Audio.set_night(false)
		dog.moving = false
		if pressed("confirm") or mouse["clicked"]:
			start_run()
		return

	if phase == "win" or phase == "gameover":
		update_ambient(dt)
		if pressed("confirm") or mouse["clicked"]:
			start_run()
		return

	if pressed("pause"):
		if menu != null:
			close_menu()
		else:
			paused = not paused
			Audio.sfx("ui")

	if paused:
		if pressed("confirm"):
			start_run()
		return

	if menu != null:
		handle_menu_input()

	update_play(dt)


func update_ambient(dt: float) -> void:
	Particles.spawn_ambient(self, dt, phase == "night" or phase == "title")
	emberTimer -= dt
	if emberTimer <= 0.0:
		emberTimer = 0.1 + randf() * 0.08
		var fire: Vector2 = world.campfire
		Particles.spawn_particles(self, fire.x + (randf() - 0.5) * 5.0, fire.y - 6.0, 1, {
			"colors": [Palette.C["ember"], Palette.C["gold"], Palette.C["orange"]],
			"speed": 13,
			"speedVar": 10,
			"angle": -PI / 2.0,
			"spread": 1.1,
			"gravity": -22,
			"life": 0.7 + randf() * 0.5,
			"size": 1,
			"type": "ember",
		})
	if phase == "day" and randf() < dt * 0.7:
		Particles.spawn_particles(self, 40.0 + randf() * 400.0, 20.0 + randf() * 80.0, 1, {
			"colors": [Palette.C["green5"], Palette.C["gold3"], Palette.C["fern"]],
			"speed": 8,
			"speedVar": 6,
			"angle": PI / 2.0,
			"spread": 1.2,
			"gravity": 7,
			"drag": 0.995,
			"life": 3,
			"size": 1,
		})


func update_play(dt: float) -> void:
	prompt = null
	nearNode = null

	dog.update(self, dt)
	update_critters(dt)
	update_pickups(dt)

	if phase == "night":
		Enemies.update(self, dt)

	Towers.update(self, dt)
	Towers.update_projectiles(self, dt)

	if phase == "night" and waveRunner != null:
		waveRunner.update(self, dt)

	update_interaction(dt)
	update_ambient(dt)

	Audio.set_night(phase == "night" or phase == "dusk")
	if phase == "night":
		cricketTimer -= dt
		if cricketTimer <= 0.0:
			cricketTimer = 1.8 + randf() * 4.0
			Audio.sfx("cricket")

	if phase == "day":
		if menu == null:
			phaseTime -= dt
		skip_night_check(dt)
		if phaseTime <= 0.0:
			begin_dusk()
	elif phase == "dusk":
		if menu == null:
			phaseTime -= dt
		if phaseTime <= 0.0:
			begin_night()
	elif phase == "dawn":
		phaseTime -= dt
		if phaseTime <= 0.0:
			finish_dawn()


func skip_night_check(dt: float) -> void:
	if menu != null:
		skipHold = 0.0
		return
	if down("call_night"):
		skipHold += dt
		if skipHold >= 1.25:
			skipHold = 0.0
			begin_dusk()
			return
		if prompt == null:
			prompt = {"text": "CALLING NIGHTFALL...", "color": Palette.C["orange"]}
			gatherProgress = skipHold / 1.25
	else:
		skipHold = 0.0


func update_interaction(dt: float) -> void:
	if menu != null or not dog.alive:
		gatherTarget = null
		gatherProgress = 0.0
		return
	if not (phase == "day" or phase == "dusk" or phase == "night"):
		return

	var best = null
	var best_d := INF

	for node in world.nodes:
		if node.charges <= 0:
			continue
		var d := Util.dist(dog.x, dog.y, node.x, node.y - 4.0)
		var radius := 32.0 if node.type == "wood" else (27.0 if node.type == "stone" else 24.0)
		if d < radius and d < best_d:
			best_d = d
			best = {"kind": "node", "obj": node, "d": d}
	for pad in world.pads:
		var d := Util.dist(dog.x, dog.y, pad.x, pad.y)
		if d < 27.0 and d < best_d:
			best_d = d
			best = {"kind": "pad", "obj": pad, "d": d}
	var tent = world.tent
	var tent_dist := Util.dist(dog.x, dog.y, tent.x, tent.y + 2.0)
	if tent_dist < 46.0 and tent_dist < best_d:
		best_d = tent_dist
		best = {"kind": "tent", "obj": tent, "d": tent_dist}
	var fire: Vector2 = world.campfire
	var fire_dist := Util.dist(dog.x, dog.y, fire.x, fire.y)
	if fire_dist < 28.0 and fire_dist < best_d:
		best_d = fire_dist
		best = {"kind": "fire", "obj": fire, "d": fire_dist}

	if best == null:
		gatherTarget = null
		gatherProgress = 0.0
		return

	if best["kind"] == "node":
		var node = best["obj"]
		nearNode = node
		var label: String = RESOURCE_LABELS.get(node.type, String(node.type).to_upper())
		prompt = {"text": "HOLD E — GATHER %s" % label, "color": Palette.C["cream"]}
		if down("interact"):
			if gatherTarget != node:
				gatherTarget = node
				gatherProgress = 0.0
			gatherProgress += dt / (1.0 if node.type == "wood" else 0.8)
			node.shake = minf(0.4, node.shake + dt)
			if gatherProgress >= 1.0:
				harvest(node)
				gatherProgress = 0.0
				gatherTarget = null
		else:
			gatherTarget = null
			gatherProgress = 0.0
		return

	gatherTarget = null
	gatherProgress = 0.0

	if best["kind"] == "pad":
		var pad = best["obj"]
		prompt = {
			"text": "E — MANAGE DEFENSE" if pad.tower != null else "E — BUILD DEFENSE",
			"color": Palette.C["gold"] if pad.tower != null else Palette.C["cream"],
		}
		if pressed("interact"):
			open_pad_menu(pad)
		return

	if best["kind"] == "tent" or best["kind"] == "fire":
		prompt = {"text": "E — CAMP UPGRADES", "color": Palette.C["cream"]}
		if pressed("interact"):
			open_camp_menu()


func harvest(node) -> void:
	node.charges -= 1
	node.shake = 0.35
	resources[node.type] = int(resources.get(node.type, 0)) + node.amount
	stats["gathered"] += node.amount
	var colors: Array
	if node.type == "wood":
		colors = [Palette.C["brown2"], Palette.C["brown3"], Palette.C["cream3"]]
	elif node.type == "stone":
		colors = [Palette.C["stone2"], Palette.C["stone3"], Palette.C["cream2"]]
	elif node.type == "berries":
		colors = [Palette.C["red"], Palette.C["red2"], Palette.C["green4"]]
	else:
		colors = [Palette.C["teal"], Palette.C["tealGlow"], Palette.C["green4"]]
	Particles.spawn_particles(self, node.x, node.y - 12.0, 8, {
		"colors": colors,
		"speed": 40,
		"gravity": 130,
		"life": 0.5,
		"size": 1,
	})
	var text_color: Color
	if node.type == "wood":
		text_color = Palette.C["brown3"]
	elif node.type == "stone":
		text_color = Palette.C["stone4"]
	elif node.type == "berries":
		text_color = Palette.C["red"]
	else:
		text_color = Palette.C["tealGlow"]
	Particles.spawn_text(self, "+%d %s" % [node.amount, RESOURCE_LABELS.get(node.type, "")],
		node.x, node.y - 24.0, text_color, {"scale": 1})
	Audio.sfx("gather")
	if node.charges <= 0:
		Particles.spawn_ring(self, node.x, node.y, colors[1], 18, 60, 0.3)
	if not hints.get("gathered", false):
		hints["gathered"] = true
		toast("GOOD. NOW BUILD A DEFENSE ON A GLOWING PAD (E)", Palette.C["cream2"], 4.0)


func update_critters(dt: float) -> void:
	for c in world.critters:
		c.hurtFlash = maxf(0.0, c.hurtFlash - dt)
		if not c.alive:
			c.respawn -= dt
			if c.respawn <= 0.0:
				c.alive = true
				c.hp = 2
				c.x = c.homeX
				c.y = c.homeY
				c.vx = 0.0
				c.vy = 0.0
			continue
		var d: float = Util.dist(c.x, c.y, dog.x, dog.y) if dog.alive else INF
		var vx: float = c.vx
		var vy: float = c.vy
		if d < 52.0 and dog.alive:
			var a := atan2(c.y - dog.y, c.x - dog.x)
			vx = cos(a) * 58.0
			vy = sin(a) * 58.0
		else:
			c.wanderTimer -= dt
			if c.wanderTimer <= 0.0:
				c.wanderTimer = 1.2 + randf() * 2.2
				var a := randf() * Util.TAU
				var sp := 0.0 if randf() < 0.35 else 15.0
				c.vx = cos(a) * sp
				c.vy = sin(a) * sp
			vx = c.vx
			vy = c.vy
		var hx: float = c.homeX - c.x
		var hy: float = c.homeY - c.y
		if sqrt(hx * hx + hy * hy) > 42.0:
			vx += hx * 0.7
			vy += hy * 0.7
		c.x = clampf(c.x + vx * dt, 30.0, 450.0)
		c.y = clampf(c.y + vy * dt, 40.0, 240.0)
		c.vx = vx
		c.vy = vy


func update_pickups(dt: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]
		p["life"] -= dt
		if p["life"] <= 0.0:
			pickups.remove_at(i)
			continue
		if not dog.alive:
			continue
		if Util.dist(dog.x, dog.y - 4.0, p["x"], p["y"]) < 12.0:
			if p["kind"] == "meat":
				var heal := 20.0
				dog.hp = minf(dog.effective_max_hp(self), dog.hp + heal)
				Particles.spawn_text(self, "+%d" % int(heal), p["x"], p["y"] - 10.0, Palette.C["cream"], {"scale": 1})
			elif p["kind"] == "berry":
				resources["berries"] += 1
				Particles.spawn_text(self, "+1 BERRY", p["x"], p["y"] - 10.0, Palette.C["red"], {"scale": 1})
			elif p["kind"] == "herb":
				resources["herbs"] += 1
				Particles.spawn_text(self, "+1 HERB", p["x"], p["y"] - 10.0, Palette.C["tealGlow"], {"scale": 1})
			elif p["kind"] == "stone":
				resources["stone"] += 1
				Particles.spawn_text(self, "+1 STONE", p["x"], p["y"] - 10.0, Palette.C["stone4"], {"scale": 1})
			Particles.spawn_particles(self, p["x"], p["y"], 5, {
				"colors": [Palette.C["tealGlow"], Palette.C["gold"], Palette.C["cream"]],
				"speed": 30,
				"gravity": -20,
				"life": 0.4,
			})
			Audio.sfx("pickup")
			pickups.remove_at(i)


# --------------------------------------------------------------------------
# Phases
# --------------------------------------------------------------------------

func begin_dusk() -> void:
	if phase != "day":
		return
	phase = "dusk"
	phaseTime = duskLength
	Events.phase_changed.emit(phase)
	skipHold = 0.0
	show_banner("DUSK", "THE FOREST IS WAKING", 2.8)
	Audio.sfx("wave")
	toast("NIGHTFALL INCOMING — GET READY", Palette.C["orange"], 3.0)
	for pad in world.pads:
		if pad.tower != null:
			Particles.spawn_ring(self, pad.x, pad.y, Palette.C["purple4"], 18, 50, 0.5)


func begin_night() -> void:
	if phase != "dusk":
		return
	phase = "night"
	phaseTime = 0.0
	Events.phase_changed.emit(phase)
	waveRunner = WaveRunner.new(day)
	Audio.set_night(true)
	toast("THE TENT MUST SURVIVE UNTIL SUNRISE", Palette.C["cream2"], 4.0)
	menu = null


func night_cleared() -> void:
	if phase != "night":
		return
	phase = "dawn"
	phaseTime = dawnLength
	Events.phase_changed.emit(phase)
	waveRunner = null
	projectiles = []
	enemies = []
	Audio.set_night(false)
	Audio.sfx("dawn")
	show_banner("SUNRISE", "NIGHT %d SURVIVED" % day, 4.0)
	var bonus_wood := 8 + day * 2
	var bonus_stone := 6 + day
	resources["wood"] += bonus_wood
	resources["stone"] += bonus_stone
	resources["berries"] += 2
	resources["herbs"] += 2
	toast("SALVAGE: +%d WOOD  +%d STONE  +2 HERBS" % [bonus_wood, bonus_stone], Palette.C["cream"], 4.5)
	dog.hp = dog.effective_max_hp(self)
	world.tent.hp = minf(world.tent.maxHp, world.tent.hp + 22.0)
	victoryPending = day >= 5
	if victoryPending:
		SaveGame.save_best(maxi(SaveGame.best, day))
	Events.night_cleared.emit(day)
	Particles.spawn_particles(self, world.campfire.x, world.campfire.y, 24, {
		"colors": [Palette.C["gold"], Palette.C["ember"], Palette.C["cream"], Palette.C["purple4"]],
		"speed": 80,
		"gravity": -20,
		"life": 1.2,
		"size": 2,
	})


func finish_dawn() -> void:
	if victoryPending:
		phase = "win"
		Events.phase_changed.emit(phase)
		menu = null
		banner = null
		Audio.sfx("upgrade")
		SaveGame.save_best(maxi(SaveGame.best, 5))
		return
	day += 1
	phase = "day"
	phaseTime = dayLength
	Events.phase_changed.emit(phase)
	skipHold = 0.0
	menu = null
	waveRunner = null
	pickups = []
	projectiles = []
	enemies = []
	dog.hp = dog.effective_max_hp(self)
	dog.ko = 0.0
	dog.x = WorldLayout.SPAWN_DOG.x
	dog.y = WorldLayout.SPAWN_DOG.y
	for node in world.nodes:
		node.charges = node.maxCharges
		node.shake = 0.0
	for c in world.critters:
		c.alive = true
		c.hp = 2
		c.x = c.homeX
		c.y = c.homeY
		c.respawn = 0.0
	show_banner("DAY %d" % day, "THE FOREST REGROWS. GATHER AND FORTIFY", 3.5)
	toast("RESOURCES REGROWN — CHECK YOUR DEFENSES", Palette.C["cream2"], 4.0)
	Audio.sfx("dawn")


func damage_tent(amount: float) -> void:
	world.tent.hp -= amount
	if world.tent.hp <= 0.0:
		world.tent.hp = 0.0
		game_over()


func game_over() -> void:
	if phase == "gameover":
		return
	phase = "gameover"
	Events.phase_changed.emit(phase)
	Audio.set_night(false)
	Audio.sfx("lose")
	paused = false
	menu = null
	banner = null
	prompt = null
	shake = 14.0
	Particles.spawn_particles(self, world.tent.x, world.tent.y - 16.0, 40, {
		"colors": [Palette.C["cream3"], Palette.C["brown2"], Palette.C["red2"], Palette.C["orange"]],
		"speed": 90,
		"gravity": 130,
		"life": 1.4,
		"size": 2,
	})


# --------------------------------------------------------------------------
# Menus
# --------------------------------------------------------------------------

func open_pad_menu(pad) -> void:
	menu = build_pad_menu(pad)
	Audio.sfx("ui")


func build_pad_menu(pad, keep_index: int = 0) -> Dictionary:
	var options: Array = []
	if pad.tower == null:
		for type in TowerData.ORDER:
			var def: Dictionary = TowerData.DEFS[type]
			var opt := {
				"label": def["name"],
				"desc": def["desc"],
				"cost": def["cost"],
				"icon": "sword" if type == "arrow" else ("herbs" if type == "bramble" else "fire"),
			}
			opt["action"] = func() -> bool:
				if not TowerData.can_afford(resources, def["cost"]):
					return false
				TowerData.pay(resources, def["cost"])
				Towers.create(self, type, pad)
				stats["towersBuilt"] += 1
				toast("%s BUILT" % def["name"], Palette.C["gold"], 2.2)
				menu = null
				return true
			options.append(opt)
	else:
		var tower: Tower = pad.tower
		var def: Dictionary = TowerData.DEFS[tower.type]
		var up = Towers.get_upgrade_cost(tower)
		if up != null:
			var upgrade_opt := {
				"label": "UPGRADE %s" % def["name"],
				"desc": "LEVEL %d TO %d  ·  FULL REPAIR" % [tower.level, tower.level + 1],
				"cost": up,
				"level": "LV %d/%d" % [tower.level, (def["levels"] as Array).size()],
				"icon": "upgrade",
			}
			upgrade_opt["action"] = func() -> bool:
				if not TowerData.can_afford(resources, up):
					return false
				var ok := Towers.upgrade(self, pad)
				if ok:
					toast("%s UPGRADED" % def["name"], Palette.C["gold"], 2.0)
					refresh_menu()
				return ok
			options.append(upgrade_opt)
		if tower.hp < tower.maxHp:
			var cost := {"wood": 4, "stone": 2}
			var repair_opt := {
				"label": "REPAIR DEFENSE",
				"desc": "RESTORE 45 STRUCTURE",
				"cost": cost,
			}
			repair_opt["action"] = func() -> bool:
				if not TowerData.can_afford(resources, cost):
					return false
				TowerData.pay(resources, cost)
				tower.hp = minf(tower.maxHp, tower.hp + 45.0)
				Particles.spawn_particles(self, pad.x, pad.y - 8.0, 8, {
					"colors": [Palette.C["gold"], Palette.C["cream3"], Palette.C["brown3"]],
					"speed": 35,
					"gravity": -20,
					"life": 0.5,
				})
				Audio.sfx("upgrade")
				refresh_menu()
				return true
			options.append(repair_opt)
		var salvage_opt := {
			"label": "SALVAGE DEFENSE",
			"desc": "REFUND HALF THE MATERIALS",
		}
		salvage_opt["action"] = func() -> bool:
			Towers.sell(self, pad)
			refresh_menu()
			return true
		options.append(salvage_opt)
	return {
		"kind": "pad",
		"title": "DEFENSE" if pad.tower != null else "BUILD DEFENSE",
		"subtitle": TowerData.DEFS[pad.tower.type]["name"] if pad.tower != null else "CHOOSE A DEFENSE",
		"options": options,
		"index": mini(keep_index, maxi(0, options.size() - 1)),
		"pad": pad,
	}


func open_camp_menu() -> void:
	var built = build_camp_menu()
	if built == null:
		toast("THE CAMP IS FULLY UPGRADED", Palette.C["cream3"], 2.0)
		return
	menu = built
	Audio.sfx("ui")


func build_camp_menu(keep_index: int = 0):
	var options: Array = []
	var tent = world.tent
	var u: Dictionary = upgrades

	if tent.hp < tent.maxHp:
		var cost := {"wood": 5, "herbs": 1}
		var patch := {
			"label": "PATCH THE TENT",
			"desc": "RESTORE 50 TENT HP (%d/%d)" % [ceili(tent.hp), int(tent.maxHp)],
			"cost": cost,
			"icon": "shield",
		}
		patch["action"] = func() -> bool:
			if not TowerData.can_afford(resources, cost):
				return false
			TowerData.pay(resources, cost)
			tent.hp = minf(tent.maxHp, tent.hp + 50.0)
			Particles.spawn_particles(self, tent.x, tent.y - 16.0, 10, {
				"colors": [Palette.C["cream"], Palette.C["cream3"], Palette.C["gold"]],
				"speed": 35,
				"gravity": -20,
				"life": 0.6,
			})
			Audio.sfx("upgrade")
			refresh_menu()
			return true
		options.append(patch)

	if u["tent"] < 2:
		var cost := {"wood": 14 + u["tent"] * 8, "stone": 6 + u["tent"] * 4}
		var reinforce := {
			"label": "REINFORCE TENT",
			"desc": "+40 MAX TENT HP  ·  FULLY REPAIRS",
			"cost": cost,
			"level": "LV %d/3" % (u["tent"] + 1),
			"icon": "shield",
		}
		reinforce["action"] = func() -> bool:
			if not TowerData.can_afford(resources, cost):
				return false
			TowerData.pay(resources, cost)
			u["tent"] += 1
			tent.maxHp += 40.0
			tent.hp = tent.maxHp
			Particles.spawn_ring(self, tent.x, tent.y - 10.0, Palette.C["gold"], 34, 70, 0.5)
			Audio.sfx("upgrade")
			refresh_menu()
			return true
		options.append(reinforce)

	if u["weapon"] < 2:
		var cost := {"stone": 10 + u["weapon"] * 8, "wood": 4 + u["weapon"] * 4}
		var sharpen := {
			"label": "SHARPEN THE BLADE",
			"desc": "SIR PIP BITES HARDER (+4 DAMAGE)",
			"cost": cost,
			"level": "LV %d/3" % (u["weapon"] + 1),
			"icon": "sword",
		}
		sharpen["action"] = func() -> bool:
			if not TowerData.can_afford(resources, cost):
				return false
			TowerData.pay(resources, cost)
			u["weapon"] += 1
			Particles.spawn_text(self, "BITE UP!", dog.x, dog.y - 24.0, Palette.C["gold"], {"scale": 1})
			Audio.sfx("upgrade")
			refresh_menu()
			return true
		options.append(sharpen)

	if u["armor"] < 2:
		var cost := {"stone": 8 + u["armor"] * 8, "herbs": 2}
		var armor := {
			"label": "REINFORCE ARMOR",
			"desc": "+18 MAX HP  ·  REDUCES DAMAGE TAKEN",
			"cost": cost,
			"level": "LV %d/3" % (u["armor"] + 1),
			"icon": "shield",
		}
		armor["action"] = func() -> bool:
			if not TowerData.can_afford(resources, cost):
				return false
			TowerData.pay(resources, cost)
			u["armor"] += 1
			dog.hp = minf(dog.effective_max_hp(self), dog.hp + 18.0)
			Particles.spawn_text(self, "ARMOR UP!", dog.x, dog.y - 24.0, Palette.C["stone4"], {"scale": 1})
			Audio.sfx("upgrade")
			refresh_menu()
			return true
		options.append(armor)

	if u["fire"] < 2:
		var cost := {"wood": 10 + u["fire"] * 6, "stone": 4 + u["fire"] * 4}
		var stoke := {
			"label": "STOKE THE CAMPFIRE",
			"desc": "MORE LIGHT  ·  +12% DEFENSE DAMAGE",
			"cost": cost,
			"level": "LV %d/3" % (u["fire"] + 1),
			"icon": "fire",
		}
		stoke["action"] = func() -> bool:
			if not TowerData.can_afford(resources, cost):
				return false
			TowerData.pay(resources, cost)
			u["fire"] += 1
			Particles.spawn_ring(self, world.campfire.x, world.campfire.y, Palette.C["gold"], 30, 80, 0.5)
			Audio.sfx("upgrade")
			refresh_menu()
			return true
		options.append(stoke)

	if options.is_empty():
		return null
	return {
		"kind": "camp",
		"title": "CAMP UPGRADES",
		"subtitle": "SIR ROWAN SLEEPS",
		"options": options,
		"index": mini(keep_index, options.size() - 1),
	}


func refresh_menu() -> void:
	if menu == null:
		return
	var keep: int = menu["index"]
	if menu["kind"] == "pad":
		var pad = menu["pad"]
		menu = build_pad_menu(pad, keep)
	elif menu["kind"] == "camp":
		var rebuilt = build_camp_menu(keep)
		menu = rebuilt
		if rebuilt == null:
			toast("THE CAMP IS FULLY UPGRADED", Palette.C["cream3"], 2.0)


func close_menu() -> void:
	menu = null
	Audio.sfx("ui")


func handle_menu_input() -> void:
	var m = menu
	if m == null:
		return
	var n: int = m["options"].size()
	if pressed("menu_up"):
		m["index"] = (int(m["index"]) - 1 + n) % n
		Audio.sfx("ui")
	if pressed("menu_down"):
		m["index"] = (int(m["index"]) + 1) % n
		Audio.sfx("ui")
	for i in range(1, 10):
		if pressed("digit_%d" % i):
			if i <= n:
				m["index"] = i - 1
				execute_menu_option(i - 1)
				return
	if pressed("confirm"):
		execute_menu_option(int(m["index"]))
		return
	var layout = menu_layout()
	if layout != null and mouse["inside"]:
		var mx: float = mouse["x"]
		var my: float = mouse["y"]
		var rows: Array = layout["rows"]
		for i in range(rows.size()):
			var r: Rect2 = rows[i]
			if mx >= r.position.x and mx <= r.position.x + r.size.x and my >= r.position.y and my <= r.position.y + r.size.y:
				m["index"] = i
				if mouse["clicked"]:
					execute_menu_option(i)
					return


func execute_menu_option(i: int) -> void:
	var m = menu
	if m == null:
		return
	if i < 0 or i >= m["options"].size():
		return
	var opt: Dictionary = m["options"][i]
	if opt.has("cost") and not TowerData.can_afford(resources, opt["cost"]):
		Audio.sfx("error")
		toast("NOT ENOUGH MATERIALS", Palette.C["red"], 1.8)
		return
	if opt.has("action"):
		opt["action"].call()


## Pure layout math shared with the renderer.
func menu_layout():
	if menu == null:
		return null
	var w := 322.0
	var row_h := 34.0
	var n: int = menu["options"].size()
	var height := 48.0 + n * row_h + 22.0
	var x := roundf((480.0 - w) / 2.0)
	var y := roundf(maxf(10.0, minf(270.0 - height - 10.0, 135.0 - height / 2.0)))
	var rows: Array = []
	for i in range(n):
		rows.append(Rect2(x + 8.0, y + 44.0 + i * row_h, w - 16.0, row_h - 4.0))
	return {"x": x, "y": y, "w": w, "h": height, "rowH": row_h, "rows": rows}


# --------------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------------

func show_banner(title: String, sub: String, duration: float = 3.0) -> void:
	banner = {"title": title, "sub": sub, "life": duration, "maxLife": duration}
	Events.banner_shown.emit(title, sub)


func toast(text: String, color: Color = Palette.C["cream2"], duration: float = 3.0) -> void:
	toasts.append({"text": text, "color": color, "life": duration, "maxLife": duration})
	Events.toast_shown.emit(text, color)
	if toasts.size() > 5:
		toasts.pop_front()


func update_toasts(dt: float) -> void:
	for i in range(toasts.size() - 1, -1, -1):
		toasts[i]["life"] -= dt
		if toasts[i]["life"] <= 0.0:
			toasts.remove_at(i)


func night_progress() -> float:
	if phase == "dawn":
		return 1.0
	if phase != "night" or waveRunner == null:
		return 0.0
	var wr = waveRunner
	if wr.done:
		return 1.0
	if wr.state == "intermission":
		return clampf(float(wr.waveIndex) / float(wr.total_waves()), 0.0, 1.0)
	return clampf((wr.waveIndex - 1 + 0.5) / float(wr.total_waves()), 0.0, 1.0)


func tower_damage_mul() -> float:
	return 1.0 + upgrades.get("fire", 0) * 0.12


func darkness() -> float:
	match phase:
		"title":
			return 0.52
		"day":
			return 0.0
		"dusk":
			return 0.74 * (1.0 - phaseTime / duskLength)
		"night":
			return 0.8
		"dawn":
			return 0.55 * clampf(phaseTime / dawnLength, 0.0, 1.0)
		"gameover":
			return 0.72
		"win":
			return 0.1
		_:
			return 0.0
