extends Node
## Developer conveniences previously exposed through `window.__game` plus a
## headless/windowed screenshot hook for verification:
##
##   Godot --path . -- --auto-start --capture=user://shot.png --frames=30
##
## The last known Game instance is exposed as `Debug.game`.

var game = null
var capture_path: String = ""
var capture_frames: int = 30
var quit_after_capture: bool = true
var auto_start: bool = false
var start_day: int = 0
var start_cycle: int = 1
var start_phase: String = ""
var open_menu: String = ""
var start_paused: bool = false
## `--build=arrow:3,bramble:1` builds each type on the next free pad.
var build_specs: Array = []
var grant_resources: int = 0
## `--upgrades=tent:2,fire:2` sets camp upgrade levels for art capture.
var upgrade_specs: Dictionary = {}
var spawn_types: Array = []
var spawn_at := Vector2.INF
var break_defense: bool = false
var force_enrage: bool = false
var force_tutorial: bool = false
## `--rowan=gather` assigns an order at boot so the work pose can be captured.
var rowan_order_spec: String = ""


func _ready() -> void:
	for arg in OS.get_cmdline_args():
		_parse(arg)
	for arg in OS.get_cmdline_user_args():
		_parse(arg)
	# Before the main scene boots, so start_run() attaches the tutorial and
	# suppresses the normal first-run toast.
	if force_tutorial:
		SaveGame.tutorial_done = false


func _parse(arg: String) -> void:
	if arg.begins_with("--capture="):
		capture_path = arg.substr(10)
	elif arg.begins_with("--frames="):
		capture_frames = int(arg.substr(9))
	elif arg == "--keep-open":
		quit_after_capture = false
	elif arg == "--auto-start":
		auto_start = true
	elif arg.begins_with("--day="):
		start_day = int(arg.substr(6))
	elif arg.begins_with("--cycle="):
		start_cycle = int(arg.substr(8))
	elif arg.begins_with("--phase="):
		start_phase = arg.substr(8)
	elif arg.begins_with("--open-menu="):
		open_menu = arg.substr(12)
	elif arg == "--paused":
		start_paused = true
	elif arg.begins_with("--build="):
		for spec in arg.substr(8).split(","):
			if spec != "":
				build_specs.append(spec)
	elif arg.begins_with("--resources="):
		grant_resources = int(arg.substr(12))
	elif arg.begins_with("--upgrades="):
		for pair in arg.substr(11).split(","):
			var parts := String(pair).split(":")
			if parts.size() == 2:
				upgrade_specs[parts[0]] = int(parts[1])
	elif arg == "--break-defense":
		break_defense = true
	elif arg == "--enrage":
		force_enrage = true
	elif arg == "--tutorial":
		force_tutorial = true
	elif arg.begins_with("--rowan="):
		rowan_order_spec = arg.substr(8)
	elif arg.begins_with("--spawn="):
		for t in arg.substr(8).split(","):
			if t != "":
				spawn_types.append(t)
	elif arg.begins_with("--at="):
		var parts := arg.substr(5).split(",")
		if parts.size() == 2:
			spawn_at = Vector2(float(parts[0]), float(parts[1]))


func prepare(game_ref) -> void:
	game = game_ref
	if start_day > 1:
		game.day = start_day
	if start_cycle > 1:
		game.cycle = start_cycle
		game.capture_checkpoint()
		game.show_banner("CYCLE %d" % start_cycle, "THE FOREST GROWS STRONGER", 4.0, 1)
	if spawn_at.is_finite():
		game.dog.x = spawn_at.x
		game.dog.y = spawn_at.y
	if start_phase == "night" and game.phase == "day":
		game.begin_dusk()
		game.begin_night()
	elif start_phase == "title":
		game.setup_title()
	elif start_phase == "win":
		game.phase = "win"
		game.victoryPending = true
	elif start_phase == "gameover":
		game.phase = "gameover"
	elif start_phase == "dawn":
		game.phase = "dawn"
		game.phaseTime = 2.0

	for key in upgrade_specs.keys():
		game.upgrades[key] = upgrade_specs[key]
	if upgrade_specs.has("tent"):
		var tent_level: int = int(upgrade_specs["tent"])
		game.world.tent.maxHp = WorldLayout.TENT_MAX_HP + 40.0 * tent_level
		game.world.tent.hp = game.world.tent.maxHp

	if grant_resources > 0:
		game.resources = {
			"wood": grant_resources,
			"stone": grant_resources,
			"berries": grant_resources,
			"herbs": grant_resources,
		}
	var pad_index := 0
	for spec in build_specs:
		if pad_index >= game.world.pads.size():
			break
		var parts: PackedStringArray = String(spec).split(":")
		var level := 1
		if parts.size() > 1:
			level = clampi(int(parts[1]), 1, 3)
		var tower: Tower = Towers.create(game, parts[0], game.world.pads[pad_index])
		if tower != null:
			var stats: Dictionary = TowerData.DEFS[tower.type]["levels"][level - 1]
			tower.level = level
			tower.maxHp = stats["hp"]
			tower.hp = stats["hp"]
			pad_index += 1
	if pad_index > game.slots_total:
		# Debug builds bypass the slot budget; keep the HUD honest for captures.
		game.slots_total = pad_index

	for t in spawn_types:
		Enemies.spawn(game, String(t), 0)

	if force_enrage:
		for e in game.enemies:
			if e.type == "boss":
				e.hp = e.maxHp * 0.4
				e.web_cd = 0.0

	if break_defense and game.world.pads.size() > 0:
		var pad = game.world.pads[0]
		if pad.tower == null:
			Towers.create(game, "arrow", pad)
		pad.tower.broken = true
		pad.tower.hp = 0.0

	if open_menu == "pad" and game.world.pads.size() > 0:
		game.open_pad_menu(game.world.pads[0])
	elif open_menu == "camp":
		game.open_camp_menu()
	elif open_menu == "rowan":
		game.open_rowan_menu()
	if start_paused:
		game.paused = true

	if force_tutorial and game.tutorial == null:
		game.tutorial = Tutorial.new()

	if rowan_order_spec != "" and GameData.rowan_orders.has(rowan_order_spec):
		game.rowan_order = rowan_order_spec
		var target: Array = GameData.rowan_orders[rowan_order_spec]["target"]
		game.rowan.assign(rowan_order_spec, Vector2(float(target[0]), float(target[1])))
