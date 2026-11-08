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
var start_phase: String = ""
var open_menu: String = ""
var start_paused: bool = false
var build_tower: String = ""
var grant_resources: int = 0
var spawn_types: Array = []
var break_defense: bool = false
var force_tutorial: bool = false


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
	elif arg.begins_with("--phase="):
		start_phase = arg.substr(8)
	elif arg.begins_with("--open-menu="):
		open_menu = arg.substr(12)
	elif arg == "--paused":
		start_paused = true
	elif arg.begins_with("--build="):
		build_tower = arg.substr(8)
	elif arg.begins_with("--resources="):
		grant_resources = int(arg.substr(12))
	elif arg == "--break-defense":
		break_defense = true
	elif arg == "--tutorial":
		force_tutorial = true
	elif arg.begins_with("--spawn="):
		for t in arg.substr(8).split(","):
			if t != "":
				spawn_types.append(t)


func prepare(game_ref) -> void:
	game = game_ref
	if start_day > 1:
		game.day = start_day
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

	if grant_resources > 0:
		game.resources = {
			"wood": grant_resources,
			"stone": grant_resources,
			"berries": grant_resources,
			"herbs": grant_resources,
		}
	if build_tower != "" and game.world.pads.size() > 0:
		Towers.create(game, build_tower, game.world.pads[0])

	for t in spawn_types:
		Enemies.spawn(game, String(t), 0)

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
