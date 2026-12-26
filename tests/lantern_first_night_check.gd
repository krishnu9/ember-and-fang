extends Node
## Plays the main menu and the first night, partly with real input events.
## godot --headless --path . res://tests/lantern_first_night_check.tscn

const TMP := "user://lantern_first_night_check.json"
const DT := 0.05

var main: Node2D
var ui: LanternUI
var checks := 0
var failures := 0


func _ready() -> void:
	seed(5)
	LanternSave.path = TMP
	_wipe()
	_test_styles()
	_test_retry()
	main = load("res://scenes/lantern.tscn").instantiate()
	add_child(main)
	ui = main.ui
	await _frames()
	await _test_menu()
	await _test_first_night()
	await _test_replay()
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


## Everything the player owns, counted in embers.
func _worth(g: LanternGame) -> int:
	var sum := g.embers
	for p in g.posts:
		sum += p.spent
	return sum


## One order every half second, the way a player of that kind would give it.
func _act(g: LanternGame, style: String) -> void:
	var l := g.lesson
	if style in ["shown", "late"] and l.stump_cue() >= 0:
		g.build(l.stump_cue(), l.cards.back())
	elif style == "elsewhere" and l.step in ["build", "lamp"] and g.posts.size() < 3:
		g.build([0, 2, 10][g.posts.size()], "arrow")
	if l.step == "bark" and style != "biter" and not g.foes.is_empty() and g.foes[0].fighting:
		g.bark()
	var dark := g.foes.filter(func(f): return not f.lit)
	if style == "hunter" and not g.foes.is_empty():
		g.sic(g.foes[0])
	elif l.step != "bark" and not dark.is_empty():
		g.send(dark[0].pos + Vector2(30, 0))
	elif g.foes.is_empty() and not g.drops.is_empty():
		g.send(g.drops[0]["pos"])


func _test_styles() -> void:
	for style in ["shown", "late", "elsewhere", "biter", "hunter"]:
		var g := LanternGame.new()
		g.start_lesson()
		check(g.state == "night" and g.posts.size() == 1, "it opens at night with one tower")
		var t := 0.0
		var longest := 0
		var steps: Array[String] = []
		while g.lesson != null and t < 300.0:
			if not steps.has(g.lesson.step):
				steps.append(g.lesson.step)
			if fmod(t, 0.5) < DT and (style != "late" or g.lesson._clock > 14.0):
				_act(g, style)
			longest = maxi(longest, g.lesson.hint().split(" ", false).size())
			g.update(DT)
			t += DT
		print("  %s: %.0f seconds, %d towers, worth %d" % [style, t, g.posts.size(), _worth(g)])
		check(longest <= 5, "%s: a hint has at most five words" % style)
		check(g.lesson == null and t < 200.0, "%s: the lesson ends" % style)
		check(steps == ["light", "build", "lamp", "bark"], "%s: all four steps came" % style)
		check(g.hearts == 10 and g.stats["leaks"] == 0, "%s: nothing reached Rowan" % style)
		check(g.pip.ko <= 0.0, "%s: Pip stayed up" % style)
		check(_worth(g) == int(g.data["start_embers"]), "%s: worth as much as a run by day" % style)
		check(g.hold and g.state == "night" and g.wave == -1, "%s: the first wave waits" % style)
		for i in 400:
			g.update(DT)
		check(g.foes.is_empty() and g.wave == -1, "%s: however long it takes" % style)
		g.call_wave()
		for i in 80:
			g.update(DT)
		check(g.wave == 0 and not g.foes.is_empty(), "%s: and comes when called" % style)


func _test_retry() -> void:
	var g := LanternGame.new()
	g.start_lesson()
	g.end_lesson()
	g.build(6, "lantern")
	var had := g.embers
	g.call_wave()
	g.update(DT)
	g.hearts = 1
	g.spawn("crawler", 0, LanternMap.curve(0).get_baked_length() - 6.0)
	for i in 20:
		g.update(DT)
	check(g.state == "night" and g.retries == 1, "losing the tent on the first night does not end it")
	check(g.hold and g.wave == -1 and g.foes.is_empty(), "the same wave waits again")
	check(g.posts.size() == 2 and g.embers == had + 20 and g.hearts == 10, "with the towers, the embers and a little help")
	g.call_wave()
	g.update(DT)
	check(g.wave == 0, "and can be called again")
	# Skipping ends where a run by day starts.
	g.start_lesson()
	g.skip_lesson()
	var plain := LanternGame.new()
	plain.start()
	check(g.state == "day" and g.embers == plain.embers and g.posts.is_empty() and g.gentle, "skipping starts day 1 as always")
	# A run that did not begin with the lesson is lost as before.
	plain.begin_night()
	plain.hearts = 1
	plain.gap = 0.0
	plain.update(DT)
	plain.spawn("crawler", 0, LanternMap.curve(0).get_baked_length() - 6.0)
	for i in 20:
		plain.update(DT)
	check(plain.state == "lost", "a run by day can still be lost")


func _test_menu() -> void:
	check(ui.screen() == "title" and ui.focus == "five", "the menu opens on Five Nights")
	check(ui.buttons.map(func(b): return b[2]) == ["five", "long", "settings", "quit"], "with four rows and nothing to start over")
	await _key(KEY_DOWN)
	check(ui.focus == "long", "Down goes to the Long Night")
	for i in 60:
		ui.menu.update(DT)
	check(main.game.pip.pos.distance_to(LanternMenu.PIP + Vector2(0, 70)) < 4.0, "Pip walks to the row in focus")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	check(ui.screen() == "settings", "Enter opens the settings")
	await _key(KEY_ESCAPE)
	check(ui.screen() == "title" and ui.focus == "settings", "and Escape comes back to the same row")

	var g := LanternGame.new()
	g.start()
	g.build(0, "arrow")
	g.build(6, "lantern")
	g.night = 2
	LanternSave.put("run", g.snapshot())
	main.game.to_title()
	ui._screen = ""
	ui.focus = ""
	await _frames()
	check(main.game.posts.size() == 1 and main.game.posts[0].spot == 6, "a saved run shows its towers clear of the words")
	await _key(KEY_RIGHT)
	check(ui.focus == "five_over", "Right goes to Start Over")
	await _key(KEY_ENTER)
	check(ui.menu.going.is_null() and not LanternSave.run().is_empty(), "one press wipes nothing")
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	for i in 80:
		if ui.menu.going.is_valid():
			ui.menu.update(DT)
	await _frames()
	check(main.game.state == "day" and main.game.night == 2 and main.game.posts.size() == 2, "Enter on the row continues the run")


func _test_first_night() -> void:
	_wipe()
	main.game.to_title()
	await _frames()
	await _key(KEY_ENTER)
	check(ui.menu.going.is_valid() and ui.buttons.is_empty(), "the words fade while Pip runs home")
	main._click(Vector2(480, 270))
	await _frames()
	var g: LanternGame = main.game
	check(g.lesson != null and g.state == "night", "and a click begins the first night at once")
	check(LanternSave.run().is_empty(), "nothing is saved before the lesson is over")
	check(ui.buttons.map(func(b): return b[2]).filter(func(id): return id != "") == ["SKIP", "II"], "only Skip and Pause are on the screen")
	ui.open_spot = 7
	await _frames()
	check(ui._items().map(func(b): return b[2]) == ["arrow"], "the panel offers the bow alone")
	ui.close()
	await _frames()
	main._click(Vector2(500, 330))
	check(g.pip.post == Vector2(500, 330), "a click on the ground sends Pip")
	main._click(LanternMap.SPOTS[4] - Vector2(0, 30))
	check(ui.open_spot < 0 and g.pip.post == LanternMap.SPOTS[4] - Vector2(0, 30), "and so does a click on a tower")
	main._click(Vector2(837, 34))
	await _frames()
	check(g.state == "day" and g.lesson == null and g.embers == 180, "Skip goes to day 1 without asking")
	check(bool(LanternSave.read().get("taught", false)), "and the lesson is not shown again")
	check(not LanternSave.run().is_empty(), "and the run is kept")
	g.start_lesson()
	await _frames()
	g.end_lesson()
	await _frames()
	check(ui.buttons.any(func(b): return b[2] == "next"), "after the lesson the first wave has a button")
	g.build(6, "lantern")
	ui.paused = true
	await _frames()
	ui.focus = "SAVE AND LEAVE"
	await _key(KEY_ENTER)
	check(g.state == "title" and LanternSave.run()["posts"].size() == 2, "leaving before the first wave keeps what was built")


func _test_replay() -> void:
	var before := JSON.stringify(LanternSave.run())
	ui.open_settings()
	await _frames()
	check(ui.buttons.any(func(b): return b[2] == "replay"), "the settings offer the first night again")
	ui.focus = "replay"
	await _key(KEY_ENTER)
	var g: LanternGame = main.game
	check(g.lesson != null and g.practice, "which starts it as practice")
	g.end_lesson()
	await _frames()
	check(g.state == "title" and JSON.stringify(LanternSave.run()) == before, "and leaves the saved run alone")
	g.start()
	ui.paused = true
	await _frames()
	ui.open_settings()
	await _frames()
	check(not ui.buttons.any(func(b): return b[2] == "replay"), "in a run the settings do not offer it")
