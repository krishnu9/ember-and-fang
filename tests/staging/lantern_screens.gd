extends Node
## Puts the lantern game into each screen in turn and saves a picture of it.
## xvfb-run godot --path . tests/staging/lantern_screens.tscn -- <folder> [name...]

const TMP := "user://lantern_screens.json"

var main: Node2D
var folder := ""
var only: PackedStringArray = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	only = args.slice(1)
	LanternSave.path = TMP
	main = load("res://scenes/lantern.tscn").instantiate()
	add_child(main)
	for shot in ["day_first", "build", "build_poor", "upgrade", "night", "night_late", "paused", "settings", "confirm", "dawn", "dawn_hurt",
			"badge", "camp", "gifts", "won", "lost", "lost_long"]:
		if only.is_empty() or only.has(shot):
			await _take(shot)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	get_tree().quit()


func _town(g: LanternGame) -> void:
	g.embers = 2000
	g.build(0, "arrow")
	g.build(1, "lantern")
	g.build(3, "brazier")
	g.build(4, "bramble")
	g.upgrade(g.post_at(0))
	g.embers = 145


func _take(shot: String) -> void:
	seed(7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	var g := LanternGame.new()
	var ui: LanternUI = main.ui
	main.game = g
	main.world.game = g
	ui.game = g
	ui.paused = false
	ui.close()
	ui._screen = "none"
	g.start(shot in ["badge", "camp", "gifts", "lost_long"])
	var run := 0.0
	match shot:
		"build":
			ui.open_spot = 2
		"build_poor":
			g.embers = 40
			ui.open_spot = 6
		"upgrade":
			_town(g)
			ui.open_spot = 0
		"night", "paused", "settings", "confirm":
			_town(g)
			g.night = 1
			g.begin_night()
			run = 12.0
		"night_late":
			_town(g)
			g.night = 3
			g.hearts = 3
			g.begin_night()
			run = 16.0
		"dawn", "dawn_hurt":
			_town(g)
			g.night = 1
			g.hearts = 10 if shot == "dawn" else 4
			g.leaked.assign([0, 0] if shot == "dawn" else [1, 2])
			g.perks.append("wick")
			g._night_won()
		"camp", "gifts", "badge":
			_town(g)
			g.hearts = 7
			g.cleared = 5
			g._make_camp()
			ui.gift_open = shot == "gifts"
		"won":
			_town(g)
			g.night = 4
			g.stats["kills"] = 212
			g._night_won()
		"lost", "lost_long":
			_town(g)
			g.night = 2
			g.begin_night()
			LanternSave.put("run", g.snapshot())
			g.cleared = 13 if shot == "lost_long" else 0
			g.hearts = 0
			g.state = "lost"
	for i in int(run / 0.05):
		if i == 150:
			g.bark()
		g.update(0.05)
	if shot in ["paused", "settings", "confirm"]:
		ui.paused = true
	if shot == "settings":
		ui.open_settings()
	main._seen_state = g.state
	main.set_process(shot != "badge")
	if shot == "badge":
		ui.mouse = Vector2(40, 90)
	g.dark = 1.0 if g.state in ["night", "lost", "camp"] else 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	# Past the hold, and with the button already asking.
	ui._open_for = 9.0
	if shot == "confirm":
		ui._asking = "LEAVE"
		ui._ask_left = 3.0
	if shot == "build":
		ui.focus = "mirror"
	if shot == "build_poor":
		ui.focus = "brazier"
	if shot == "upgrade":
		ui.focus = "upgrade"
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot + ".png"))
