extends Node
## Plays the lantern game's menus with real input events and measures what is on
## screen. godot --headless --path . tests/lantern_screens_check.tscn

const TMP := "user://lantern_screens_check.json"
const SCREEN := Rect2(0, 0, 960, 540)

var main: Node2D
var ui: LanternUI
var checks := 0
var failures := 0


func _ready() -> void:
	LanternSave.path = TMP
	_wipe()
	main = load("res://scenes/lantern.tscn").instantiate()
	add_child(main)
	ui = main.ui
	await _frames()
	await _test_layout()
	await _test_keys()
	await _test_hold()
	await _test_asking()
	await _test_leaving()
	await _test_settings()
	await _test_camp()
	await _test_panel()
	_wipe()
	print("== %d checks, %d failures ==" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _wipe() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	await _frames()


func _new_game(long_night := false) -> LanternGame:
	var g := LanternGame.new()
	main.game = g
	main.world.game = g
	ui.game = g
	ui.menus.clear()
	ui.close()
	g.start(long_night)
	main._seen_state = g.state
	await _frames()
	return g


func _ids() -> Array:
	return ui.buttons.map(func(b): return b[2]).filter(func(id): return id != "")


func _measure(what: String) -> void:
	var items := ui.buttons.filter(func(b): return b[2] != "")
	for b in items:
		check(SCREEN.encloses(b[0]), "%s: %s is on the screen" % [what, b[2]])
	for i in items.size():
		for j in i:
			check(not (items[i][0] as Rect2).intersects(items[j][0]), "%s: %s and %s do not overlap" % [what, items[i][2], items[j][2]])
	if ui.is_menu() and ui.screen() != "dawn":
		check(_ids().has(ui.focus), "%s: something has the focus" % what)


func _test_layout() -> void:
	for long_night in [false, true]:
		var g := await _new_game(long_night)
		_measure("day")
		ui.paused = true
		await _frames()
		_measure("pause")
		ui.open_settings()
		await _frames()
		_measure("settings")
		ui.menus.clear()
		g.begin_night()
		await _frames()
		_measure("night")
		if long_night:
			g._make_camp()
			await _frames()
			ui.gift_open = true
		else:
			g._night_won()
		await _frames()
		ui._open_for = 9.0
		await _frames()
		_measure("choice")
		g.state = "lost"
		await _frames()
		ui._open_for = 9.0
		await _frames()
		_measure("defeat")


func _test_keys() -> void:
	var g := await _new_game()
	await _key(KEY_ESCAPE)
	check(ui.screen() == "paused" and ui.focus == "RESUME", "Escape pauses, with Resume in focus")
	await _key(KEY_DOWN)
	check(ui.focus == "SETTINGS", "Down moves to Settings")
	await _key(KEY_ENTER)
	check(ui.screen() == "settings", "Enter opens Settings")
	await _key(KEY_ESCAPE)
	check(ui.screen() == "paused", "Escape goes back one step")
	await _key(KEY_ESCAPE)
	check(ui.screen() == "" and g.state == "day", "Escape again resumes")


func _test_hold() -> void:
	var g := await _new_game()
	g.begin_night()
	g._night_won()
	await _frames()
	ui._open_for = 0.0
	await _key(KEY_SPACE)
	ui.press(Vector2(480, 280))
	check(g.state == "dawn", "a bark or a click as dawn breaks teaches nothing")
	ui._open_for = 9.0
	await _frames()
	await _key(KEY_SPACE)
	check(g.state == "dawn", "nor does a late bark")
	await _key(KEY_ESCAPE)
	check(ui.screen() == "paused", "Escape pauses at dawn too")
	await _key(KEY_ESCAPE)
	ui._open_for = 9.0
	await _frames()
	var again := LanternGame.new()
	again.restore(JSON.parse_string(JSON.stringify(g.snapshot())))
	check(again.state == "dawn" and again.offer == g.offer and again.hearts == g.hearts, "dawn can be saved and continued")
	await _key(KEY_RIGHT)
	await _key(KEY_RIGHT)
	var second := g.offer[1]
	check(ui.focus == second, "Right moves to the second trick")
	await _key(KEY_ENTER)
	check(g.state == "day" and g.perks == [second], "Enter teaches it")


func _test_asking() -> void:
	var g := await _new_game()
	g.begin_night()
	ui.paused = true
	await _frames()
	ui.focus = "LEAVE"
	await _key(KEY_ENTER)
	check(g.state == "night", "leaving a night asks first")
	await _key(KEY_ENTER)
	check(g.state == "night", "a double press is not an answer")
	ui._ask_left = LanternUI.ASK_TIME - LanternUI.ASK_WAIT
	await _key(KEY_ENTER)
	check(g.state == "title" and ui.screen() == "title", "and leaves on the second press")


func _test_leaving() -> void:
	_wipe()
	var g := await _new_game()
	g.build(0, "arrow")
	ui.paused = true
	await _frames()
	ui.focus = "SAVE AND LEAVE"
	await _key(KEY_ENTER)
	var run := LanternSave.run()
	check(g.state == "title" and run.get("posts", []).size() == 1, "leaving by day keeps what was built today")


func _test_camp() -> void:
	var g := await _new_game(true)
	g.begin_night()
	ui.open_spot = 3
	await _frames()
	g._make_camp()
	await _frames()
	check(ui.open_spot < 0, "an open panel closes when the night ends")
	ui.press(Vector2(850, 505))
	await _frames()
	check(g.state == "camp" and ui.screen() == "gifts", "breaking camp offers the gift first")
	ui.press(Vector2(260, 260))
	await _frames()
	ui.press(Vector2(850, 505))
	check(g.state == "night", "and then goes")


func _test_settings() -> void:
	await _new_game()
	ui.open_settings()
	await _frames()
	ui.focus = "music"
	await _key(KEY_LEFT)
	check(ui.settings["music"] == 7 and int(LanternSave.read()["settings"]["music"]) == 7, "Left turns the music down and saves it")
	ui._change("music", 0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "music at zero is silent")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")), "and the effects are not")
	ui._change("music", 8)


func _test_panel() -> void:
	var g := await _new_game()
	for tended in [false, true]:
		for i in LanternMap.SPOTS.size():
			var size := Vector2(452, 134) if tended else Vector2(452, 208)
			var at: Vector2 = LanternMap.SPOTS[i]
			var r := LanternUI.panel_rect(at, size, 96 if tended else 24)
			check(SCREEN.encloses(r) and not r.has_point(at), "the panel for spot %d fits beside it" % i)
	for type in g.data["towers"]:
		var d: Dictionary = g.data["towers"][type]
		check(LanternStyle.width(d["desc"]) <= 432, "%s: its description fits" % type)
		for level in [1, 2]:
			check(LanternStyle.width("NEXT: " + LanternUI.gains(d, level)) <= 424, "%s: what level %d brings fits" % [type, level + 1])
	ui.open_spot = 0
	ui.only_types = ["arrow"]
	await _frames()
	check(_ids().filter(func(id): return g.data["towers"].has(id)) == ["arrow"], "the panel can offer one defense only")
	ui.only_types = []
	await _frames()
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	check(g.post_at(0) != null and ui.open_spot < 0, "a defense can be built with the keys")
