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
var world_seed: int = 11
var rowan: Rowan
var rowan_order: String = ""
var rowan_last_order: String = ""
var rowan_streak: int = 0
var rowan_gain: Dictionary = {}
var next_wave_preview: String = ""
var foreshadow_timer: float = 0.0
var foreshadow: Dictionary = {}

## Diminishing returns for repeating the same order on consecutive days.
const ROWAN_MULT := [1.0, 0.6, 0.3, 0.0]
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
## First-run teaching sequence; null once done, skipped, or on later runs.
var tutorial = null
var victoryPending: bool = false

# --- Cycles and build slots ----------------------------------------------
## 1-based run cycle; each cycle is `cycles.nights` nights long.
var cycle: int = 1
## Nights survived across the whole run, used by the cycle summary.
var total_nights: int = 0
## How many defenses the player may own at once (a budget across all pads).
var slots_total: int = 2
## Night numbers whose slot award has already been paid. Survives a cycle reset.
var slot_awards_claimed: Array = []
## Set when the last night of a cycle is cleared; `finish_dawn` starts the next cycle.
var cycle_pending: bool = false
## Cycle-start snapshot used to rewind a tent loss.
var checkpoint: Dictionary = {}
## Guards `restore_checkpoint` against re-entering itself from a save.
var _restoring_checkpoint: bool = false

# --- Per-frame input (filled by Main) ------------------------------------
var mouse := {"x": 240.0, "y": 135.0, "inside": false, "down": false, "clicked": false}
## Tests and future cutscenes can disable player input without changing state.
var input_enabled: bool = true


func _init() -> void:
	setup_title()


func setup_title() -> void:
	world = GameWorld.create(11)
	dog = Dog.new(222, 166)
	rowan = Rowan.new()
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
	tutorial = null
	victoryPending = false
	cycle = 1
	total_nights = 0
	slots_total = _rules_slots_start()
	slot_awards_claimed = []
	cycle_pending = false
	checkpoint = {}
	paused = false


func fresh_stats() -> Dictionary:
	return {"kills": 0, "gathered": 0, "towersBuilt": 0, "dashes": 0, "byType": {}}


func start_run() -> void:
	world_seed = 7 + int(floor(randf() * 900.0))
	world = GameWorld.create(world_seed)
	dog = Dog.new(WorldLayout.SPAWN_DOG.x, WorldLayout.SPAWN_DOG.y)
	rowan = Rowan.new()
	rowan_order = ""
	rowan_last_order = ""
	rowan_streak = 0
	rowan_gain = {}
	next_wave_preview = ""
	foreshadow = {}
	foreshadow_timer = 0.0
	dog.bonus_hp = 0.0
	dayLength = float(GameData.economy().get("day_length", dayLength))
	resources = _starting_resources()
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
	tutorial = Tutorial.new() if not SaveGame.tutorial_done else null
	victoryPending = false
	cycle = 1
	total_nights = 0
	slots_total = _rules_slots_start()
	slot_awards_claimed = []
	cycle_pending = false
	checkpoint = {}
	paused = false
	Audio.set_night(false)
	show_banner("DAY 1", "GATHER AND FORTIFY BEFORE NIGHTFALL", 3.4)
	if tutorial == null:
		toast("E BESIDE TREES, ROCKS, BUSHES AND HERBS — TAP OR HOLD", Palette.C["cream2"], 5.0)
	SaveGame.save_run(self)


func _starting_resources() -> Dictionary:
	var start: Dictionary = GameData.economy().get("start", {})
	return {
		"wood": int(start.get("wood", 8)),
		"stone": int(start.get("stone", 4)),
		"berries": int(start.get("berries", 3)),
		"herbs": int(start.get("herbs", 2)),
	}


func _rules_slots_start() -> int:
	return int(GameData.difficulty().get("slots", {}).get("start", 2))


## Nights in one cycle, from `data/difficulty.json`.
func cycle_nights() -> int:
	return int(GameData.difficulty().get("cycles", {}).get("nights", 5))


## Camp upgrades unlock one tier per cycle, up to the configured ceiling. Cycle 1
## keeps the old cap of two.
func camp_tier_cap() -> int:
	var cycles: Dictionary = GameData.difficulty().get("cycles", {})
	var max_tier := int(cycles.get("max_camp_tier", 4))
	return mini(max_tier, 2 + (cycle - 1))


## What survives a cycle boundary: a quarter of each leftover pile, capped. It
## rewards banking materials without letting a hoard trivialize the next cycle.
func dawn_cache() -> Dictionary:
	var eco: Dictionary = GameData.economy()
	var ratio := float(eco.get("dawn_cache_ratio", 0.25))
	var cap := int(eco.get("dawn_cache_cap", 6))
	var cache := {}
	for kind in ["wood", "stone", "berries", "herbs"]:
		cache[kind] = mini(cap, int(floor(float(resources.get(kind, 0)) * ratio)))
	return cache


# --------------------------------------------------------------------------
# Build slots
# --------------------------------------------------------------------------

## Defenses standing on the map. A broken tower still occupies its slot until it
## is salvaged.
func slots_used() -> int:
	var used := 0
	for pad in world.pads:
		if pad.tower != null:
			used += 1
	return used


func has_free_slot() -> bool:
	return slots_used() < slots_total


## The single place a defense is bought. The pad menu, the balance harness and
## the debug flags all come through here, so no path can bypass the budget.
func try_build(type: String, pad) -> bool:
	if pad == null or pad.tower != null:
		return false
	if not has_free_slot():
		Audio.sfx("error")
		toast("NO FREE SLOT — SALVAGE A TOWER", Palette.C["eye"], 2.4)
		return false
	if not TowerData.DEFS.has(type):
		return false
	var def: Dictionary = TowerData.DEFS[type]
	if not TowerData.can_afford(resources, def["cost"]):
		Audio.sfx("error")
		toast("NOT ENOUGH MATERIALS", Palette.C["red"], 1.8)
		return false
	TowerData.pay(resources, def["cost"])
	Towers.create(self, type, pad)
	stats["towersBuilt"] += 1
	toast("%s BUILT" % def["name"], Palette.C["gold"], 2.2)
	return true


## Pay a slot award the first time a qualifying night is cleared. The same night
## replayed in a later cycle does not pay again, and the total is capped.
func award_slots_for_night(cleared_day: int) -> void:
	# JSON numbers arrive as floats, and Array.has is type-strict: compare as int.
	var qualifies := false
	for award_day in GameData.slot_awards():
		if int(award_day) == cleared_day:
			qualifies = true
			break
	if not qualifies or slot_awards_claimed.has(cleared_day):
		return
	slot_awards_claimed.append(cleared_day)
	var cap := int(GameData.difficulty().get("slots", {}).get("max", 5))
	if slots_total >= cap:
		return
	slots_total = mini(cap, slots_total + 1)
	toast("BUILD SLOT EARNED — %d TOTAL" % slots_total, Palette.C["gold"], 4.0)
	Audio.sfx("upgrade")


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
			if not try_resume():
				start_run()
		elif pressed("interact"):
			SaveGame.clear_run()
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
		if tutorial != null and pressed("skip_tutorial"):
			tutorial = null
			SaveGame.save_tutorial_done()
			toast("TUTORIAL SKIPPED", Palette.C["cream3"], 1.8)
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
	if phase == "night" and day >= 2 and day <= 4:
		# The Widow is watching before she arrives. A held pair of eyes reads
		# better than particles at 480x270.
		if not foreshadow.is_empty():
			foreshadow["life"] -= dt
			if foreshadow["life"] <= 0.0:
				foreshadow = {}
		else:
			foreshadow_timer -= dt
			if foreshadow_timer <= 0.0:
				foreshadow_timer = 7.0 + randf() * 4.0
				foreshadow = {
					"x": 40.0 + randf() * 400.0,
					"y": 40.0 if randf() < 0.5 else 232.0,
					"life": 2.6,
					"maxLife": 2.6,
				}
				if not hints.get("foreshadow", false):
					hints["foreshadow"] = true
					toast("SOMETHING WATCHES FROM THE TREES", Palette.C["purple4"], 3.0)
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
	if rowan != null and phase in ["day", "dusk", "dawn"]:
		rowan.update(dt)
		if phase == "day":
			_update_rowan_work(dt)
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
	if tutorial != null:
		tutorial.update(self)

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
	# Gathering and camp work are daylight verbs. Night keeps tower repair only.
	var day_or_dusk := phase == "day" or phase == "dusk"

	var best = null
	var best_d := INF

	if day_or_dusk:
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
	if day_or_dusk:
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
	if rowan != null and day_or_dusk and rowan.is_available():
		var rowan_dist := Util.dist(dog.x, dog.y, rowan.x, rowan.y)
		if rowan_dist < 26.0 and rowan_dist < best_d:
			best_d = rowan_dist
			best = {"kind": "rowan", "obj": rowan, "d": rowan_dist}

	if best == null:
		gatherTarget = null
		gatherProgress = 0.0
		return
	if best["kind"] == "node":
		var node = best["obj"]
		nearNode = node
		var label: String = RESOURCE_LABELS.get(node.type, String(node.type).to_upper())
		prompt = {"text": "E — GATHER %s" % label, "color": Palette.C["cream"]}
		# A tap commits the gather; the swing then finishes on its own while the
		# dog stays in reach. Holding E still works.
		var duration := 0.8 if node.type == "wood" else 0.65
		if pressed("interact") and gatherTarget != node:
			gatherTarget = node
			gatherProgress = 0.0
		if gatherTarget == node:
			gatherProgress += dt / duration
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
		if phase == "night" and pad.tower == null:
			prompt = {"text": "DEFENSES ARE SET AT DAY", "color": Palette.C["cream3"]}
			return
		if pad.tower == null and not has_free_slot():
			prompt = {"text": "NO FREE SLOT — SALVAGE A TOWER", "color": Palette.C["red"]}
		else:
			prompt = {
				"text": "E — REPAIR DEFENSE" if phase == "night" else (
					"E — MANAGE DEFENSE" if pad.tower != null else "E — BUILD DEFENSE"),
				"color": Palette.C["gold"] if pad.tower != null else Palette.C["cream"],
			}
		if pressed("interact"):
			open_pad_menu(pad)
		return

	if best["kind"] == "rowan":
		prompt = {
			"text": "E — SIR ROWAN'S ORDERS" if rowan_order == "" else "E — TODAY'S ORDER: " + rowan_order.to_upper(),
			"color": Palette.C["gold"],
		}
		if pressed("interact"):
			open_rowan_menu()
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
		if tutorial == null:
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
	_apply_rowan_order()
	phase = "dusk"
	phaseTime = duskLength
	Events.phase_changed.emit(phase)
	skipHold = 0.0
	show_banner("DUSK", night_name(), 2.8)
	Audio.sfx("wave")
	toast("NIGHTFALL INCOMING — %s" % night_name(), Palette.C["orange"], 3.0)
	for pad in world.pads:
		if pad.tower != null:
			Particles.spawn_ring(self, pad.x, pad.y, Palette.C["purple4"], 18, 50, 0.5)


func begin_night() -> void:
	if phase != "dusk":
		return
	phase = "night"
	phaseTime = 0.0
	Events.phase_changed.emit(phase)
	waveRunner = WaveRunner.new(day, cycle)
	if rowan != null:
		rowan.sleep()
	Audio.set_night(true)
	toast("SURVIVE %s — THE TENT MUST HOLD" % night_name(), Palette.C["cream2"], 4.0)
	toast("NIGHTFALL — REPAIRS ONLY", Palette.C["orange"], 4.0)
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
	show_banner("SUNRISE", "NIGHT %d SURVIVED" % day, 4.0, 1)
	total_nights += 1
	award_slots_for_night(day)
	var clear: Dictionary = GameData.economy().get("clear", {})
	var bonus_wood := int(clear.get("wood_base", 8)) + day * int(clear.get("wood_per_night", 2))
	var bonus_stone := int(clear.get("stone_base", 6)) + day * int(clear.get("stone_per_night", 1))
	var bonus_berries := int(clear.get("berries", 2))
	var bonus_herbs := int(clear.get("herbs", 2))
	resources["wood"] += bonus_wood
	resources["stone"] += bonus_stone
	resources["berries"] += bonus_berries
	resources["herbs"] += bonus_herbs
	toast("SALVAGE: +%d WOOD  +%d STONE  +%d HERBS" % [bonus_wood, bonus_stone, bonus_herbs], Palette.C["cream"], 4.5)
	if day >= 2 and day <= 4 and rowan_last_order != "":
		toast("WEB STRANDS CURL AROUND THE CAMP — SIR ROWAN FINISHED HIS %s" % rowan_last_order.to_upper(), Palette.C["purple4"], 4.0)
	dog.hp = dog.effective_max_hp(self)
	world.tent.hp = minf(world.tent.maxHp, world.tent.hp + 22.0)
	victoryPending = day >= cycle_nights()
	cycle_pending = victoryPending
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
	if cycle_pending:
		_begin_new_cycle()
		return
	day += 1
	rowan_order = ""
	rowan_gain = {}
	next_wave_preview = ""
	foreshadow = {}
	foreshadow_timer = 0.0
	dog.bonus_hp = 0.0
	if rowan != null:
		rowan.reset()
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
	SaveGame.save_run(self)


## Close out a cycle and open the next. What carries over is deliberate: the
## camp's own upgrades and the earned build slots survive; defenses, materials
## and the day counter start again, with a quarter of the leftover stock.
func _begin_new_cycle() -> void:
	cycle += 1
	cycle_pending = false
	victoryPending = false

	# Dismantle the defenses at half value; everything banked now is subject to
	# the same dawn cache as the rest of the stock.
	for pad in world.pads:
		if pad.tower == null:
			continue
		for key in pad.tower.spent.keys():
			var refund := int(floor(float(pad.tower.spent[key]) * 0.5))
			resources[key] = int(resources.get(key, 0)) + refund
		pad.tower = null
	var cache := dawn_cache()
	resources = _starting_resources()
	for key in cache.keys():
		resources[key] += int(cache[key])

	# The tent keeps its upgrades but is rebuilt to full at the new cycle.
	world.tent.maxHp = WorldLayout.TENT_MAX_HP + 40.0 * int(upgrades.get("tent", 0))
	world.tent.hp = world.tent.maxHp
	dog.bonus_hp = 0.0
	dog.ko = 0.0
	dog.x = WorldLayout.SPAWN_DOG.x
	dog.y = WorldLayout.SPAWN_DOG.y
	dog.hp = dog.effective_max_hp(self)

	day = 1
	phase = "day"
	phaseTime = dayLength
	rowan_order = ""
	rowan_last_order = ""
	rowan_streak = 0
	rowan_gain = {}
	next_wave_preview = ""
	foreshadow = {}
	foreshadow_timer = 0.0
	if rowan != null:
		rowan.reset()
	enemies = []
	projectiles = []
	pickups = []
	particles = []
	floaters = []
	waveRunner = null
	menu = null
	banner = null
	prompt = null
	skipHold = 0.0
	for node in world.nodes:
		node.charges = node.maxCharges
		node.shake = 0.0
	for c in world.critters:
		c.alive = true
		c.hp = 2
		c.x = c.homeX
		c.y = c.homeY
		c.respawn = 0.0

	Events.phase_changed.emit(phase)
	capture_checkpoint()
	show_banner("CYCLE %d" % cycle, "THE FOREST GROWS STRONGER", 4.0, 1)
	toast("THE WIDOW REMEMBERS. EVERY NIGHT IS WORSE NOW.", Palette.C["purple4"], 5.0)
	Audio.sfx("upgrade")
	SaveGame.save_run(self)


## Snapshot the first morning of a cycle. A tent loss inside the cycle rewinds
## here instead of ending the run.
func capture_checkpoint() -> void:
	checkpoint = {
		"cycle": cycle,
		"total_nights": total_nights,
		"day": day,
		"resources": resources.duplicate(),
		"upgrades": upgrades.duplicate(),
		"slots_total": slots_total,
		"slot_awards_claimed": slot_awards_claimed.duplicate(),
		"dog": {"x": dog.x, "y": dog.y, "hp": dog.effective_max_hp(self)},
		"tent_hp": world.tent.hp,
		"tent_max_hp": world.tent.maxHp,
	}


## Rewind to the checkpoint. Returns false when there is none, so the caller can
## fall through to the real game over.
func restore_checkpoint() -> bool:
	if checkpoint.is_empty() or _restoring_checkpoint:
		return false
	_restoring_checkpoint = true

	# Whatever is mid-update must stop: the caller's loop still holds the old
	# array, so mark every enemy dead before swapping it out.
	for e in enemies:
		e.dead = true
	enemies = []
	projectiles = []
	pickups = []
	particles = []
	floaters = []

	cycle = int(checkpoint.get("cycle", cycle))
	total_nights = int(checkpoint.get("total_nights", total_nights))
	slots_total = int(checkpoint.get("slots_total", slots_total))
	slot_awards_claimed = []
	for award_day in checkpoint.get("slot_awards_claimed", []):
		slot_awards_claimed.append(int(award_day))
	resources = (checkpoint.get("resources", resources) as Dictionary).duplicate()
	upgrades = (checkpoint.get("upgrades", upgrades) as Dictionary).duplicate()
	world.tent.maxHp = float(checkpoint.get("tent_max_hp", world.tent.maxHp))
	world.tent.hp = float(checkpoint.get("tent_hp", world.tent.maxHp))
	for pad in world.pads:
		pad.tower = null

	var d: Dictionary = checkpoint.get("dog", {})
	dog.x = float(d.get("x", WorldLayout.SPAWN_DOG.x))
	dog.y = float(d.get("y", WorldLayout.SPAWN_DOG.y))
	dog.ko = 0.0
	dog.bonus_hp = 0.0
	dog.hp = dog.effective_max_hp(self)

	day = int(checkpoint.get("day", 1))
	phase = "day"
	phaseTime = dayLength
	cycle_pending = false
	victoryPending = false
	rowan_order = ""
	rowan_last_order = ""
	rowan_streak = 0
	rowan_gain = {}
	next_wave_preview = ""
	foreshadow = {}
	foreshadow_timer = 0.0
	if rowan != null:
		rowan.reset()
	for node in world.nodes:
		node.charges = node.maxCharges
		node.shake = 0.0
	waveRunner = null
	menu = null
	prompt = null
	paused = false
	skipHold = 0.0

	_restoring_checkpoint = false
	Events.phase_changed.emit(phase)
	show_banner("THE CYCLE REWINDS", "CYCLE %d — DAY %d" % [cycle, day], 4.0, 1)
	toast("THE CAMP FALLS. YOU WAKE AT THE CYCLE'S DAWN.", Palette.C["cream3"], 5.0)
	SaveGame.save_run(self)
	return true


## Restore the last mid-run save, if it is usable. Returns false when there is
## nothing to resume so the caller can start a fresh run.
func try_resume() -> bool:
	var data := SaveGame.load_run()
	if data.is_empty():
		return false
	return restore_run(data)


func restore_run(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	dayLength = float(GameData.economy().get("day_length", dayLength))
	cycle = int(data.get("cycle", 1))
	total_nights = int(data.get("total_nights", int(data.get("day", 1))))
	slots_total = int(data.get("slots_total", _rules_slots_start()))
	# JSON numbers arrive as floats, so normalise the claimed nights to int.
	slot_awards_claimed = []
	for award_day in data.get("slot_awards_claimed", []):
		slot_awards_claimed.append(int(award_day))
	cycle_pending = false
	checkpoint = (data.get("checkpoint", {}) as Dictionary).duplicate(true)
	world_seed = int(data.get("world_seed", 11))
	world = GameWorld.create(world_seed)
	var d: Dictionary = data.get("dog", {})
	dog = Dog.new(float(d.get("x", WorldLayout.SPAWN_DOG.x)), float(d.get("y", WorldLayout.SPAWN_DOG.y)))
	dog.hp = float(d.get("hp", dog.maxHp))
	dog.weaponLevel = int(d.get("weapon_level", 0))
	dog.armorLevel = int(d.get("armor_level", 0))
	rowan = Rowan.new()
	var r: Dictionary = data.get("rowan", {})
	rowan_order = String(r.get("order", ""))
	rowan_last_order = String(r.get("last_order", ""))
	rowan_streak = int(r.get("streak", 0))
	rowan_gain = (r.get("gain", {}) as Dictionary).duplicate()
	if not r.is_empty():
		rowan.x = float(r.get("x", rowan.x))
		rowan.y = float(r.get("y", rowan.y))
		rowan.order = rowan_order
		rowan.state = String(r.get("state", "idle"))
		rowan.work_time = float(r.get("work_time", 0.0))
		rowan.work_ticks = int(r.get("work_ticks", 0))
		rowan.facing = int(r.get("facing", 1))
	next_wave_preview = ""
	foreshadow = {}
	foreshadow_timer = 0.0
	dog.bonus_hp = 0.0
	resources = data.get("resources", resources).duplicate()
	upgrades = data.get("upgrades", upgrades).duplicate()
	world.tent.maxHp = float(data.get("tent_max_hp",
		WorldLayout.TENT_MAX_HP + 40.0 * int(upgrades.get("tent", 0))))
	world.tent.hp = minf(world.tent.maxHp, float(data.get("tent_hp", world.tent.maxHp)))
	for t in data.get("towers", []):
		var pad = world.pads[int(t["pad"])]
		var tower := Tower.new(String(t["type"]), pad)
		tower.level = int(t.get("level", 1))
		var stats: Dictionary = TowerData.DEFS[tower.type]["levels"][tower.level - 1]
		tower.maxHp = stats["hp"]
		tower.hp = float(t.get("hp", tower.maxHp))
		tower.spent = t.get("spent", {}).duplicate()
		tower.broken = bool(t.get("broken", false))
		if tower.broken:
			tower.hp = 0.0
		pad.tower = tower
	day = int(data.get("day", 1))
	phase = "day"
	phaseTime = dayLength
	enemies = []
	projectiles = []
	pickups = []
	particles = []
	floaters = []
	waveRunner = null
	menu = null
	tutorial = null
	banner = null
	prompt = null
	Events.phase_changed.emit(phase)
	toast("CAMP RESUMED — DAY %d" % day, Palette.C["cream"], 3.0)
	return true


func damage_tent(amount: float) -> void:
	world.tent.hp -= amount
	if world.tent.hp <= 0.0:
		world.tent.hp = 0.0
		# From cycle 2 on there is real progress to protect: rewind instead of
		# ending the run. Cycle 1 has no checkpoint, so it plays for keeps.
		if not restore_checkpoint():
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
	if phase == "night":
		return _night_pad_menu(pad, keep_index)
	var options: Array = []
	if pad.tower == null:
		if not has_free_slot():
			options.append({
				"label": "NO FREE SLOT",
				"desc": "SALVAGE A DEFENSE TO FREE ONE",
				"icon": "shield",
			})
		else:
			for type in TowerData.ORDER:
				var def: Dictionary = TowerData.DEFS[type]
				var opt := {
					"label": def["name"],
					"desc": def["desc"],
					"cost": def["cost"],
					"icon": "sword" if type == "arrow" else ("herbs" if type == "bramble" else ("fire" if type == "brazier" else "shield")),
				}
				opt["action"] = func() -> bool:
					if not try_build(type, pad):
						return false
					menu = null
					return true
				options.append(opt)
	else:
		var tower: Tower = pad.tower
		var def: Dictionary = TowerData.DEFS[tower.type]
		if tower.broken:
			var rebuild_cost := Towers.repair_cost(tower)
			var repair_broken := {
				"label": "REPAIR DEFENSE",
				"desc": "RESTORE FULL STRUCTURE",
				"cost": rebuild_cost,
				"icon": "shield",
			}
			repair_broken["action"] = func() -> bool:
				if not TowerData.can_afford(resources, rebuild_cost):
					return false
				var ok := Towers.repair(self, pad)
				if ok:
					toast("%s REPAIRED" % def["name"], Palette.C["gold"], 2.0)
					refresh_menu()
				return ok
			options.append(repair_broken)
		else:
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
		"subtitle": ("BROKEN" if pad.tower.broken else TowerData.DEFS[pad.tower.type]["name"]) if pad.tower != null else "CHOOSE A DEFENSE",
		"options": options,
		"index": mini(keep_index, maxi(0, options.size() - 1)),
		"pad": pad,
	}


## Night keeps the pad useful for repair only: no building, upgrading or salvage.
## Rows carry `night_ok` so `execute_menu_option` can refuse anything else.
func _night_pad_menu(pad, keep_index: int) -> Dictionary:
	var options: Array = []
	var tower: Tower = pad.tower
	if tower != null:
		var def: Dictionary = TowerData.DEFS[tower.type]
		if tower.broken:
			var rebuild_cost := Towers.repair_cost(tower)
			var repair_broken := {
				"label": "REPAIR DEFENSE",
				"desc": "RESTORE FULL STRUCTURE",
				"cost": rebuild_cost,
				"icon": "shield",
				"night_ok": true,
			}
			repair_broken["action"] = func() -> bool:
				if not TowerData.can_afford(resources, rebuild_cost):
					return false
				var ok := Towers.repair(self, pad)
				if ok:
					toast("%s REPAIRED" % def["name"], Palette.C["gold"], 2.0)
					refresh_menu()
				return ok
			options.append(repair_broken)
		elif tower.hp < tower.maxHp:
			var cost := {"wood": 4, "stone": 2}
			var repair_opt := {
				"label": "REPAIR DEFENSE",
				"desc": "RESTORE 45 STRUCTURE",
				"cost": cost,
				"icon": "shield",
				"night_ok": true,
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
	if options.is_empty():
		options.append({
			"label": "NOTHING TO REPAIR",
			"desc": "DEFENSES ARE SET DURING THE DAY",
		})
	return {
		"kind": "pad",
		"title": "REPAIR" if tower != null else "DEFENSE",
		"subtitle": ("BROKEN" if tower.broken else TowerData.DEFS[tower.type]["name"]) if tower != null else "SET AT DAY",
		"options": options,
		"index": mini(keep_index, maxi(0, options.size() - 1)),
		"pad": pad,
	}


## The multiplier the current order will pay, including a repeat penalty.
func _rowan_multiplier() -> float:
	var streak := rowan_streak
	if rowan_order == rowan_last_order:
		streak = mini(rowan_streak + 1, ROWAN_MULT.size() - 1)
	return float(ROWAN_MULT[streak])


## Split an integer total across `ticks` instalments without losing or gaining
## a unit: the shares are `floor(total*(i+1)/ticks) - floor(total*i/ticks)`.
static func _rowan_share(total: int, ticks: int, index: int) -> int:
	var a := int(floor(float(total) * float(index) / float(ticks)))
	var b := int(floor(float(total) * float(index + 1) / float(ticks)))
	return b - a


## Pay one instalment of Sir Rowan's gathering while he is visibly working.
func _pay_rowan_tick(index: int) -> void:
	var def: Dictionary = GameData.rowan_orders.get("gather", {})
	if def.is_empty():
		return
	var mul := _rowan_multiplier()
	var ticks := maxi(1, int(def.get("ticks", 3)))
	var wood := _rowan_share(roundi(float(def.get("wood", 0)) * mul), ticks, index)
	var stone := _rowan_share(roundi(float(def.get("stone", 0)) * mul), ticks, index)
	if wood <= 0 and stone <= 0:
		return
	resources["wood"] += wood
	resources["stone"] += stone
	rowan_gain["wood"] = int(rowan_gain.get("wood", 0)) + wood
	rowan_gain["stone"] = int(rowan_gain.get("stone", 0)) + stone
	var text := ""
	if wood > 0:
		text += "+%d WOOD" % wood
	if stone > 0:
		text += (" " if text != "" else "") + "+%d STONE" % stone
	Particles.spawn_text(self, text, rowan.x, rowan.y - 30.0, Palette.C["gold"], {"scale": 1})
	Particles.spawn_particles(self, rowan.x, rowan.y - 10.0, 6, {
		"colors": [Palette.C["brown3"], Palette.C["gold2"], Palette.C["cream3"]],
		"speed": 32,
		"gravity": 60,
		"life": 0.45,
		"size": 1,
	})
	Audio.sfx("gather")


## Deliver gather instalments as Rowan works, so the day shows progress instead
## of one invisible payout at dusk.
func _update_rowan_work(_dt: float) -> void:
	if rowan_order != "gather" or rowan == null or rowan.state != "working":
		return
	var def: Dictionary = GameData.rowan_orders.get("gather", {})
	var tick := maxf(0.1, float(def.get("tick", 2.5)))
	var ticks := maxi(1, int(def.get("ticks", 3)))
	while rowan.work_ticks < ticks and rowan.work_time >= float(rowan.work_ticks + 1) * tick:
		_pay_rowan_tick(rowan.work_ticks)
		rowan.work_ticks += 1


## Apply Sir Rowan's order at dusk, with diminishing returns for repeats.
## Gathering already paid during the day is not paid again.
func _apply_rowan_order() -> void:
	var already_paid: Dictionary = rowan_gain.duplicate()
	rowan_gain = {}
	if rowan_order == "" or not GameData.rowan_orders.has(rowan_order):
		return
	if rowan_order == rowan_last_order:
		rowan_streak = mini(rowan_streak + 1, ROWAN_MULT.size() - 1)
	else:
		rowan_streak = 0
	rowan_last_order = rowan_order
	var mul: float = ROWAN_MULT[rowan_streak]
	var def: Dictionary = GameData.rowan_orders[rowan_order]
	match rowan_order:
		"gather":
			var total_wood := roundi(float(def["wood"]) * mul)
			var total_stone := roundi(float(def["stone"]) * mul)
			var wood := maxi(0, total_wood - int(already_paid.get("wood", 0)))
			var stone := maxi(0, total_stone - int(already_paid.get("stone", 0)))
			resources["wood"] += wood
			resources["stone"] += stone
			rowan_gain = {"wood": total_wood, "stone": total_stone}
		"fortify":
			var heal := roundi(float(def["tent"]) * mul)
			world.tent.hp = minf(world.tent.maxHp, world.tent.hp + heal)
			rowan_gain = {"tent": heal}
		"scout":
			next_wave_preview = _preview_text()
			rowan_gain = {"scout": mul > 0.0}
		"rest":
			var bonus := roundi(float(def["dog_hp"]) * mul)
			dog.bonus_hp = bonus
			rowan_gain = {"dog_hp": bonus}
	if mul <= 0.0:
		toast("SIR ROWAN IS TIRED OF %s" % rowan_order.to_upper(), Palette.C["cream3"], 3.0)


func _preview_text() -> String:
	var preview := WaveRunner.new(day, cycle)
	if preview.waves.is_empty():
		return ""
	return "SCOUT: " + preview.wave_subtitle(preview.waves[0]["groups"])


func open_rowan_menu() -> void:
	menu = build_rowan_menu()
	Audio.sfx("ui")


func build_rowan_menu(keep_index: int = 0) -> Dictionary:
	var options: Array = []
	var chosen := rowan_order != ""
	for key in ["gather", "fortify", "scout", "rest"]:
		var def: Dictionary = GameData.rowan_orders[key]
		var opt := {
			"label": String(def["label"]),
			"desc": String(def["desc"]),
		}
		if chosen:
			opt["desc"] = "CHOSEN FOR TODAY" if key == rowan_order else "ALREADY ORDERED"
		else:
			opt["action"] = func() -> bool:
				rowan_order = String(key)
				var t: Array = GameData.rowan_orders[rowan_order]["target"]
				rowan.assign(rowan_order, Vector2(float(t[0]), float(t[1])))
				toast("SIR ROWAN: %s" % rowan_order.to_upper(), Palette.C["gold"], 2.5)
				menu = null
				return true
		options.append(opt)
	return {
		"kind": "rowan",
		"title": "SIR ROWAN'S ORDERS",
		"subtitle": "ONE PER DAY",
		"options": options,
		"index": mini(keep_index, options.size() - 1),
	}


func open_camp_menu() -> void:
	if phase == "night":
		toast("CAMP WORK IS FOR DAYLIGHT", Palette.C["cream3"], 2.0)
		return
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

	var tier_cap := camp_tier_cap()
	if u["tent"] < tier_cap:
		var cost := {"wood": 14 + u["tent"] * 8, "stone": 6 + u["tent"] * 4}
		var reinforce := {
			"label": "REINFORCE TENT",
			"desc": "+40 MAX TENT HP  ·  FULLY REPAIRS",
			"cost": cost,
			"level": "LV %d/%d" % [u["tent"] + 1, tier_cap],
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

	if u["weapon"] < tier_cap:
		var cost := {"stone": 10 + u["weapon"] * 8, "wood": 4 + u["weapon"] * 4}
		var sharpen := {
			"label": "SHARPEN THE BLADE",
			"desc": "SIR PIP BITES HARDER (+4 DAMAGE)",
			"cost": cost,
			"level": "LV %d/%d" % [u["weapon"] + 1, tier_cap],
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

	if u["armor"] < tier_cap:
		var cost := {"stone": 8 + u["armor"] * 8, "herbs": 2}
		var armor := {
			"label": "REINFORCE ARMOR",
			"desc": "+18 MAX HP  ·  REDUCES DAMAGE TAKEN",
			"cost": cost,
			"level": "LV %d/%d" % [u["armor"] + 1, tier_cap],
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

	if u["fire"] < tier_cap:
		var cost := {"wood": 10 + u["fire"] * 6, "stone": 4 + u["fire"] * 4}
		var stoke := {
			"label": "STOKE THE CAMPFIRE",
			"desc": "MORE LIGHT  ·  +12% DEFENSE DAMAGE",
			"cost": cost,
			"level": "LV %d/%d" % [u["fire"] + 1, tier_cap],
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
	if phase == "night" and not bool(opt.get("night_ok", false)):
		Audio.sfx("error")
		toast("NIGHTFALL — REPAIRS ONLY", Palette.C["orange"], 2.0)
		return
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

## `emphasis` 0 is the compact one-line banner used for waves, day and dusk;
## 1 keeps the large treatment for milestone moments (dawn, boss, cycle).
func show_banner(title: String, sub: String, duration: float = 3.0, emphasis: int = 0) -> void:
	banner = {
		"title": title, "sub": sub, "life": duration, "maxLife": duration,
		"emphasis": emphasis,
	}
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


func night_def() -> Dictionary:
	return GameData.nights.get(str(day), {})


func night_name() -> String:
	var def := night_def()
	if def.is_empty():
		return "NIGHT %d" % day
	return String(def["name"])


func darkness() -> float:
	match phase:
		"title":
			return 0.52
		"day":
			return 0.0
		"dusk":
			return 0.74 * (1.0 - phaseTime / duskLength)
		"night":
			return float(night_def().get("darkness", 0.8))
		"dawn":
			return 0.55 * clampf(phaseTime / dawnLength, 0.0, 1.0)
		"gameover":
			return 0.72
		"win":
			return 0.1
		_:
			return 0.0
