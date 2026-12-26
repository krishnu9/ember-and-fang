class_name Game
extends RefCounted
## The whole game state and update loop (game.js).
##
## Rendering lives in GameView. Everything the original kept on `Game` is kept
## here with the same names and numbers, so balancing stays identical.

const RESOURCE_LABELS := {"wood": "WOOD", "stone": "STONE", "berries": "BERRIES", "herbs": "HERBS"}
## How close the dog must stand to a marked build spot for it to be selected.
const PLACEMENT_REACH := 14.0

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
## Delayed dash strikes from Echo Step. Queued on Game and ticked here so they
## survive any update order, and they never outlive a rewound night.
var echoes: Array = []
var pickups: Array = []
## Monotonic id for spawned pickups. `WorldView` uses it as the R9 sort id.
var _next_pickup_uid: int = 0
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
## True while the player is marking buildable ground with B.
var placing: bool = false
## The build spot under the dog while placing, or null when none is in reach.
var placement_spot = null
var gatherProgress: float = 0.0
var gatherTarget = null
## True once a held gather ran a node dry: the chain will not restart until the
## player lets go of E.
var gather_hold_blocked: bool = false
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

## Which mode this run plays: "campaign" or "endless" (The Long Night, ADR-0005).
var mode: String = "campaign"
## Endless only: waves finished before the current watch.
var wave_offset: int = 0
## Endless only: `{hp, dmg, speed}` multipliers for the current wave. Empty means
## campaign scaling from `day` and `cycle`.
var enemy_scale: Dictionary = {}
## Endless only: Widows slain this run; raises the camp tier cap.
var widow_kills: int = 0
## Endless only: what the current camp holds (cards, pick taken), saved with the run.
var camp_state: Dictionary = {}
## Cycle-start snapshot used to rewind a tent loss.
var checkpoint: Dictionary = {}

## Fang Marks held this run, id -> stacks. Reset at every cycle rollover except
## for the Widow signatures.
var marks: Dictionary = {}
## The cycle whose first Widow kill opened her signature; 0 means never.
var widow_claimed_cycle: int = 0
## False for the balance control: the night loop is unchanged, but the merchant
## never offers a mark, so a run can be measured with no build at all.
var marks_enabled: bool = true

## The merchant's current day's Fang Mark offers, seeded per day and persisted.
var merchant_offers: Array = []
## The day and cycle the offers were seeded for, so a reload cannot re-roll them.
var merchant_offers_day: int = 0
var merchant_offers_cycle: int = 0
## Days in this cycle whose single purchase has already been spent.
var merchant_purchased_days: Array = []

## Guards `restore_checkpoint` against re-entering itself from a save.
var _restoring_checkpoint: bool = false

# --- Per-frame input (filled by Main) ------------------------------------
var mouse := {"x": 240.0, "y": 135.0, "inside": false, "down": false, "clicked": false}
## Tests and future cutscenes can disable player input without changing state.
var input_enabled: bool = true


## Allocates the next pickup sort id (R9). The spawner stores it under `"uid"`
## and `WorldView` reads that key for the depth pass. Reaches zero only when a
## run reset clears `pickups`.
func alloc_pickup_uid() -> int:
	var uid := _next_pickup_uid
	_next_pickup_uid += 1
	return uid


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
	echoes = []
	_next_pickup_uid = 0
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
	placing = false
	placement_spot = null
	prompt = null
	gatherProgress = 0.0
	gatherTarget = null
	gather_hold_blocked = false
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
	mode = "campaign"
	wave_offset = 0
	enemy_scale = {}
	widow_kills = 0
	camp_state = {}
	checkpoint = {}
	marks = {}
	widow_claimed_cycle = 0
	marks_enabled = true
	merchant_offers = []
	merchant_offers_day = 0
	merchant_offers_cycle = 0
	merchant_purchased_days = []
	paused = false


func fresh_stats() -> Dictionary:
	return {"kills": 0, "gathered": 0, "towersBuilt": 0, "dashes": 0, "drops": 0,
		"repaired": 0, "byType": {}}


## Begin a fresh run in `p_mode`, "campaign" or "endless".
func start_run(p_mode := "campaign") -> void:
	if not _mode_available(p_mode):
		return
	mode = p_mode
	SaveGame.save_last_mode(mode)
	wave_offset = 0
	enemy_scale = {}
	widow_kills = 0
	camp_state = {}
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
	dayLength = _day_length()
	resources = _starting_resources()
	upgrades = {"weapon": 0, "armor": 0, "fire": 0, "tent": 0}
	enemies = []
	projectiles = []
	echoes = []
	_next_pickup_uid = 0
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
	placing = false
	placement_spot = null
	prompt = null
	gatherProgress = 0.0
	gatherTarget = null
	gather_hold_blocked = false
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
	marks = {}
	widow_claimed_cycle = 0
	marks_enabled = true
	merchant_offers = []
	merchant_offers_day = 0
	merchant_offers_cycle = 0
	merchant_purchased_days = []
	paused = false
	Audio.set_night(false)
	if tutorial == null:
		toast("E BESIDE TREES, ROCKS, BUSHES AND HERBS — TAP OR HOLD", Palette.C["cream2"], 5.0)
	PlayLog.event("run_start", {
		"seed": world_seed,
		"slots": slots_total,
		"tutorial": tutorial != null,
		"stock": _stock_line(),
	})
	SaveGame.save_run(self)


## The Long Night refuses to start on a bad data table; it never borrows the
## campaign's waves.
func _mode_available(p_mode: String) -> bool:
	GameData.ensure_loaded()
	if p_mode != "endless" or GameData.endless_error == "":
		return true
	push_error("The Long Night is unavailable: %s" % GameData.endless_error)
	toast("THE LONG NIGHT IS UNAVAILABLE", Palette.C["red"], 4.0)
	return false


func _day_length() -> float:
	if mode == "endless":
		return float(GameData.endless()["last_daylight"])
	return float(GameData.economy().get("day_length", dayLength))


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
	# The Long Night has no cycles: each of the first two Widows opens a tier.
	if mode == "endless":
		return mini(max_tier, 2 + mini(2, widow_kills))
	return mini(max_tier, 2 + (cycle - 1))


## What survives a cycle boundary: a quarter of each leftover pile, capped. It
## rewards banking materials without letting a hoard trivialize the next cycle.
func dawn_cache() -> Dictionary:
	var eco: Dictionary = GameData.economy()
	var ratio := float(eco.get("dawn_cache_ratio", 0.25))
	var cap := int(eco.get("dawn_cache_cap", 6))
	var cache := {}
	for kind in ["wood", "stone", "berries", "herbs"]:
		var amount := int(floor(float(resources.get(kind, 0)) * ratio))
		cache[kind] = clampi(amount, 0, maxi(0, cap))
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
		PlayLog.event("build_refused", {"type": type, "reason": "pad_taken"})
		return false
	if not has_free_slot():
		PlayLog.event("build_refused", {"type": type, "reason": "no_free_slot",
			"slots": "%d/%d" % [slots_used(), slots_total]})
		Audio.sfx("error")
		toast("NO FREE SLOT — SALVAGE A TOWER", Palette.C["eye"], 2.4)
		return false
	if not TowerData.DEFS.has(type):
		PlayLog.event("build_refused", {"type": type, "reason": "unknown_type"})
		return false
	var def: Dictionary = TowerData.DEFS[type]
	if not TowerData.can_afford(resources, def["cost"]):
		PlayLog.event("build_refused", {"type": type, "reason": "cannot_afford",
			"cost": def["cost"], "stock": _stock_line()})
		Audio.sfx("error")
		toast("NOT ENOUGH MATERIALS", Palette.C["red"], 1.8)
		return false
	TowerData.pay(resources, def["cost"])
	Towers.create(self, type, pad)
	stats["towersBuilt"] += 1
	PlayLog.event("build", {"type": type, "cost": def["cost"], "at": Vector2(pad.x, pad.y),
		"slots": "%d/%d" % [slots_used(), slots_total], "stock": _stock_line()})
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
	PlayLog.event("slot_award", {"after_night": cleared_day, "slots": slots_total})
	toast("BUILD SLOT EARNED — %d TOTAL" % slots_total, Palette.C["gold"], 4.0)
	Audio.sfx("upgrade")


# --------------------------------------------------------------------------
# Placement
# --------------------------------------------------------------------------

## True when no existing pad stands within `WorldLayout.PAD_SPACING` of `spot`.
func spot_is_clear(spot: Vector2) -> bool:
	for pad in world.pads:
		if Util.dist(spot.x, spot.y, pad.x, pad.y) < WorldLayout.PAD_SPACING:
			return false
	return true


## Enter placement mode. Only the day and dusk allow it, and never while a menu
## is open, while paused, or with no free slot. Returns true when it started.
func begin_placement() -> bool:
	if not phase in ["day", "dusk", "camp"]:
		PlayLog.event("place_refused", {"reason": "phase", "phase": phase})
		return false
	if menu != null or paused or not has_free_slot():
		var why := "menu" if menu != null else ("paused" if paused else "no_free_slot")
		PlayLog.event("place_refused", {"reason": why, "slots": "%d/%d" % [slots_used(), slots_total]})
		return false
	placing = true
	PlayLog.event("place_begin")
	update_placement()
	return true


## Leave placement mode and hide the markers and prompt.
func cancel_placement() -> void:
	if placing:
		PlayLog.event("place_cancel")
	placing = false
	placement_spot = null
	prompt = null


## Pick the nearest free build spot within reach of the dog and offer it. Called
## every frame while placing; E opens the tower menu on the selected spot.
func update_placement(_dt: float = 0.0) -> void:
	gatherTarget = null
	gatherProgress = 0.0
	placement_spot = null
	var best_d := PLACEMENT_REACH
	for spot in world.build_spots:
		if not spot_is_clear(spot):
			continue
		var d := Util.dist(dog.x, dog.y, spot.x, spot.y)
		if d <= best_d:
			best_d = d
			placement_spot = spot
	if placement_spot == null:
		prompt = {"text": "MOVE TO A MARKED SPOT", "color": Palette.C["cream3"]}
		return
	prompt = {"text": "E — BUILD HERE", "color": Palette.C["cream"]}
	if pressed("interact"):
		open_placement_menu()


## Append a pad at `spot` and pay for the defense through `try_build`. Placing
## itself is free; a failed build erases the pad it just made.
func try_place_build(type: String, spot) -> bool:
	if phase == "night":
		PlayLog.event("build_refused", {"type": type, "reason": "night"})
		toast("DEFENSES ARE SET AT DAY", Palette.C["cream3"], 2.0)
		return false
	if not (spot is Vector2) or not world.build_spots.has(spot):
		PlayLog.event("build_refused", {"type": type, "reason": "not_buildable", "at": spot})
		Audio.sfx("error")
		toast("CANNOT BUILD THERE", Palette.C["red"], 1.8)
		return false
	if not spot_is_clear(spot):
		PlayLog.event("build_refused", {"type": type, "reason": "occupied", "at": spot})
		Audio.sfx("error")
		toast("CANNOT BUILD THERE", Palette.C["red"], 1.8)
		return false
	if not has_free_slot():
		PlayLog.event("build_refused", {"type": type, "reason": "no_free_slot",
			"slots": "%d/%d" % [slots_used(), slots_total]})
		Audio.sfx("error")
		toast("NO FREE SLOT — SALVAGE A TOWER", Palette.C["eye"], 2.4)
		return false
	var pad := GameWorld.Pad.new(spot.x, spot.y)
	world.pads.append(pad)
	if not try_build(type, pad):
		world.pads.erase(pad)
		return false
	if phase == "camp":
		SaveGame.save_run(self)
	return true


func open_placement_menu() -> void:
	if placement_spot == null:
		return
	menu = build_placement_menu()
	_log_menu_open()
	Audio.sfx("ui")


## The tower rows for the spot under the dog. Choosing one builds there and
## leaves placement mode.
func build_placement_menu(keep_index: int = 0) -> Dictionary:
	var options := _tower_build_options(func(type: String) -> bool:
		if not try_place_build(type, placement_spot):
			return false
		cancel_placement()
		return true)
	return {
		"kind": "place",
		"title": "BUILD DEFENSE",
		"subtitle": "CHOOSE A DEFENSE",
		"options": options,
		"index": mini(keep_index, maxi(0, options.size() - 1)),
	}


## The four tower rows, shared by placement and the built-pad menu so the two
## can never drift apart. `build` receives the tower type and returns true once
## the tower has been paid for and stands.
func _tower_build_options(build: Callable) -> Array:
	var options: Array = []
	for type in TowerData.ORDER:
		var def: Dictionary = TowerData.DEFS[type]
		var opt := {
			"label": def["name"],
			"desc": def["desc"],
			"cost": def["cost"],
			"icon": "sword" if type == "arrow" else ("herbs" if type == "bramble" else ("fire" if type == "brazier" else "shield")),
		}
		opt["action"] = func() -> bool:
			if not build.call(type):
				return false
			menu = null
			return true
		options.append(opt)
	return options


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
		PlayLog.event("mute", {"muted": muted})
		toast("SOUND MUTED (M)" if muted else "SOUND ON (M)", Palette.C["cream3"], 1.6)

	if phase == "title":
		update_ambient(dt)
		Audio.set_night(false)
		dog.moving = false
		if pressed("confirm") or mouse["clicked"]:
			if mode == "endless" and SaveGame.has_run(mode):
				if not try_resume(mode):
					# Keep the file: only E throws a Long Night away.
					toast("SAVE UNREADABLE — E STARTS A NEW RUN", Palette.C["red"], 4.0)
			elif not try_resume(mode):
				start_run(mode)
		elif pressed("interact") and _mode_available(mode):
			SaveGame.clear_run(mode)
			start_run(mode)
		return

	if phase == "win" or phase == "gameover":
		update_ambient(dt)
		if pressed("confirm") or mouse["clicked"]:
			start_run(mode)
		return

	# Placement is handled above pause: with no menu open, Escape cancels
	# placement instead of opening the pause menu.
	if placing and menu == null:
		if pressed("build_mode") or pressed("pause"):
			cancel_placement()
			return

	if pressed("pause"):
		if menu != null:
			close_menu()
		else:
			paused = not paused
			PlayLog.event("pause", {"paused": paused, "hp": roundi(dog.hp)})
			Audio.sfx("ui")

	if paused:
		if placing:
			cancel_placement()
		if tutorial != null and pressed("skip_tutorial"):
			tutorial = null
			SaveGame.save_tutorial_done()
			toast("TUTORIAL SKIPPED", Palette.C["cream3"], 1.8)
		if pressed("confirm"):
			# A campaign restart overwrites its save at once; endless cannot save
			# until camp, so the abandoned run has to be dropped here.
			if mode == "endless" and not SaveGame.suspended:
				SaveGame.clear_run(mode)
			start_run(mode)
		return

	if menu != null:
		handle_menu_input()

	update_play(dt)


func update_ambient(dt: float) -> void:
	Particles.spawn_ambient(self, dt, phase in ["night", "camp", "title"])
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

	if pressed("build_mode"):
		PlayLog.event("input_build_mode", {"placing": placing})
		begin_placement()

	dog.update(self, dt)
	if rowan != null and phase in ["day", "dusk", "dawn"]:
		rowan.update(dt)
		if phase == "day":
			_update_rowan_work(dt)
	update_critters(dt)
	update_pickups(dt)
	update_echoes(dt)

	if phase == "night":
		Enemies.update(self, dt)

	Towers.update(self, dt)
	Towers.update_projectiles(self, dt)

	if phase == "night" and waveRunner != null:
		waveRunner.update(self, dt)

	update_interaction(dt)
	if placing:
		update_placement()
	update_ambient(dt)
	if tutorial != null:
		tutorial.update(self)

	Audio.set_night(phase in ["night", "dusk", "camp"])
	if phase in ["night", "camp"]:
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
	elif phase == "camp":
		skip_night_check(dt)


## Holding N calls nightfall by day, and ends camp in The Long Night.
func skip_night_check(dt: float) -> void:
	var camp := phase == "camp"
	if menu != null or (placing and mode == "endless"):
		skipHold = 0.0
		return
	if down("call_night"):
		skipHold += dt
		if skipHold >= 1.25:
			skipHold = 0.0
			if camp:
				leave_camp()
				return
			PlayLog.event("skip_to_night", {"day": day, "time_left": roundi(phaseTime)})
			begin_dusk()
			return
		if camp or prompt == null:
			var ending := "ENDING CAMP — YOUR GIFT WILL BE LOST" if gift_available() else "ENDING CAMP..."
			prompt = {"text": ending if camp else "CALLING NIGHTFALL...", "color": Palette.C["orange"]}
			gatherProgress = skipHold / 1.25
	else:
		skipHold = 0.0


func update_interaction(dt: float) -> void:
	# Letting go of E ends a finished chain; holding through a depletion does not.
	if not down("interact"):
		gather_hold_blocked = false
	# Placement owns the interaction verb: holding E must not gather or open a
	# camp, pad or merchant menu while the ground is marked.
	if placing:
		gatherTarget = null
		gatherProgress = 0.0
		return
	if menu != null or not dog.alive:
		gatherTarget = null
		gatherProgress = 0.0
		return
	if not phase in ["day", "dusk", "night", "camp"]:
		return
	# Gathering and orders are daylight verbs; camp work is also open in The Long
	# Night's camp. Night keeps tower repair only.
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
	if day_or_dusk or phase == "camp":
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
		# dog stays in reach. Holding E starts the next swing as soon as this one
		# lands, and stops at the node that empties.
		var duration := 0.8 if node.type == "wood" else 0.65
		if gatherTarget != node:
			gatherTarget = null
			gatherProgress = 0.0
			if not gather_hold_blocked and down("interact"):
				gatherTarget = node
		if gatherTarget == node:
			gatherProgress += dt / duration
			node.shake = minf(0.4, node.shake + dt)
			if gatherProgress >= 1.0:
				harvest(node)
				gatherProgress = 0.0
				gatherTarget = null
				if node.charges <= 0:
					gather_hold_blocked = true
		return

	gatherTarget = null
	gatherProgress = 0.0

	if best["kind"] == "pad":
		var pad = best["obj"]
		# Pads only exist where a tower stands; building happens on marked
		# ground now, never on an empty pad.
		prompt = {
			"text": "E — REPAIR DEFENSE" if phase == "night" else "E — MANAGE DEFENSE",
			"color": Palette.C["gold"],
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

	if best["kind"] == "fire" and gift_available():
		prompt = {"text": "E — TAKE YOUR GIFT", "color": Palette.C["gold"]}
		if pressed("interact"):
			open_gift_menu()
		return

	if best["kind"] == "tent" or best["kind"] == "fire":
		prompt = {"text": "E — THE TRADING POST", "color": Palette.C["cream"]}
		if pressed("interact"):
			open_merchant_menu()


func harvest(node) -> void:
	node.charges -= 1
	node.shake = 0.35
	resources[node.type] = int(resources.get(node.type, 0)) + node.amount
	stats["gathered"] += node.amount
	PlayLog.event("harvest", {"node": node.type, "amount": node.amount,
		"charges_left": node.charges, "stock": _stock_line()})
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
			toast("PRESS B TO MARK BUILDABLE GROUND", Palette.C["cream2"], 4.0)


func update_critters(dt: float) -> void:
	for c in world.critters:
		c.hurtFlash = maxf(0.0, c.hurtFlash - dt)
		if not c.alive:
			# No respawns after Last Daylight: meat would be endless healing.
			if mode == "endless" and phase != "day":
				continue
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
	# Scavenge widens the reach and drags drops in; it never changes what a drop
	# is worth, only how quickly and from how far it arrives.
	var scavenge := FangMarks.stacks(marks, "scavenge")
	var collect_range := 12.0
	var magnet := 0.0
	var pull := 0.0
	if scavenge > 0:
		collect_range += float(FangMarks.param("scavenge", "pickup", 6.0))
		magnet = float(FangMarks.param("scavenge", "radius", 48.0))
		pull = float(FangMarks.param("scavenge", "speed", 90.0))
	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]
		p["life"] -= dt
		if p["life"] <= 0.0:
			pickups.remove_at(i)
			continue
		if not dog.alive:
			continue
		var d := Util.dist(dog.x, dog.y - 4.0, p["x"], p["y"])
		if d >= collect_range and d < magnet and d > 0.01:
			var step := minf(pull * dt, d - collect_range + 1.0)
			p["x"] += (dog.x - p["x"]) / d * step
			p["y"] += ((dog.y - 4.0) - p["y"]) / d * step
			d -= step
		if d < collect_range:
			_collect(p)
			pickups.remove_at(i)


## Give the player what one ground drop is worth.
func _collect(p: Dictionary) -> void:
	# Telemetry only: how much of the night's loot reached the player.
	stats["drops"] += 1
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
	elif p["kind"] == "wood":
		resources["wood"] += 1
		Particles.spawn_text(self, "+1 WOOD", p["x"], p["y"] - 10.0, Palette.C["brown3"], {"scale": 1})
	Particles.spawn_particles(self, p["x"], p["y"], 5, {
		"colors": [Palette.C["tealGlow"], Palette.C["gold"], Palette.C["cream"]],
		"speed": 30,
		"gravity": -20,
		"life": 0.4,
	})
	Audio.sfx("pickup")
	var got := String(p["kind"])
	PlayLog.event("pickup", {"kind": got,
		"after": roundi(dog.hp) if got == "meat" else int(resources.get(got, 0))})


## Tick Echo Step's queued strikes. They live on Game, not the dog, so a
## checkpoint restore clears them like any other transient effect.
func update_echoes(dt: float) -> void:
	for i in range(echoes.size() - 1, -1, -1):
		var echo: Dictionary = echoes[i]
		echo["delay"] -= dt
		if echo["delay"] > 0.0:
			continue
		echoes.remove_at(i)
		_echo_strike(echo)


func _echo_strike(echo: Dictionary) -> void:
	var ex: float = echo["x"]
	var ey: float = echo["y"]
	var radius: float = echo["radius"]
	Particles.spawn_ring(self, ex, ey - 6.0, Palette.C["blue4"], radius, 130, 0.3)
	Particles.spawn_particles(self, ex, ey - 6.0, 8, {
		"colors": [Palette.C["blue4"], Palette.C["blue3"], Palette.C["cream"]],
		"speed": 70,
		"gravity": 40,
		"life": 0.38,
	})
	Audio.sfx("dash")
	for e in enemies:
		if e.dead:
			continue
		if Util.dist(ex, ey - 6.0, e.x, e.y) <= radius + e.r:
			Enemies.damage(self, e, echo["damage"], {
				"knock": 20,
				"color": Palette.C["blue4"],
				"angle": atan2(e.y - ey, e.x - ex),
			})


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
	PlayLog.event("dusk", {"night": day, "cycle": cycle, "hp": roundi(dog.hp),
		"tent": roundi(world.tent.hp), "towers": slots_used(), "stock": _stock_line(),
		"rowan": rowan_order})
	var endless := mode == "endless"
	show_banner("DUSK", "THE LAST LIGHT GOES" if endless else night_name(), 2.8)
	Audio.sfx("wave")
	toast("NIGHTFALL INCOMING" if endless else "NIGHTFALL INCOMING — %s" % night_name(),
		Palette.C["orange"], 3.0)
	for pad in world.pads:
		if pad.tower != null:
			Particles.spawn_ring(self, pad.x, pad.y, Palette.C["purple4"], 18, 50, 0.5)


func begin_night() -> void:
	if phase != "dusk":
		return
	_enter_night()


## Start the night's waves: from dusk, or from camp in The Long Night.
func _enter_night() -> void:
	phase = "night"
	phaseTime = 0.0
	Events.phase_changed.emit(phase)
	waveRunner = WaveRunner.new(day, cycle)
	if mode == "endless":
		waveRunner.waves = _watch_waves()
		next_wave_preview = ""
	if rowan != null:
		rowan.sleep()
	PlayLog.event("night_start", {"night": day, "cycle": cycle, "hp": roundi(dog.hp),
		"tent": roundi(world.tent.hp), "towers": slots_used(), "stock": _stock_line()})
	Audio.set_night(true)
	toast("THE TENT MUST HOLD" if mode == "endless" else "SURVIVE %s — THE TENT MUST HOLD" % night_name(),
		Palette.C["cream2"], 4.0)
	toast("NIGHTFALL — REPAIRS ONLY", Palette.C["orange"], 4.0)
	cancel_placement()
	menu = null


## The next watch of The Long Night, composed for this run's seed.
func _watch_waves() -> Array:
	var waves: Array = []
	for i in range(int(GameData.endless()["waves_per_watch"])):
		waves.append(Endless.compose(wave_offset + i + 1, world_seed))
	return waves


## The Long Night's score (run rules R15, F2): every wave fully dead so far.
func waves_cleared() -> int:
	if waveRunner == null:
		return wave_offset
	var fighting: bool = waveRunner.state in ["spawning", "waiting"]
	return wave_offset + waveRunner.waveIndex - (1 if fighting else 0)


## A watch is over: stop the night and let the player prepare. No heal, no slot
## award and no `best`; there is no dawn.
func make_camp() -> void:
	phase = "camp"
	Events.phase_changed.emit(phase)
	wave_offset += int(GameData.endless()["waves_per_watch"])
	SaveGame.save_best_wave(wave_offset)
	for p in pickups:
		_collect(p)
	pickups.clear()
	menu = null
	cancel_placement()
	projectiles = []
	echoes = []
	enemies = []
	waveRunner = null
	if not dog.alive:
		# Finish the KO timer now, so he returns exactly as a KO returns him.
		dog.ko = 0.0001
		dog.update(self, 0.001)
	dog.bonus_hp = 0.0
	dog.hp = minf(dog.hp, dog.effective_max_hp(self))
	skipHold = 0.0
	rowan_order = ""
	rowan_gain = {}
	foreshadow = {}
	if rowan != null:
		rowan.reset()
		rowan.wake()
	PlayLog.event("camp_start", {"waves_cleared": wave_offset, "hp": roundi(dog.hp),
		"tent": roundi(world.tent.hp), "towers": slots_used(), "stock": _stock_line()})
	_enter_camp_rewards()
	SaveGame.save_run(self)
	next_wave_preview = _camp_preview()
	show_banner("MAKE CAMP", next_wave_preview, 2.8)


## What entering camp pays out: salvage and the pick of cards. Loading a camp
## never comes through here, so nothing is paid twice.
func _enter_camp_rewards() -> void:
	var bundle := _salvage_bundle()
	_gain(bundle)
	toast("SALVAGE: +%d WOOD  +%d STONE  +%d BERRIES  +%d HERBS" % [bundle["wood"],
		bundle["stone"], bundle["berries"], bundle["herbs"]], Palette.C["cream"], 4.5)
	# The new `day` gives this camp its own shelf and its own single purchase.
	day += 1
	camp_state = {}
	# `make_camp` saves once the whole camp is set up.
	ensure_merchant_offers(false)
	var watch := wave_offset / int(GameData.endless()["waves_per_watch"])
	camp_state = {
		"mark": FangMarks.gift_mark(world_seed, watch, marks, merchant_offers) if marks_enabled else "",
		"picked": false,
	}


## Run rules F1: what the watch just finished is worth.
func _salvage_bundle() -> Dictionary:
	var clear: Dictionary = GameData.economy().get("clear", {})
	var data := GameData.endless()
	var per_watch := int(data["waves_per_watch"])
	# At least 1: a save from the shorter rhythm can sit inside the first watch.
	var s := clampi(wave_offset / per_watch, 1, int(data["salvage_cap"]))
	# The base values belong to a three-wave night.
	var k := per_watch / 3.0
	return {
		"wood": roundi(k * (int(clear.get("wood_base", 8)) + s * int(clear.get("wood_per_night", 2)))),
		"stone": roundi(k * (int(clear.get("stone_base", 6)) + s * int(clear.get("stone_per_night", 1)))),
		"berries": roundi(k * int(clear.get("berries", 2))),
		"herbs": roundi(k * int(clear.get("herbs", 2))),
	}


func _gain(bundle: Dictionary) -> void:
	for kind in bundle:
		resources[kind] = int(resources.get(kind, 0)) + int(bundle[kind])


func _camp_preview() -> String:
	return String(Endless.compose(wave_offset + 1, world_seed).get("subtitle", ""))


## True while this camp's free pick is still unspent.
func gift_available() -> bool:
	return mode == "endless" and phase == "camp" and camp_state.has("mark") \
		and not bool(camp_state.get("picked", false))


func open_gift_menu() -> void:
	if not gift_available():
		return
	cancel_placement()
	menu = build_gift_menu()
	_log_menu_open()
	Audio.sfx("ui")


## The camp's cards (run rules R8): one is free, the others are lost.
func build_gift_menu(keep_index: int = 0) -> Dictionary:
	var options: Array = []
	var mark_id := String(camp_state.get("mark", ""))
	if mark_id != "":
		var def := FangMarks.mark(mark_id)
		options.append({
			"label": "FANG MARK: %s" % String(def.get("name", mark_id)),
			"desc": String(def.get("desc", "")),
			"icon": "sword",
			"action": func() -> bool:
				return take_gift("mark"),
		})
	var slot: bool = slots_total < int(GameData.difficulty().get("slots", {}).get("max", 5))
	options.append({
		"label": "+1 BUILD SLOT" if slot else "TENT RESTORED TO FULL",
		"desc": "ONE MORE DEFENSE CAN STAND" if slot else "THE TENT IS MADE WHOLE AGAIN",
		"icon": "shield",
		"action": func() -> bool:
			return take_gift("camp"),
	})
	var bundle := _salvage_bundle()
	options.append({
		"label": "SUPPLIES",
		"desc": "+%d WOOD  +%d STONE  +%d BERRIES  +%d HERBS" % [bundle["wood"],
			bundle["stone"], bundle["berries"], bundle["herbs"]],
		"icon": "bag",
		"action": func() -> bool:
			return take_gift("supplies"),
	})
	# Opened at the fire, not from the tent: BACK only closes it.
	options.append({
		"label": "BACK",
		"desc": "DECIDE LATER",
		"action": func() -> bool:
			close_menu()
			return true,
	})
	return {
		"kind": "gift",
		"title": "TAKE ONE GIFT",
		"subtitle": "THE REST ARE LOST",
		"options": options,
		"index": mini(keep_index, options.size() - 1),
	}


## Spend the camp's pick on "mark", "camp" or "supplies".
func take_gift(card: String) -> bool:
	if not gift_available():
		return false
	match card:
		"mark":
			var id := String(camp_state.get("mark", ""))
			if id == "":
				return false
			marks = FangMarks.apply(marks, id)
			toast("%s TAKEN" % String(FangMarks.mark(id).get("name", id)), Palette.C["gold"], 3.0)
		"camp":
			var cap := int(GameData.difficulty().get("slots", {}).get("max", 5))
			if slots_total < cap:
				slots_total += 1
				toast("ONE MORE BUILD SLOT", Palette.C["gold"], 3.0)
			else:
				world.tent.hp = world.tent.maxHp
				toast("TENT RESTORED", Palette.C["gold"], 3.0)
		"supplies":
			_gain(_salvage_bundle())
			toast("SUPPLIES TAKEN", Palette.C["gold"], 3.0)
		_:
			return false
	camp_state["picked"] = true
	PlayLog.event("camp_gift", {"card": card, "stock": _stock_line()})
	Audio.sfx("upgrade")
	menu = null
	return true


## End camp and begin the next watch, with no dusk in between.
func leave_camp() -> void:
	if phase != "camp" or placing or menu != null:
		return
	_enter_night()


func night_cleared() -> void:
	if phase != "night":
		return
	if mode == "endless":
		make_camp()
		return
	phase = "dawn"
	phaseTime = dawnLength
	Events.phase_changed.emit(phase)
	waveRunner = null
	projectiles = []
	echoes = []
	enemies = []
	Audio.set_night(false)
	Audio.sfx("dawn")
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
	PlayLog.event("night_cleared", {"night": day, "cycle": cycle, "hp": roundi(dog.hp),
		"tent": roundi(world.tent.hp), "towers": slots_used(),
		"kills": int(stats.get("kills", 0)), "stock": _stock_line()})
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


# --------------------------------------------------------------------------
# Fang Marks and the merchant
# --------------------------------------------------------------------------

## The stretch one shelf and one purchase last, as the menus name it.
func _shop_span() -> String:
	return "CAMP" if mode == "endless" else "DAY"


## Refill the day's shelf when it belongs to another day or cycle. The row is
## persisted rather than re-derived, so buying a mark cannot reshuffle it.
func ensure_merchant_offers(save: bool = true) -> void:
	if not marks_enabled:
		merchant_offers = []
		merchant_offers_day = day
		merchant_offers_cycle = cycle
		return
	if merchant_offers_day == day and merchant_offers_cycle == cycle:
		return
	FangMarks.ensure_loaded()
	var row := FangMarks.merchant_offers(world_seed, cycle, day, marks,
		int(GameData.merchant().get("offer_count", FangMarks.OFFERS)))
	merchant_offers = []
	for id in row:
		merchant_offers.append(String(id))
	merchant_offers_day = day
	merchant_offers_cycle = cycle
	if save:
		SaveGame.save_run(self)


## The price of one mark, in berries and herbs. Empty for a mark the merchant
## does not sell.
func mark_price(id: String) -> Dictionary:
	var prices: Dictionary = GameData.merchant().get("mark_prices", {})
	return (prices.get(id, {}) as Dictionary).duplicate()


## True while today's single purchase is still unspent.
func mark_purchase_available() -> bool:
	if not marks_enabled:
		return false
	var cap := int(GameData.merchant().get("max_purchases_per_day", 1))
	return merchant_purchased_days.count(day) < cap


## Buy one of today's marks. Refused outside the row, once the day's purchase is
## spent, and when the player cannot pay. The spent day survives a checkpoint
## rewind, so a replayed day cannot be bought twice.
func buy_mark(id: String) -> bool:
	ensure_merchant_offers()
	if not marks_enabled or not merchant_offers.has(id):
		PlayLog.event("mark_refused", {"id": id, "reason": "not_offered"})
		return false
	if not mark_purchase_available():
		PlayLog.event("mark_refused", {"id": id, "reason": "one_a_day"})
		toast("ONE FANG MARK A %s" % _shop_span(), Palette.C["cream3"], 2.0)
		Audio.sfx("error")
		return false
	if FangMarks.stacks(marks, id) >= FangMarks.max_stacks(id):
		PlayLog.event("mark_refused", {"id": id, "reason": "at_cap"})
		return false
	var price := mark_price(id)
	if price.is_empty() or not TowerData.can_afford(resources, price):
		PlayLog.event("mark_refused", {"id": id, "reason": "cannot_afford",
			"price": price, "stock": _stock_line()})
		toast("NOT ENOUGH BERRIES OR HERBS", Palette.C["red"], 1.8)
		Audio.sfx("error")
		return false
	TowerData.pay(resources, price)
	marks = FangMarks.apply(marks, id)
	merchant_purchased_days.append(day)
	_sync_checkpoint_marks()
	var def := FangMarks.mark(id)
	PlayLog.event("mark_buy", {"id": id, "price": price,
		"stacks": FangMarks.stacks(marks, id), "stock": _stock_line()})
	toast("%s BOUGHT" % String(def.get("name", id)), Palette.C["gold"], 3.0)
	Audio.sfx("upgrade")
	Particles.spawn_ring(self, dog.x, dog.y - 6.0, Palette.C["gold"], 20, 70, 0.4)
	refresh_menu()
	SaveGame.save_run(self)
	return true


## Exchange one repeatable trade from `data/merchant.json`.
func do_trade(trade: Dictionary) -> bool:
	var cost: Dictionary = trade.get("cost", {})
	var gain: Dictionary = trade.get("gain", {})
	if cost.is_empty() or gain.is_empty():
		return false
	if not TowerData.can_afford(resources, cost):
		PlayLog.event("trade_refused", {"trade": trade.get("label", ""), "cost": cost,
			"stock": _stock_line()})
		toast("NOT ENOUGH TO TRADE", Palette.C["red"], 1.8)
		Audio.sfx("error")
		return false
	TowerData.pay(resources, cost)
	for resource in gain:
		resources[resource] = int(resources.get(resource, 0)) + int(gain[resource])
	PlayLog.event("trade", {"trade": trade.get("label", ""), "cost": cost, "gain": gain,
		"stock": _stock_line()})
	toast(String(trade.get("desc", trade.get("label", "TRADE"))), Palette.C["gold"], 2.5)
	Audio.sfx("ui")
	refresh_menu()
	SaveGame.save_run(self)
	return true


## The checkpoint is the build's memory: every mark bought and every Widow claim
## is written into it, so a tent loss rewinds the economy but not the marks.
func _sync_checkpoint_marks() -> void:
	if checkpoint.is_empty():
		return
	checkpoint["marks"] = marks.duplicate()
	checkpoint["widow_claimed_cycle"] = widow_claimed_cycle


## The cycle's first Widow kill grants one of her signatures for free. Once
## claimed this cycle the flag stays, so a second kill cannot grant a second.
## With all three already held the kill still claims the cycle, granting nothing.
func claim_widow_signature() -> void:
	if mode == "endless":
		widow_kills += 1
	if widow_claimed_cycle == cycle:
		return
	widow_claimed_cycle = cycle
	var id := FangMarks.signature_to_grant(marks, world_seed, cycle)
	PlayLog.event("widow_gift", {"id": id if id != "" else "none_left", "cycle": cycle})
	if id != "":
		marks = FangMarks.apply(marks, id)
		var def := FangMarks.mark(id)
		toast("%s — THE WIDOW'S GIFT" % String(def.get("name", id)).to_upper(),
			Palette.C["gold"], 3.0)
		Audio.sfx("upgrade")
		Particles.spawn_ring(self, dog.x, dog.y - 6.0, Palette.C["purple4"], 24, 80, 0.5)
	_sync_checkpoint_marks()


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
	_next_pickup_uid = 0
	pickups = []
	projectiles = []
	echoes = []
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
	toast("RESOURCES REGROWN — CHECK YOUR DEFENSES", Palette.C["cream2"], 4.0)
	PlayLog.event("day_start", {"day": day, "cycle": cycle, "towers": slots_used(),
		"stock": _stock_line()})
	Audio.sfx("dawn")
	SaveGame.save_run(self)


## Close out a cycle and open the next. What carries over is deliberate: the
## camp's own upgrades, the earned build slots and the standing defenses survive;
## materials reset to the starting stock plus a quarter of the leftover pile.
func _begin_new_cycle() -> void:
	cycle += 1
	cycle_pending = false
	victoryPending = false

	# Defenses persist into the next cycle exactly as built. Only empty pad
	# scaffolding and per-frame timers are cleared; nothing is auto-salvaged.
	Towers.retain_cycle_defenses(self)
	var cache := dawn_cache()
	resources = _starting_resources()
	for key in cache.keys():
		resources[key] += int(cache[key])
	PlayLog.event("cycle_start", {"cycle": cycle, "cache": cache,
		"upgrades": upgrades, "stock": _stock_line()})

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
	echoes = []
	_next_pickup_uid = 0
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

	# Marks reset with the cycle; the Widow's trophies are the only carry-over.
	var carried := {}
	for id in marks:
		if String(FangMarks.mark(String(id)).get("family", "")) == "widow":
			carried[String(id)] = int(marks[id])
	marks = carried
	widow_claimed_cycle = 0
	# A new cycle restarts its day numbers, so the merchant's per-day purchase
	# lock and cached offers belong to the old cycle.
	merchant_offers = []
	merchant_offers_day = 0
	merchant_offers_cycle = 0
	merchant_purchased_days = []

	Events.phase_changed.emit(phase)
	capture_checkpoint()
	show_banner("CYCLE %d" % cycle, "THE FOREST GROWS STRONGER", 4.0)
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
		"marks": marks.duplicate(),
		"widow_claimed_cycle": widow_claimed_cycle,
		"dog": {"x": dog.x, "y": dog.y, "hp": dog.effective_max_hp(self)},
		"tent_hp": world.tent.hp,
		"tent_max_hp": world.tent.maxHp,
		"towers": Towers.snapshot(self),
	}


## Rewind to the checkpoint. Returns false when there is none, so the caller can
## fall through to the real game over.
func restore_checkpoint() -> bool:
	if checkpoint.is_empty() or _restoring_checkpoint:
		return false
	_restoring_checkpoint = true
	# The defenses are part of the rewind's authority. Validate and apply them
	# before any other state is touched: a malformed snapshot fails closed, and a
	# checkpoint written before v1.7 (no `towers` key) restores an empty set.
	if not Towers.restore_snapshot(self, checkpoint.get("towers", [])):
		_restoring_checkpoint = false
		return false
	PlayLog.event("rewind_start", {"from_night": day, "from_cycle": cycle,
		"to_day": int(checkpoint.get("day", 1)), "to_cycle": int(checkpoint.get("cycle", cycle))})

	# Whatever is mid-update must stop: the caller's loop still holds the old
	# array, so mark every enemy dead before swapping it out.
	for e in enemies:
		e.dead = true
	enemies = []
	projectiles = []
	echoes = []
	_next_pickup_uid = 0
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
	# The marks earned inside this cycle come back with it.
	marks = (checkpoint.get("marks", marks) as Dictionary).duplicate()
	widow_claimed_cycle = int(checkpoint.get("widow_claimed_cycle", widow_claimed_cycle))
	world.tent.maxHp = float(checkpoint.get("tent_max_hp", world.tent.maxHp))
	world.tent.hp = float(checkpoint.get("tent_hp", world.tent.maxHp))
	# The merchant's cached offers go with the replayed day, but
	# `merchant_purchased_days` stays so the day cannot be bought twice.
	merchant_offers = []
	merchant_offers_day = 0
	merchant_offers_cycle = 0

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
	cancel_placement()
	prompt = null
	paused = false
	skipHold = 0.0

	_restoring_checkpoint = false
	Events.phase_changed.emit(phase)
	show_banner("THE CYCLE REWINDS", "CYCLE %d — DAY %d" % [cycle, day], 4.0)
	toast("THE CAMP FALLS. YOU WAKE AT THE CYCLE'S DAWN.", Palette.C["cream3"], 5.0)
	PlayLog.event("rewind_done", {"day": day, "cycle": cycle, "stock": _stock_line(),
		"marks": marks.duplicate()})
	SaveGame.save_run(self)
	return true


## Restore the last mid-run save of `p_mode`, if it is usable. Returns false when there is
## nothing to resume so the caller can start a fresh run.
func try_resume(p_mode := "campaign") -> bool:
	var data := SaveGame.load_run(p_mode)
	if data.is_empty():
		return false
	PlayLog.event("run_resume", {"day": data.get("day", 1), "cycle": data.get("cycle", 1)})
	if not restore_run(data):
		return false
	SaveGame.save_last_mode(mode)
	return true


func restore_run(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	# Validate the saved defenses before any live state is replaced. The same row
	# shape is used by checkpoints, so a malformed save cannot half-load.
	var tower_rows = data.get("towers", [])
	if not Towers.validate(tower_rows):
		push_error("save: the tower snapshot is malformed")
		return false
	if not _mode_available(String(data.get("mode", "campaign"))):
		return false
	mode = String(data.get("mode", "campaign"))
	wave_offset = int(data.get("wave_offset", 0))
	widow_kills = int(data.get("widow_kills", 0))
	camp_state = (data.get("camp", {}) as Dictionary).duplicate(true)
	enemy_scale = {}
	dayLength = _day_length()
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
		var target: Dictionary = r.get("target", {})
		if target.has("x") and target.has("y"):
			var wanted := Vector2(float(target["x"]), float(target["y"]))
			# A target outside the map cannot be walked to; fall back to home.
			rowan.target = wanted if WorldLayout.BOUNDS.has_point(wanted) else Rowan.HOME
		rowan.target_node = int(r.get("target_node", -1))
		# The node list is rebuilt from the layout, so an index can only be
		# trusted once it is range-checked and the node still has charges.
		if rowan.target_node >= world.nodes.size() or not _rowan_node_usable(rowan.target_node):
			rowan.target_node = -1
	next_wave_preview = ""
	foreshadow = {}
	foreshadow_timer = 0.0
	dog.bonus_hp = 0.0
	resources = data.get("resources", resources).duplicate()
	upgrades = data.get("upgrades", upgrades).duplicate()
	# JSON numbers arrive as floats: normalise the mark counts and day list.
	marks = {}
	var saved_marks: Dictionary = data.get("marks", {})
	for id in saved_marks.keys():
		var stacks := int(saved_marks[id])
		if stacks > 0:
			marks[String(id)] = stacks
	widow_claimed_cycle = int(data.get("widow_claimed_cycle", 0))
	# JSON numbers arrive as floats: normalise the merchant's day fields.
	merchant_offers = []
	merchant_purchased_days = []
	var m: Dictionary = data.get("merchant", {})
	for offer in m.get("offers", []):
		merchant_offers.append(String(offer))
	merchant_offers_day = int(m.get("offers_day", 0))
	merchant_offers_cycle = int(m.get("offers_cycle", 0))
	for purchased in m.get("purchased_days", []):
		merchant_purchased_days.append(int(purchased))
	world.tent.maxHp = float(data.get("tent_max_hp",
		WorldLayout.TENT_MAX_HP + 40.0 * int(upgrades.get("tent", 0))))
	world.tent.hp = minf(world.tent.maxHp, float(data.get("tent_hp", world.tent.maxHp)))
	# Each saved tower brings a fresh pad back, using the canonical row restore.
	if not Towers.restore_snapshot(self, tower_rows):
		return false
	day = int(data.get("day", 1))
	# An endless run is only ever saved at camp, so that is where it resumes.
	phase = "camp" if mode == "endless" else "day"
	phaseTime = 0.0 if mode == "endless" else dayLength
	enemies = []
	projectiles = []
	echoes = []
	_next_pickup_uid = 0
	pickups = []
	particles = []
	floaters = []
	waveRunner = null
	menu = null
	cancel_placement()
	tutorial = null
	banner = null
	prompt = null
	skipHold = 0.0
	if mode == "endless":
		next_wave_preview = _camp_preview()
		# The rebuilt world has live critters; a reload must not bring meat back.
		for i in data.get("dead_critters", []):
			if int(i) >= 0 and int(i) < world.critters.size():
				world.critters[int(i)].alive = false
	Events.phase_changed.emit(phase)
	toast("CAMP RESUMED — %d WAVES CLEARED" % wave_offset if mode == "endless" else "CAMP RESUMED — DAY %d" % day,
		Palette.C["cream"], 3.0)
	return true


func damage_tent(amount: float) -> void:
	world.tent.hp -= amount
	PlayLog.event("tent_hit", {"dmg": roundi(amount), "hp": maxi(0, roundi(world.tent.hp)),
		"max": roundi(world.tent.maxHp)})
	if world.tent.hp <= 0.0:
		world.tent.hp = 0.0
		PlayLog.event("tent_destroyed", {"night": day, "cycle": cycle})
		# From cycle 2 on there is real progress to protect: rewind instead of
		# ending the run. Cycle 1 has no checkpoint, so it plays for keeps.
		if not restore_checkpoint():
			game_over()


func game_over() -> void:
	if phase == "gameover":
		return
	PlayLog.event("game_over", {"night": day, "cycle": cycle,
		"kills": int(stats.get("kills", 0)), "stock": _stock_line()})
	phase = "gameover"
	# A fallen Long Night cannot be resumed; the campaign save is left alone.
	if mode == "endless" and not SaveGame.suspended:
		SaveGame.clear_run(mode)
	Events.phase_changed.emit(phase)
	Audio.set_night(false)
	Audio.sfx("lose")
	paused = false
	cancel_placement()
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
	cancel_placement()
	# Pads exist only where a tower stands; a bare point has nothing to manage.
	if pad == null or pad.tower == null:
		return
	menu = build_pad_menu(pad)
	_log_menu_open()
	Audio.sfx("ui")


func build_pad_menu(pad, keep_index: int = 0) -> Dictionary:
	if phase == "night":
		return _night_pad_menu(pad, keep_index)
	# Pads exist only where a tower stands (free placement), so this menu always
	# manages an existing defense. New towers are built on marked ground.
	var options: Array = []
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
		if not Towers.sell(self, pad):
			return false
		# The pad goes with the tower; rebuilding the menu would point at a stale
		# pad, so close it instead.
		menu = null
		return true
	options.append(salvage_opt)
	return {
		"kind": "pad",
		"title": "DEFENSE",
		"subtitle": "BROKEN" if tower.broken else def["name"],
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
	if rowan_order != "gather" or rowan == null:
		return
	# A node that emptied before he arrived sends him to the next one.
	if rowan.state == "walking" and not _rowan_node_usable(rowan.target_node):
		assign_rowan_order("gather")
		return
	if rowan.state != "working":
		return
	var def: Dictionary = GameData.rowan_orders.get("gather", {})
	var tick := maxf(0.1, float(def.get("tick", 2.5)))
	var ticks := maxi(1, int(def.get("ticks", 3)))
	while rowan.work_ticks < ticks and rowan.work_time >= float(rowan.work_ticks + 1) * tick:
		_pay_rowan_tick(rowan.work_ticks)
		rowan.work_ticks += 1


## Point Sir Rowan at an order's destination. A gather order walks him to the
## nearest un-depleted wood or stone node; every other order walks to the point
## the data file names.
func assign_rowan_order(id: String) -> void:
	if rowan == null or not GameData.rowan_orders.has(id):
		return
	var def: Dictionary = GameData.rowan_orders[id]
	var point: Array = def.get("target", [0, 0])
	var spot := Vector2(float(point[0]), float(point[1]))
	var node_index := nearest_node_index(def.get("node_types", []), rowan.x, rowan.y)
	if node_index >= 0:
		spot = Vector2(world.nodes[node_index].x, world.nodes[node_index].y)
	rowan_order = id
	rowan.assign(id, spot, node_index)
	PlayLog.event("rowan_order", {"id": id, "at": spot})


## The nearest un-depleted node of one of `types` to a point, or -1 when there
## is none. The lower index wins a tie, so the choice never depends on
## iteration order.
func nearest_node_index(types: Array, from_x: float, from_y: float) -> int:
	var best := -1
	var best_d := INF
	for i in range(world.nodes.size()):
		var node: GameWorld.ResourceNode = world.nodes[i]
		if not types.has(node.type) or node.charges <= 0:
			continue
		var d := Util.dist(from_x, from_y, node.x, node.y)
		if d < best_d:
			best_d = d
			best = i
	return best


## True when Rowan's target is walkable: a point target always is, a node one
## only while it still has charges.
func _rowan_node_usable(index: int) -> bool:
	if index < 0 or index >= world.nodes.size():
		return true
	return world.nodes[index].charges > 0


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
			toast(next_wave_preview, Palette.C["tealGlow"], 4.0)
		"rest":
			var bonus := roundi(float(def["dog_hp"]) * mul)
			dog.bonus_hp = bonus
			rowan_gain = {"dog_hp": bonus}
	if mul <= 0.0:
		toast("SIR ROWAN IS TIRED OF %s" % rowan_order.to_upper(), Palette.C["cream3"], 3.0)


## The scout's report: how many waves to expect and the mood of the first one.
## Never how many enemies — that is the suspense the banner deliberately withholds.
func _preview_text() -> String:
	var preview := WaveRunner.new(day, cycle)
	if mode == "endless":
		preview.waves = _watch_waves()
	if preview.waves.is_empty():
		return ""
	var flavor := preview.wave_flavor(preview.waves[0])
	var count := "%d WAVE%s" % [preview.waves.size(), "" if preview.waves.size() == 1 else "S"]
	if flavor == "":
		return "SCOUT: %s" % count
	return "SCOUT: %s — %s" % [count, flavor]


func open_rowan_menu() -> void:
	cancel_placement()
	menu = build_rowan_menu()
	_log_menu_open()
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
				assign_rowan_order(String(key))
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


## The tent is the trading post. Its three sections are separate menus because
## `menu_layout` only fits about six rows; a back row returns to this root.
func open_merchant_menu() -> void:
	cancel_placement()
	if phase == "night":
		toast("CAMP WORK IS FOR DAYLIGHT", Palette.C["cream3"], 2.0)
		return
	ensure_merchant_offers()
	menu = build_merchant_menu()
	_log_menu_open()
	Audio.sfx("ui")


func build_merchant_menu(keep_index: int = 0) -> Dictionary:
	var offered: int = merchant_offers.size() if marks_enabled else 0
	var today := "THIS CAMP" if mode == "endless" else "TODAY"
	var mark_desc := "NO MARKS %s" % today
	if offered > 0:
		mark_desc = "SOLD OUT %s" % today if not mark_purchase_available() else \
			"%d FOR SALE %s" % [offered, today]
	var options: Array = [
		{
			"label": "CAMP UPGRADES",
			"desc": "TENT · BLADE · ARMOR · FIRE",
			"action": func() -> bool:
				open_camp_menu()
				return true,
		},
		{
			"label": "FANG MARKS",
			"desc": mark_desc,
			"action": func() -> bool:
				open_merchant_marks()
				return true,
		},
		{
			"label": "TRADE",
			"desc": "SWAP SPARE MATERIALS",
			"action": func() -> bool:
				open_merchant_trades()
				return true,
		},
		{
			"label": "LEAVE",
			"desc": "",
			"action": func() -> bool:
				close_menu()
				return true,
		},
	]
	return {
		"kind": "merchant",
		"title": "THE TRADING POST",
		"subtitle": "ONE A %s" % _shop_span(),
		"options": options,
		"index": mini(keep_index, options.size() - 1),
	}


## The mark's own effect text and its numbers, as the two lines the merchant's
## detail strip draws. A mark with no params shows only its description, so the
## strip is never blank for a mark that exists.
func _mark_detail(def: Dictionary) -> String:
	var text := String(def.get("desc", ""))
	var params: Dictionary = def.get("params", {})
	var parts: PackedStringArray = []
	for key in params.keys():
		var label := String(key).to_upper().replace("_", " ")
		parts.append("%s %s" % [label, str(params[key])])
	if parts.is_empty():
		return text
	return "%s\n%s" % [text, "  ·  ".join(parts)]


## Today's mark row. With marks disabled there are no offers at all, so the
## menu keeps only the way back.
func open_merchant_marks() -> void:
	ensure_merchant_offers()
	menu = build_merchant_marks_menu()
	_log_menu_open()
	Audio.sfx("ui")


func build_merchant_marks_menu(keep_index: int = 0) -> Dictionary:
	var options: Array = []
	var spent := not mark_purchase_available()
	if marks_enabled:
		for id in merchant_offers:
			var mark_id := String(id)
			var def := FangMarks.mark(mark_id)
			var held := FangMarks.stacks(marks, mark_id)
			var cap := FangMarks.max_stacks(mark_id)
			var opt := {
				"label": String(def.get("name", mark_id)),
				"desc": "%s  ·  %d/%d" % [String(def.get("verb", "")), held, cap],
				"cost": mark_price(mark_id),
				# What the one-line row cannot carry: the mark's own effect text
				# and its numbers. The view draws both in the strip under the rows.
				"detail": _mark_detail(def),
				"stock": "%d/%d" % [held, cap],
			}
			if spent:
				opt["desc"] = "SOLD THIS CAMP" if mode == "endless" else "SOLD TODAY"
			else:
				opt["action"] = func() -> bool:
					return buy_mark(mark_id)
			options.append(opt)
	options.append(_back_option())
	return {
		"kind": "marks",
		"title": "FANG MARKS",
		"subtitle": ("SOLD OUT THIS CAMP" if mode == "endless" else "SOLD OUT TODAY") if spent \
			else "ONE A %s" % _shop_span(),
		"options": options,
		"index": mini(keep_index, options.size() - 1),
	}


func open_merchant_trades() -> void:
	menu = build_merchant_trades_menu()
	_log_menu_open()
	Audio.sfx("ui")


func build_merchant_trades_menu(keep_index: int = 0) -> Dictionary:
	var options: Array = []
	for row in GameData.merchant().get("trades", []):
		var trade: Dictionary = row
		var opt := {
			"label": String(trade.get("label", "TRADE")),
			"desc": String(trade.get("desc", "")),
			"cost": (trade.get("cost", {}) as Dictionary).duplicate(),
		}
		opt["action"] = func() -> bool:
			return do_trade(trade)
		options.append(opt)
	options.append(_back_option())
	return {
		"kind": "trades",
		"title": "TRADE",
		"subtitle": "REPEATABLE",
		"options": options,
		"index": mini(keep_index, options.size() - 1),
	}


func _back_option() -> Dictionary:
	return {
		"label": "BACK",
		"desc": "RETURN TO THE MERCHANT",
		"action": func() -> bool:
			open_merchant_menu()
			return true,
	}


func open_camp_menu() -> void:
	cancel_placement()
	if phase == "night":
		toast("CAMP WORK IS FOR DAYLIGHT", Palette.C["cream3"], 2.0)
		return
	menu = build_camp_menu()
	_log_menu_open()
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
		var full := {
			"label": "FULLY UPGRADED",
			"desc": "NOTHING LEFT TO IMPROVE",
		}
		options.append(full)
	options.append(_back_option())
	return {
		"kind": "camp",
		"title": "CAMP UPGRADES",
		"subtitle": "SIR ROWAN KEEPS WATCH" if phase == "camp" else "SIR ROWAN SLEEPS",
		"options": options,
		"index": mini(keep_index, options.size() - 1),
	}


func refresh_menu() -> void:
	if menu == null:
		return
	var keep: int = menu["index"]
	match String(menu["kind"]):
		"pad":
			menu = build_pad_menu(menu["pad"], keep)
		"camp":
			menu = build_camp_menu(keep)
		"merchant":
			menu = build_merchant_menu(keep)
		"marks":
			menu = build_merchant_marks_menu(keep)
		"trades":
			menu = build_merchant_trades_menu(keep)
		"gift":
			menu = build_gift_menu(keep)


func close_menu() -> void:
	if menu != null:
		PlayLog.event("menu_close", {"kind": String(menu.get("kind", ""))})
	menu = null
	Audio.sfx("ui")


## The row under the cursor, for the playtest log.
func _menu_label(m: Dictionary) -> String:
	var opts: Array = m["options"]
	if opts.is_empty():
		return ""
	return String((opts[clampi(int(m["index"]), 0, opts.size() - 1)] as Dictionary).get("label", ""))


## Record an opened menu: its kind, how many rows it carries and where the cursor
## started. Each opener calls it right after `menu` is assigned.
func _log_menu_open() -> void:
	if menu == null:
		return
	PlayLog.event("menu_open", {"kind": String(menu.get("kind", "")),
		"rows": int(menu["options"].size()), "index": int(menu["index"]),
		"title": String(menu.get("subtitle", ""))})


## Wood/stone/berries/herbs as one compact string, the shape the playtest log
## records after anything that spends or earns materials.
func _stock_line() -> String:
	return "%d/%d/%d/%d" % [int(resources["wood"]), int(resources["stone"]),
		int(resources["berries"]), int(resources["herbs"])]


func handle_menu_input() -> void:
	var m = menu
	if m == null:
		return
	var n: int = m["options"].size()
	if pressed("menu_up"):
		m["index"] = (int(m["index"]) - 1 + n) % n
		PlayLog.event("menu_move", {"index": m["index"], "row": _menu_label(m)})
		Audio.sfx("ui")
	if pressed("menu_down"):
		m["index"] = (int(m["index"]) + 1) % n
		PlayLog.event("menu_move", {"index": m["index"], "row": _menu_label(m)})
		Audio.sfx("ui")
	for i in range(1, 10):
		if pressed("digit_%d" % i):
			if i <= n:
				m["index"] = i - 1
				execute_menu_option(i - 1, "digit")
				return
	if pressed("confirm"):
		execute_menu_option(int(m["index"]), "confirm")
		return
	var layout = menu_layout()
	if layout != null and mouse["inside"]:
		var mx: float = mouse["x"]
		var my: float = mouse["y"]
		var rows: Array = layout["rows"]
		for i in range(rows.size()):
			var r: Rect2 = rows[i]
			if mx >= r.position.x and mx <= r.position.x + r.size.x and my >= r.position.y and my <= r.position.y + r.size.y:
				if int(m["index"]) != i:
					PlayLog.event("menu_hover", {"index": i,
						"row": String((m["options"][i] as Dictionary).get("label", ""))})
				m["index"] = i
				if mouse["clicked"]:
					execute_menu_option(i, "click")
					return


## `source` is how the row was chosen — `digit`, `confirm`, `click`, or empty when
## a script called it — so the playtest log can tell a cursor selection from a
## direct one.
func execute_menu_option(i: int, source: String = "") -> void:
	var m = menu
	if m == null:
		return
	if i < 0 or i >= m["options"].size():
		return
	var opt: Dictionary = m["options"][i]
	var row := String(opt.get("label", ""))
	if phase == "night" and not bool(opt.get("night_ok", false)):
		PlayLog.event("menu_refused", {"row": row, "reason": "night"})
		Audio.sfx("error")
		toast("NIGHTFALL — REPAIRS ONLY", Palette.C["orange"], 2.0)
		return
	if opt.has("cost") and not TowerData.can_afford(resources, opt["cost"]):
		PlayLog.event("menu_refused", {"row": row, "reason": "cannot_afford",
			"cost": opt["cost"], "stock": _stock_line()})
		Audio.sfx("error")
		toast("NOT ENOUGH MATERIALS", Palette.C["red"], 1.8)
		return
	PlayLog.event("menu_select", {"menu": String(m.get("kind", "")), "i": i, "row": row,
		"via": source if source != "" else "script"})
	if opt.has("action"):
		opt["action"].call()
		# Camp is where a Long Night is saved: every row taken there is kept.
		if phase == "camp":
			SaveGame.save_run(self)


## Pure layout math shared with the renderer.
func menu_layout():
	if menu == null:
		return null
	var w := 322.0
	# Six rows (a full camp list with its back row) would overflow the screen at
	# the usual height, so the rows tighten instead of the panel leaving the frame.
	var n: int = menu["options"].size()
	var row_h := 34.0 if n <= 5 else 29.0
	# The marks menu carries a two-line detail strip under its rows. Reserving it
	# here grows that panel instead of clipping the strip against the footer.
	var detail_h := 24.0 if String(menu.get("kind", "")) == "marks" else 0.0
	var height := 48.0 + n * row_h + 22.0 + detail_h
	var x := roundf((480.0 - w) / 2.0)
	var y := roundf(maxf(10.0, minf(270.0 - height - 10.0, 135.0 - height / 2.0)))
	var rows: Array = []
	for i in range(n):
		rows.append(Rect2(x + 8.0, y + 44.0 + i * row_h, w - 16.0, row_h - 4.0))
	var out := {"x": x, "y": y, "w": w, "h": height, "rowH": row_h, "rows": rows}
	if detail_h > 0.0:
		out["detail"] = Rect2(x + 8.0, y + 44.0 + n * row_h + 2.0, w - 16.0, 18.0)
	return out


# --------------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------------

## One compact banner: title, subtitle and a life in seconds.
func show_banner(title: String, sub: String, duration: float = 3.0) -> void:
	banner = {
		"title": title, "sub": sub, "life": duration, "maxLife": duration,
	}
	Events.banner_shown.emit(title, sub)


## A short event line in the bottom-centre stack; the last three are drawn.
func toast(text: String, color: Color = Palette.C["cream2"], duration: float = 2.1) -> void:
	toasts.append({"text": text, "color": color, "life": duration, "maxLife": duration})
	PlayLog.event("toast", text)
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
			# Endless: `day` is the watch number; hold at the last campaign night.
			if mode == "endless":
				return float(GameData.nights.get(str(mini(day, cycle_nights())), {}).get("darkness", 0.8))
			return float(night_def().get("darkness", 0.8))
		"camp":
			return 0.55
		"dawn":
			return 0.55 * clampf(phaseTime / dawnLength, 0.0, 1.0)
		"gameover":
			return 0.72
		"win":
			return 0.1
		_:
			return 0.0
