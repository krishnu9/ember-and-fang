extends Node
## Saves pictures of the main menu and of each moment of the first night.
## xvfb-run godot --path . res://tests/staging/lantern_first_night.tscn -- <folder> [name...]

const TMP := "user://lantern_first_night.json"

var main: Node2D
var folder := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	var only := args.slice(1)
	LanternSave.path = TMP
	main = load("res://scenes/lantern.tscn").instantiate()
	add_child(main)
	main.set_process(false)
	for shot in ["menu_first", "menu_back", "menu_long", "menu_wipe", "menu_leaving", "light", "lit", "build", "lamp", "bark", "ready", "again"]:
		if only.is_empty() or only.has(shot):
			await _take(shot)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	get_tree().quit()


func _run(g: LanternGame, seconds: float) -> void:
	for i in int(seconds / 0.05):
		g.update(0.05)


func _take(shot: String) -> void:
	seed(7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	var g: LanternGame = main.game
	var ui: LanternUI = main.ui
	ui.close()
	g.particles.clear()
	g.floaters.clear()
	ui.mouse = Vector2(-9, -9)
	if shot in ["menu_back", "menu_long", "menu_wipe"]:
		g.start()
		g.embers = 2000
		for row in [[4, "arrow"], [6, "lantern"], [7, "arrow"], [5, "brazier"], [1, "bramble"]]:
			g.build(row[0], row[1])
		g.night = 2
		g.embers = 140
		LanternSave.put("run", g.snapshot())
		g.long_night = true
		g.watch = 2
		g.cleared = 10
		LanternSave.put("long_run", g.snapshot())
		LanternSave.put("best_wave", 12)
	if shot.begins_with("menu"):
		g.to_title()
		ui._screen = ""
		await get_tree().process_frame
		await get_tree().process_frame
		ui.focus = {"menu_long": "long", "menu_wipe": "five_over"}.get(shot, "five")
		if shot == "menu_wipe":
			ui.ask_first("five_over", func(): pass)
		for i in 60:
			ui.menu.update(0.05)
		if shot == "menu_leaving":
			ui.menu.going = func(): pass
			for i in 6:
				ui.menu.update(0.05)
		g.dark = 1.0
		g._update_lights()
	else:
		g.start_lesson()
		g.dark = 1.0
		var next := {"build": 1, "lamp": 2, "bark": 3}
		if shot in ["light", "lit"]:
			_run(g, 5.5)
			if shot == "lit":
				g.send(Vector2(522, 322))
				_run(g, 1.75)
		elif next.has(shot):
			g.stats["fetched"] = 5
			g.foes.clear()
			if shot != "build":
				g.build(7, "arrow")
				g.send(Vector2(690, 110))
			if shot == "bark":
				g.build(5, "lantern")
				g.send(Vector2(640, 296))
			_run(g, 0.1)
			g.foes.clear()
			_run(g, 2.0)
			g.foes.clear()
			g.lesson._enter(LanternLesson.STEPS[next[shot]])
			_run(g, {"build": 6.0, "lamp": 5.5, "bark": 2.9}[shot])
			if shot == "lamp":
				ui.open_spot = 5
				await get_tree().process_frame
				await get_tree().process_frame
				ui.focus = "lantern"
			if shot == "bark":
				g.bark()
				_run(g, 0.2)
		else:
			g.build(7, "arrow")
			g.build(5, "lantern")
			g.end_lesson()
			g.retries = int(shot == "again")
	main._seen_state = g.state
	main._in_lesson = g.lesson != null
	await get_tree().process_frame
	await get_tree().process_frame
	main.world.queue_redraw()
	main._push_lights()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot + ".png"))
