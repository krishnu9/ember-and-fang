class_name LanternUI
extends Node2D
## Everything above the night: eyes in the dark, embers, shots, bars, the display
## and the menus. It also owns the click targets, so what is drawn is what can be
## pressed. `LanternStyle` holds the look; design/ux/ holds the reasons.

## Emitted before the run is dropped for the title, so it can still be saved.
signal leaving

const INK := LanternStyle.INK
## A screen the game opens by itself shows its choices only after this long, so a
## click or a bark meant for the fight never picks one.
const HOLD := 0.9
const ASK_TIME := 3.0
## The second half of a double click is not an answer.
const ASK_WAIT := 0.4
const VOID := Rect2(0, 0, 960, 540)

var game: LanternGame
var mouse := Vector2(-100, -100)
var hover_spot := -1
var hover_foe: LanternGame.Foe = null
var open_spot := -1
## The gift at the camp fire opens only when it is clicked.
var gift_open := false
## Menus over the game, the open one last: "paused" and "settings".
var menus: Array[String] = []
var paused: bool:
	get:
		return menus.has("paused")
	set(on):
		menus.assign(["paused"] if on else [])
## Click targets drawn this frame, topmost last: [Rect2, Callable, id] and, for a
## setting, a Callable that takes -1 or 1. An id of "" only blocks the world.
var buttons: Array = []
## The id of the item that Enter presses. Mouse, keys and controller share it.
var focus := ""
## When not empty, the build panel offers only these. The first night uses it.
var only_types: Array = []
## Set by whoever owns the first night; adds "play it again" to the settings.
var replay_first_night := Callable()
var menu := LanternMenu.new(self)
var settings := {"music": 8, "sound": 8, "shake": true}

var _screen := ""
var _open_for := 0.0
## False while something is drawn beneath a menu: no hover, no targets.
var _live := true
var _notice := ""
var _notice_left := 0.0
var _panel_from := 0
var _asking := ""
var _ask_left := 0.0
var _last_mouse := Vector2(-100, -100)
## What the display says about the thing under the mouse.
var _tip := ""
## The saved run and the record of each mode: the five nights, then the Long Night.
var _runs := [{}, {}]
var _bests := [0, 0]
var _run_seen_in := ""


func _process(dt: float) -> void:
	_open_for += dt
	_ask_left -= dt
	_notice_left -= dt
	if game != null and game.state == "title":
		menu.update(dt)
	if _ask_left <= 0.0:
		_asking = ""
	if mouse != _last_mouse:
		_last_mouse = mouse
		var under := _button_at(mouse)
		if not under.is_empty() and under[2] != "":
			focus = under[2]
		elif not is_menu():
			focus = ""
	queue_redraw()


func close() -> void:
	open_spot = -1
	gift_open = false


## The screen that takes input now, or "" for the game itself.
func screen() -> String:
	if not menus.is_empty():
		return menus.back()
	if game.state in ["title", "dawn", "won", "lost"]:
		return game.state
	if gift_open and game.state == "camp" and not game.offer.is_empty():
		return "gifts"
	return "build" if open_spot >= 0 else ""


## True when the screen covers the game. The build panel does not.
func is_menu() -> bool:
	return screen() not in ["", "build"]


## One step back. False when there is nothing to leave.
func back() -> bool:
	if not menus.is_empty():
		menus.pop_back()
	elif open_spot >= 0 or gift_open:
		close()
	else:
		return false
	Audio.sfx("ui")
	return true


## A short word in place of the advice.
func say(s: String) -> void:
	_notice = s
	_notice_left = 2.0


func open_settings() -> void:
	menus.append("settings")


func _button_at(at: Vector2) -> Array:
	for i in range(buttons.size() - 1, -1, -1):
		if (buttons[i][0] as Rect2).has_point(at):
			return buttons[i]
	return []


## Runs the button under `at`. False means the click is for the world.
func press(at: Vector2) -> bool:
	var b := _button_at(at)
	if b.is_empty():
		return false
	(b[1] as Callable).call()
	return true


## Arrows, WASD, Enter, Escape and a controller, for whichever screen is open.
func menu_input(event: InputEvent) -> bool:
	var key := event as InputEventKey
	var on := screen()
	if on == "" or event.is_released():
		return false
	if event.is_action_pressed("ui_cancel"):
		if on == "dawn":
			paused = true
			return true
		return back()
	var keys := {KEY_W: Vector2.UP, KEY_S: Vector2.DOWN, KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT}
	var dir: Vector2 = keys.get(key.physical_keycode, Vector2.ZERO) if key != null else Vector2.ZERO
	for action in {"ui_up": Vector2.UP, "ui_down": Vector2.DOWN, "ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT}:
		if event.is_action_pressed(action, true):
			dir = {"ui_up": Vector2.UP, "ui_down": Vector2.DOWN, "ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT}[action]
	if dir != Vector2.ZERO:
		move_focus(dir)
		return true
	# Space still barks while a stump is open: the night does not wait for the panel.
	# At dawn it is most likely a late bark, so it teaches nothing.
	if event.is_action_pressed("ui_accept") and not (on in ["build", "dawn"] and key != null and key.physical_keycode == KEY_SPACE):
		for b in _items():
			if b[2] == focus:
				(b[1] as Callable).call()
				return true
		return is_menu()
	return false


## What the keys can reach: with the build panel open, only the panel.
func _items() -> Array:
	return buttons.slice(_panel_from if screen() == "build" else 0).filter(func(b): return b[2] != "")


## To the nearest item that way. On a setting, left and right change it instead.
func move_focus(dir: Vector2) -> void:
	var items := _items()
	var now := items.filter(func(b): return b[2] == focus)
	if items.is_empty():
		return
	if now.is_empty():
		focus = items[0][2]
		return
	if dir.x != 0.0 and now[0].size() > 3:
		(now[0][3] as Callable).call(int(dir.x))
		return
	var from := (now[0][0] as Rect2).get_center()
	var best := INF
	for b in items:
		var off := (b[0] as Rect2).get_center() - from
		var ahead := off.dot(dir)
		var far := ahead + absf(off.dot(dir.orthogonal())) * 2.0
		if ahead > 1.0 and far < best:
			best = far
			focus = b[2]


func load_settings() -> void:
	var saved = LanternSave.read().get("settings", {})
	if saved is Dictionary:
		for key in ["music", "sound"]:
			settings[key] = clampi(int(saved.get(key, settings[key])), 0, 10)
		settings["shake"] = bool(saved.get("shake", true))
	Audio.set_levels(settings["music"] / 8.0, settings["sound"] / 8.0)


func _change(key: String, value: Variant) -> void:
	settings[key] = value
	LanternSave.put("settings", settings)
	Audio.set_levels(settings["music"] / 8.0, settings["sound"] / 8.0)
	Audio.sfx("ui")


func refresh_hover() -> void:
	hover_spot = -1
	hover_foe = null
	for b in buttons:
		if (b[0] as Rect2).has_point(mouse):
			return
	var near := 30.0
	if game.state == "night":
		for f in game.foes:
			var r := 48.0 if f.type == "boss" else 26.0
			var d := (f.body() + Vector2(0, -30 if f.type == "boss" else -12)).distance_to(mouse)
			if d < r and d < near + 20.0:
				near = d - 20.0
				hover_foe = f
	if hover_foe != null:
		return
	for i in LanternMap.SPOTS.size():
		var at: Vector2 = LanternMap.SPOTS[i]
		var p := game.post_at(i)
		# During the lesson a tower is not a menu: the click is for the ground by it.
		if p != null and game.lesson != null:
			continue
		var box := Rect2(at + Vector2(-26, -18), Vector2(52, 34)) if p == null else Rect2(at + Vector2(-22, -76), Vector2(44, 88))
		if box.has_point(mouse):
			hover_spot = i


func _draw() -> void:
	if game == null:
		return
	buttons.clear()
	_tip = ""
	if screen() != _screen:
		var from := _screen
		_screen = screen()
		_open_for = 0.0
		_asking = ""
		focus = ""
		if _screen == "title":
			if from == "settings":
				focus = "settings"
			else:
				menu.open()
	_live = not is_menu()
	_world_marks()
	_particles()
	if game.state in ["day", "night", "camp", "dawn"]:
		_hud()
	if game.state in ["day", "night", "camp"]:
		_waves_badges()
		if game.state == "camp" and not game.offer.is_empty():
			_gift_marker()
		if open_spot >= 0:
			_build_panel()
		if _live:
			_hint()
	_live = true
	match _screen:
		"title":
			menu.draw()
		"gifts":
			_gifts()
		"dawn":
			_dawn()
		"won", "lost":
			_ending()
		"paused":
			_paused()
		"settings":
			_settings()


# --- Marks in the world ---------------------------------------------------

func _ring(at: Vector2, r: float, col: Color, w := 2.0) -> void:
	draw_set_transform(at.round(), 0.0, Vector2(1.0, 1.0 / LanternMap.SLANT))
	draw_arc(Vector2.ZERO, r, 0, TAU, 72, col, w)
	draw_set_transform(Vector2.ZERO)


func _world_marks() -> void:
	# Moonlight on the edges of towers in the dark, so they can still be found.
	for p in game.posts:
		# Not through a snuffer that sits on it.
		if game.dark > 0.0 and not game.is_lit(p.pos) and (p.out or p.smother == 0.0):
			LanternArt.stamp(self, LanternArt.rim(LanternArt.tower_frame(p, game.time)), p.pos, LanternArt.TOWER_FOOT, p.left,
				Color(0.55, 0.68, 0.9, 0.5 * game.dark))
	# A brazier's flame rises out of its own pool of light, so it is lit again here.
	for p in game.posts:
		if p.type == "brazier" and p.smother == 0.0 and game.dark > 0.0:
			var fire := Rect2(0, 0, 88, LanternArt.BRAZIER_RIM[p.level - 1])
			draw_texture_rect_region(LanternArt.tex(LanternArt.tower_frame(p, game.time)),
				Rect2(p.pos.round() - LanternArt.TOWER_FOOT, fire.size), fire)
	# An owl's eyes shine, and what it watches is seen in full.
	for p in game.posts:
		if p.type == "owl" and p.web <= 0.0 and game.dark > 0.4 and not game.is_lit(p.pos):
			for at: Vector2 in LanternArt.OWL_EYES[p.level - 1]:
				var mid := (p.pos + at * Vector2(-1 if p.left else 1, 1)).round()
				draw_rect(Rect2(mid + Vector2(-6, -2), Vector2(4, 4)), Palette.C["ember"])
				draw_rect(Rect2(mid + Vector2(2, -2), Vector2(4, 4)), Palette.C["ember"])
	for f in game.foes:
		if f.watched:
			LanternArt.stamp(self, LanternArt.tex(LanternArt.foe_frame(f, game.time)), f.body(), LanternArt.foe_foot(f), f.left, Color(0.8, 0.85, 1.0))
			_ring(f.pos, 34.0 if f.type == "boss" else 18.0, Palette.C["ember"])
	# A spider in the dark is only eyes and an edge: seen, but not shootable.
	for f in game.foes:
		if f.clinging and f.prey != null and f.prey.smother > 0.0:
			# The light it has caught leaks out below the bell until the lamp dies.
			var left := 1.0 - f.meal / float(game.data["enemies"][f.type]["snuff_time"])
			var leak := LanternArt.foe_frame(f, game.time).replace("cling", "leak")
			LanternArt.stamp(self, LanternArt.tex(leak), f.body(), LanternArt.foe_foot(f), f.left,
				Color(1, 1, 1, f.prey.smother * (0.25 + 0.65 * left)))
		if not f.lit and game.dark > 0.4:
			LanternArt.stamp(self, LanternArt.rim(LanternArt.foe_frame(f, game.time)), f.body(), LanternArt.foe_foot(f), f.left,
				Color(Palette.C["blue3"], 0.6 * game.dark))
			_eyes(f)
		if f.hp < f.max_hp and (f.lit or f == game.marked):
			var boss := f.type == "boss"
			# Under a spider on a lamp, where it hides neither the bell nor the warning.
			_bar(f.body() + Vector2(-32 if boss else -14, -102 if boss else (16 if f.clinging else -50)), 64 if boss else 28, f.hp / f.max_hp, Palette.C["eye"])
		if f == game.marked or f == hover_foe:
			var r := 44.0 if f.type == "boss" else 22.0
			_corners(f.body() + Vector2(0, -r * 0.6), r, Palette.C["gold"] if f == game.marked else Palette.C["cream"])
		# A sac about to burst glows, so an aimed shot can be seen in the dark too.
		if f.windup > 0.0 and not f.lit:
			var sac := (f.pos + Vector2(12 if f.left else -12, -20)).round()
			draw_circle(sac, 9, Color(Palette.C["tealGlow"], 0.35))
			draw_circle(sac, 6, Palette.C["tealGlow"])
	for e in game.drops:
		if e["life"] < 4.0 and int(e["life"] * 8.0) % 2 == 0:
			continue
		var at: Vector2 = e["pos"]
		LanternArt.stamp(self, LanternArt.tex("ember_%d" % (int(game.time * 8.0 + at.x) % 3)), at + Vector2(0, sin(game.time * 5.0 + at.x) * 2.0), Vector2(10, 18))
	for s in game.shots:
		var at: Vector2 = (s["pos"] as Vector2).round()
		match s["kind"]:
			"web":
				draw_circle(at, 6, Palette.C["web"])
				draw_circle(at, 3, Palette.C["white"])
			"arrow":
				var dir := ((s["to"] as Vector2) - at).normalized() * 9.0
				draw_line(at - dir, at + dir, INK, 4.0)
				draw_line(at - dir, at + dir, Palette.C["cream"], 2.0)
				draw_line(at - dir, at - dir * 0.6, Palette.C["red"], 4.0)
			"catapult":
				LanternArt.shadow(self, (s["from"] as Vector2).lerp(s["to"], s["t"]), 7, 4)
				draw_circle(at, 7, INK)
				draw_circle(at, 6, Palette.C["stone4"])
				draw_circle(at + Vector2(-2, -2), 3, Palette.C["white"])
			"venom":
				# The ring is where it lands: Pip only has to be outside it.
				_ring(s["to"], float(s["splash"]), Color(Palette.C["tealGlow"], 0.9))
				_ring(s["to"], float(s["splash"]) * float(s["t"]), Color(Palette.C["tealGlow"], 0.5))
				draw_circle(at, 7, INK)
				draw_circle(at, 6, Palette.C["green6"])
				draw_circle(at, 4, Palette.C["tealGlow"])
			_:
				draw_circle(at, 7, Palette.C["orange"])
				draw_circle(at, 4, Palette.C["ember"])
	for p in game.posts:
		if p.web > 0.0:
			_warning("web", p.pos + Vector2(0, -98 - 8 * p.level), p.web / float(game.data["web_time"]))
		elif p.out:
			_warning("out", p.pos + Vector2(0, -80 - LanternGame.perch_of(p).y), 0.0)
		elif game.lesson != null and game.lesson.blind(p):
			_warning("blind", p.pos + Vector2(0, -92), 0.0)
		elif p.smother > 0.0:
			_warning("bell", p.pos + Vector2(0, -80 - LanternGame.perch_of(p).y), _light_left(p))
	_lesson_cues()
	var pip := game.pip
	if pip.ko > 0.0:
		_bar(pip.pos + Vector2(-20, -40), 40, 1.0 - pip.ko / float(game.data["dog"]["ko_time"]), Palette.C["cream"])
	elif pip.hp < pip.max_hp:
		_bar(pip.pos + Vector2(-20, -58), 40, pip.hp / pip.max_hp, Palette.C["blue4"] if pip.hp > pip.max_hp * 0.35 else Palette.C["orange"])
	var spot := open_spot if open_spot >= 0 else hover_spot
	if spot >= 0:
		var p := game.post_at(spot)
		if p != null:
			# On the upgrade button, the reach of the next level.
			_reach(p.type, p.pos, mini(3, p.level + int(open_spot >= 0 and focus == "upgrade")))
		elif open_spot >= 0 and game.data["towers"].has(focus):
			_reach(focus, LanternMap.SPOTS[spot], 1)


## The first night points at the ground or at a stump before it uses words.
func _lesson_cues() -> void:
	if game.lesson == null or open_spot >= 0:
		return
	var at := game.lesson.ground_cue()
	if at.is_finite():
		_ring(at, 15.0 + 2.0 * sin(game.time * 6.0), Palette.C["cream"], 3.0)
	var i := game.lesson.stump_cue()
	if i >= 0:
		at = LanternMap.SPOTS[i]
		LanternArt.stamp(self, LanternArt.tex("stump"), at, Vector2(28, 16), false, Color(1, 1, 1, 0.75 + 0.25 * sin(game.time * 5.0)))
		_ring(at, 36.0 + 2.0 * sin(game.time * 5.0), Palette.C["gold"], 2.0)


func _eyes(f: LanternGame.Foe) -> void:
	var at := (f.body() + LanternArt.face(f) * Vector2(-1 if f.left else 1, 1)).round()
	for e: Rect2 in LanternArt.EYES[f.type]:
		if f.left:
			e.position.x = -e.end.x
		draw_rect(Rect2(at + e.position, e.size), Palette.C["eye"])


## How much of the spider's meal is left before it puts the lamp out.
func _light_left(p: LanternGame.Post) -> float:
	for f in game.foes:
		if f.prey == p:
			return 1.0 - f.meal / float(game.data["enemies"][f.type]["snuff_time"])
	return 1.0


## A sign over a post in trouble. The picture says what is wrong, and the line
## under it how long that lasts.
func _warning(kind: String, at: Vector2, left: float) -> void:
	at.y = maxf(at.y, 58.0) + (2.0 if int(game.time * 3.0) % 2 == 0 else 0.0)
	var r := Rect2(at.round() - Vector2(12, 12), Vector2(24, 24))
	draw_rect(r.grow(2), INK)
	draw_rect(r, Palette.C["cream"])
	draw_rect(r.grow(-1), INK)
	draw_texture(LanternArt.tex("sign_" + kind), r.position + Vector2(4, 3))
	if left > 0.0:
		draw_rect(Rect2(r.position + Vector2(2, 20), Vector2(roundf(20.0 * clampf(left, 0.0, 1.0)), 2)), Palette.C["cream"])


func _reach(type: String, at: Vector2, level: int) -> void:
	var d: Dictionary = game.data["towers"][type]
	if d.has("light"):
		_ring(at, d["light"][level - 1], Color(Palette.C["gold"], 0.9))
	if d.has("beam"):
		_ring(at, d["beam"][level - 1], Color(Palette.C["ember"], 0.9))
	if float(d["range"]) > 0.0:
		_ring(at, d["range"], Color(Palette.C["cream"], 0.9))


func _corners(at: Vector2, r: float, col: Color) -> void:
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var c: Vector2 = (at + Vector2(sx * r, sy * r * 0.8)).round()
			draw_rect(Rect2(c - Vector2(8 if sx > 0 else 0, 0), Vector2(8, 2)), col)
			draw_rect(Rect2(c - Vector2(2 if sx > 0 else 0, 8 if sy > 0 else 0), Vector2(2, 8)), col)


func _bar(at: Vector2, w: float, pct: float, col: Color) -> void:
	at = at.round()
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(w + 4, 8)), INK)
	draw_rect(Rect2(at, Vector2(roundf(w * clampf(pct, 0, 1)), 4)), col)


func _particles() -> void:
	for p in game.particles:
		var a := clampf(p["life"] / p["maxLife"], 0.0, 1.0)
		if p["type"] == "ring":
			_ring(Vector2(p["x"], p["y"]), minf(p["radius"], p["maxRadius"]), Color(p["color"], a), 3.0)
		else:
			draw_rect(Rect2(roundf(p["x"]), roundf(p["y"]), p["size"] + 1, p["size"] + 1), Color(p["color"], a))
	for f in game.floaters:
		var a := minf(1.0, f["life"] / f["maxLife"] * 2.0)
		BitmapFont.draw_text(self, f["text"], f["x"], f["y"], Color(f["color"], a),
			{"scale": f["scale"], "align": "center", "shadow": Color(INK, a)})


# --- Pieces ---------------------------------------------------------------

func _text(s: String, x: float, y: float, col: Color, size := 2, align := "left") -> void:
	LanternStyle.text(self, s, x, y, col, size, align)


## Adds a click target. The first main one takes the focus when a menu opens.
func _target(r: Rect2, act: Callable, id: String, primary := false, adjust := Callable()) -> void:
	if not _live:
		return
	if primary and focus == "" and is_menu():
		focus = id
	buttons.append([r, act, id] if adjust.is_null() else [r, act, id, adjust])


func _button(r: Rect2, label: String, act: Callable, on := true, primary := false, id := label, danger := false) -> void:
	_target(r, act if on else func(): Audio.sfx("error"), id, primary)
	LanternStyle.button(self, r, label, {"on": on, "primary": primary, "focus": _live and focus == id, "danger": danger})


## A button for something that cannot be undone: it asks on itself, then acts.
func _asking_button(r: Rect2, label: String, ask: String, act: Callable) -> void:
	if _asking == label:
		_button(r, ask, func():
			if ASK_TIME - _ask_left >= ASK_WAIT:
				_asking = ""
				act.call(), true, false, label, true)
	else:
		_button(r, label, func(): _asking = label; _ask_left = ASK_TIME; Audio.sfx("ui"), true, false, label)


func is_asking(id: String) -> bool:
	return _asking == id


## For a target that draws its own question: the first press asks, a later one acts.
func ask_first(id: String, act: Callable) -> void:
	if _asking != id:
		_asking = id
		_ask_left = ASK_TIME
		Audio.sfx("ui")
	elif ASK_TIME - _ask_left >= ASK_WAIT:
		_asking = ""
		act.call()


## Text on its own dark plate, for words that sit on the world.
func _plate(r: Rect2, tip := "") -> void:
	LanternStyle.panel(self, r)
	_target(r, func(): pass, "")
	if tip != "" and _live and r.has_point(mouse):
		_tip = tip


func _window(r: Rect2) -> void:
	draw_rect(VOID, Color(0.05, 0.04, 0.1, 0.5 * minf(1.0, _open_for / 0.2)))
	buttons.append([VOID, func(): pass, ""])
	LanternStyle.window(self, r)


# --- The display ----------------------------------------------------------

func _hud() -> void:
	_run_seen_in = ""
	if game.lesson != null:
		_lesson_hud()
		return
	_plate(Rect2(14, 14, 248, 40), "ROWAN'S SLEEP. EVERY SPIDER THAT REACHES HIM TAKES SOME, AND BIG ONES TAKE MORE.")
	draw_texture_rect(LanternArt.tex("ember_0"), Rect2(22, 20, 24, 26), false)
	_text(str(game.embers), 50, 27, Palette.C["ember"])
	# Rowan's sleep: what the spiders are really eating.
	var low := game.hearts <= 3
	var hurt: bool = game._heart_flash > 0.0 and int(game.time * 14.0) % 2 == 0
	_text("WAKING" if low else "ROWAN", 101, 27, Palette.C["eye"] if low else Palette.C["cream"])
	for i in 10:
		var bit := Rect2(180 + i * 8, 26, 6, 16)
		if i < game.hearts:
			draw_rect(bit, Palette.C["white"] if hurt else (Palette.C["eye"] if low else Palette.C["cream"]))
		else:
			draw_rect(bit.grow(-1), LanternStyle.EDGE, false, 2.0)
	var label := _when()
	var w := LanternStyle.width(label) + 24
	_plate(Rect2(900 - w, 14, w, 40))
	_text(label, 888, 27, Palette.C["cream"], 2, "right")
	if game.state != "dawn":
		_button(Rect2(908, 14, 38, 40), "II", func(): paused = true)
	if game.state == "day":
		_button(Rect2(762, 484, 184, 42), "START NIGHT", func(): close(); game.begin_night(), true, true)
	elif game.state == "camp":
		_button(Rect2(762, 484, 184, 42), "BREAK CAMP", _break_camp, true, true)
	elif game.state == "night":
		_bark_button()
		if game.hold:
			_button(Rect2(752, 484, 194, 42), "CALL WAVE %d" % (game.wave + 2), game.call_wave, true, true, "next")
		elif game.gap > 0.0 and game.wave >= 0:
			_button(Rect2(752, 484, 194, 42), "NEXT WAVE  %d" % ceili(game.gap), game.call_wave, true, false, "next")


## The first night brings the display in piece by piece, as each part starts to matter.
func _lesson_hud() -> void:
	if game.stats["fetched"] > 0 or game.lesson.step != "light":
		_plate(Rect2(14, 14, 90, 40))
		draw_texture_rect(LanternArt.tex("ember_0"), Rect2(22, 20, 24, 26), false)
		_text(str(game.embers), 50, 27, Palette.C["ember"])
	if game.lesson.shows_bark:
		_bark_button()
	_button(Rect2(776, 14, 122, 40), "SKIP", func(): close(); game.skip_lesson())
	_button(Rect2(908, 14, 38, 40), "II", func(): paused = true)


## A gift left at the fire is lost for good, so it is offered once more.
func _break_camp() -> void:
	close()
	if game.offer.is_empty():
		game.begin_night()
	else:
		gift_open = true


func _when() -> String:
	if game.long_night:
		return {"day": "THE LAST DAYLIGHT", "camp": "CAMP   %d WAVES CLEARED" % game.cleared}.get(game.state,
			"WAVE %d   CAMP AT %d" % [game.long_wave(), (game.watch + 1) * game.wave_count()])
	if game.state == "night":
		return "NIGHT %d   WAVE %d OF %d" % [game.night + 1, maxi(1, game.wave + 1), game.wave_count()]
	return "DAY %d OF %d" % [game.night + (2 if game.state == "dawn" else 1), game.data["nights"].size()]


func _bark_button() -> void:
	var r := Rect2(14, 470, 122, 56)
	var pip := game.pip
	var down := pip.ko > 0.0
	var ready := pip.bark_cd <= 0.0 and not down
	_button(r, "", func(): game.bark(), true, ready, "bark")
	var col: Color = INK if ready else Palette.C["cream"]
	var word := "BARK" if ready else ("%d" % ceili(pip.ko if down else pip.bark_cd))
	LanternStyle.text(self, word, r.get_center().x, r.position.y + 7, col, 3, "center", false)
	LanternStyle.text(self, "PIP DOWN" if down else ("SPACE" if ready else "TO BARK"), r.get_center().x, r.position.y + 33, col, 2, "center", false)
	if not ready and not down:
		var full := float(game.data["dog"]["bark_cd"]) - (4.0 if game.perks.has("bark") else 0.0)
		draw_rect(Rect2(r.position + Vector2(0, r.size.y - 4), Vector2(roundf(r.size.x * clampf(1.0 - pip.bark_cd / full, 0.0, 1.0)), 4)), Palette.C["gold"])
	if _live and r.has_point(mouse):
		_ring(pip.pos, game.bark_radius(), Color(Palette.C["gold"], 0.9))


## What comes next and from where, at the mouth of each lane. No secrets: a
## defense can only be planned against a threat that has been shown.
func _waves_badges() -> void:
	if game.lesson != null or game.state == "night" and game.gap <= 0.0:
		return
	var by_lane := [{}, {}]
	for g in game.next_wave():
		var lane: Dictionary = by_lane[int(g["lane"])]
		lane[g["type"]] = int(lane.get(g["type"], 0)) + int(g["count"])
	for i in 2:
		var kinds: Dictionary = by_lane[i]
		if kinds.is_empty():
			continue
		var names: PackedStringArray = []
		for type in kinds:
			names.append("%d %s" % [kinds[type], game.data["enemies"][type]["name"]])
		# Clear of the west path and of every tower.
		var r := Rect2(Vector2(14, 70) if i == 0 else Vector2(396, 14), Vector2(32.0 + kinds.size() * 90.0, 46))
		_plate(r, "NEXT FROM THE %s: %s" % [LanternMap.LANE_NAMES[i], ", ".join(names)])
		var x := r.position.x + 8
		for type in kinds:
			var t := LanternArt.tex("spiders/%s_0" % type)
			# The Widow is drawn at half size, or she would hide the purse.
			var size := t.get_size() * (0.5 if type == "boss" else 1.0)
			draw_texture_rect(t, Rect2(Vector2(x - 6, r.get_center().y - size.y / 2 - 3).round(), size), false)
			_text(str(kinds[type]), x + 62, r.position.y + 16, Palette.C["cream"])
			x += 90
		var tip := Vector2(r.end.x - 12, r.get_center().y)
		var along := Vector2.RIGHT if i == 0 else Vector2.DOWN
		draw_colored_polygon([tip + along * 5, tip - along * 4 + along.orthogonal() * 6, tip - along * 4 - along.orthogonal() * 6], Palette.C["cream2"])


func _hint() -> void:
	if open_spot >= 0:
		return
	var gift := game.arrival(game.progress())
	var lines: PackedStringArray = []
	var news := 0
	if _tip == "" and gift != "" and game.state in ["day", "camp"] and not game.posts.any(func(p): return p.type == gift):
		lines = LanternStyle.wrap("NEW: %s. %s" % [game.data["towers"][gift]["name"], game.data["towers"][gift]["desc"]], 572)
		news = lines.size()
	var s := _notice if _notice_left > 0.0 else (_tip if _tip != "" else _advice())
	if s != "":
		lines.append_array(LanternStyle.wrap(s, 572))
	if lines.is_empty():
		return
	var w := 0.0
	for line in lines:
		w = maxf(w, LanternStyle.width(line))
	var h := lines.size() * LanternStyle.LINE + 14
	LanternStyle.panel(self, Rect2(444 - w / 2 - 12, 526 - h, w + 24, h))
	for i in lines.size():
		_text(lines[i], 444, 526 - h + 10 + i * LanternStyle.LINE, Palette.C["gold"] if i < news else Palette.C["cream"], 2, "center")


## The one thing worth saying now, or "".
func _advice() -> String:
	var s := ""
	if game.lesson != null:
		return game.lesson.hint()
	if hover_foe != null and hover_foe != game.marked:
		s = "%s: CLICK TO SEND PIP AFTER IT" % game.data["enemies"][hover_foe.type]["name"]
	elif game.state == "camp" or game.long_night and game.state == "night" and game.gap > 0.0:
		s = game.omen()
		if game.state == "camp" and not game.offer.is_empty():
			s = "TAKE THE GIFT AT THE FIRE BEFORE YOU GO."
	elif game.hold:
		s = "ROWAN STIRRED. TRY THAT WAVE AGAIN." if game.retries > 0 else "BUILD WHAT YOU LIKE, THEN CALL THE WAVE."
	elif game.state == "day" and game.night == 0:
		if game.posts.is_empty():
			s = "CLICK A TREE STUMP TO BUILD ON IT"
		elif game.long_night:
			s = "AFTER THIS THE SUN DOES NOT COME BACK"
		elif game.stats["fetched"] == 0 and game.embers >= 35:
			s = "TOWERS SHOOT ONLY WHAT THE LIGHT TOUCHES"
	elif game.state == "night" and game.night == 0:
		if game.wave < 1 and game.gap <= 0.0 and game.stats["fetched"] == 0:
			s = "CLICK THE GROUND TO SEND PIP AND HIS LANTERN THERE"
		elif game.stats["fetched"] < 12 and not game.drops.is_empty():
			s = "SEND PIP TO FETCH EMBERS BEFORE THEY GO COLD"
		elif not game.long_night and game.wave == 1 and game.gap <= 0.0 and game.foes.size() > 0 and game.foes[0].along < 150:
			s = "NORTH THIS TIME. PIP CANNOT LIGHT BOTH LANES."
	elif game.state == "day" and game.night == 1 and game.posts.size() > 0:
		s = "GREEN WEAVERS WEB YOUR TOWERS. PIP CAN TEAR THEM FREE."
	elif game.state == "day" and game.night == 2:
		s = "SPITTERS AIM AT PIP. MOVE HIM OUT OF THE RING, OR BARK."
	elif game.state == "day" and game.night == 3:
		s = "SNUFFERS SMOTHER YOUR LAMPS. BITE OR BARK TO SHAKE THEM OFF."
	elif game.state == "day" and game.night == 4 and not game.long_night:
		s = "THE WIDOW COMES TONIGHT. IF SHE REACHES THE TENT, ROWAN WAKES AT ONCE."
	return s


# --- Building -------------------------------------------------------------

## Beside the stump where there is room: below, above, or to a side. Never over it.
static func panel_rect(at: Vector2, size: Vector2, rise: float) -> Rect2:
	var x := clampf(at.x - size.x / 2, 14, 946 - size.x)
	if at.y + 26 + size.y <= 466:
		return Rect2(Vector2(x, at.y + 26), size)
	if at.y - rise - size.y >= 60:
		return Rect2(Vector2(x, at.y - rise - size.y), size)
	x = at.x + 40 if at.x < 480 else at.x - 40 - size.x
	return Rect2(Vector2(x, clampf(at.y - size.y / 2, 62, 466 - size.y)), size)


func _build_panel() -> void:
	_panel_from = buttons.size()
	var p := game.post_at(open_spot)
	if p == null:
		_offer_defenses(LanternMap.SPOTS[open_spot])
	else:
		_tend(p)


func _offer_defenses(at: Vector2) -> void:
	var types: Array = game.data["towers"].keys()
	var offered: Array = game.lesson.cards if game.lesson != null else only_types
	if not offered.is_empty():
		types = types.filter(func(t): return offered.has(t))
	var rows := ceili(types.size() / 4.0)
	# The lesson's few cards get a small panel that hides less of the night.
	var small := game.lesson != null
	var r := panel_rect(at, Vector2(244 if small else 452, 56 + rows * 76), 24)
	var left := (244.0 - types.size() * 110.0 + 4.0) / 2.0 if small else 8.0
	var chosen: String = focus if types.has(focus) else ""
	_plate(r)
	for i in types.size():
		var type: String = types[i]
		var open := game.unlocked(type)
		var can := open and game.embers >= int(game.data["towers"][type]["cost"])
		var card := Rect2(r.position + Vector2(left + i % 4 * 110, 8 + i / 4 * 76), Vector2(106, 72))
		draw_rect(card, LanternStyle.FACE if chosen == type else (Color("33263d") if open else LanternStyle.OFF))
		_tower_icon(type, Vector2(card.get_center().x, card.position.y + 53), can, not open)
		if open:
			_text(str(int(game.data["towers"][type]["cost"])), card.get_center().x, card.end.y - 17, Palette.C["ember"] if can else LanternStyle.DIM, 2, "center")
		else:
			_text(_opens(type), card.get_center().x, card.end.y - 17, LanternStyle.DIM, 2, "center")
		if chosen == type:
			LanternStyle.focus_edge(self, card)
		_target(card, func(): if game.build(open_spot, type): close(), type)
	var y := r.end.y - 41
	if chosen == "":
		_text("PICK A DEFENSE", r.get_center().x, y + 10, Palette.C["cream"], 2, "center")
		return
	var d: Dictionary = game.data["towers"][chosen]
	var short := int(d["cost"]) - game.embers
	if small:
		_text(d["name"] if short <= 0 else "NEED %d MORE" % short, r.get_center().x, y, Palette.C["gold"], 2, "center")
		_text(game.data["lesson"]["cards"][chosen], r.get_center().x, y + 20, Palette.C["cream"], 2, "center")
		return
	_text(d["name"], r.position.x + 12, y, Palette.C["gold"])
	if not game.unlocked(chosen):
		_text("OPENS %s" % _opens(chosen), r.end.x - 12, y, Palette.C["cream"], 2, "right")
	elif short > 0:
		_text("NEED %d MORE" % short, r.end.x - 12, y, Palette.C["cream"], 2, "right")
	_text(d["desc"], r.position.x + 12, y + 20, Palette.C["cream"])


func _opens(type: String) -> String:
	var n := int(game.data["towers"][type]["unlock"])
	return "CAMP %d" % n if game.long_night else "DAY %d" % (n + 1)


func _tend(p: LanternGame.Post) -> void:
	var d: Dictionary = game.data["towers"][p.type]
	var cost := game.upgrade_cost(p)
	var r := panel_rect(p.pos, Vector2(452, 134), 96)
	_plate(r)
	_text(d["name"], r.position.x + 14, r.position.y + 14, Palette.C["gold"])
	_text("LEVEL %d OF 3" % p.level, r.end.x - 14, r.position.y + 14, Palette.C["cream"], 2, "right")
	_text(d["desc"] if cost < 0 else "NEXT: " + gains(d, p.level), r.position.x + 14, r.position.y + 42, Palette.C["cream"])
	var short := cost - game.embers
	_button(Rect2(r.position + Vector2(14, 76), Vector2(264, 42)), "TOP LEVEL" if cost < 0 else ("NEED %d MORE" % short if short > 0 else "UPGRADE %d" % cost),
		func(): game.upgrade(p), cost > 0 and short <= 0, true, "upgrade")
	var sell := func(): game.sell(p); close()
	var at := Rect2(r.position + Vector2(292, 76), Vector2(146, 42))
	# Selling is free to undo while planning, but costs a third at night.
	if game.planning():
		_button(at, "SELL %d" % game.sell_value(p), sell)
	else:
		_asking_button(at, "SELL %d" % game.sell_value(p), "SURE? %d" % game.sell_value(p), sell)


## What the next level changes, the two things that matter most.
static func gains(d: Dictionary, level: int) -> String:
	var out: PackedStringArray = []
	for key in ["light", "beam", "watch", "every", "slow", "dmg", "crack", "rate"]:
		if not d.has(key) or out.size() == 2:
			continue
		var a := float(d[key][level - 1])
		var b := float(d[key][level])
		match key:
			"slow":
				out.append("SLOW %d>%d%%" % [roundi(100 - a * 100), roundi(100 - b * 100)])
			"rate":
				out.append("%d%% FASTER" % roundi((b / a - 1.0) * 100))
			"every":
				out.append("RINGS EVERY %d>%dS" % [a, b])
			_:
				out.append("%s %d>%d" % [{"light": "LIGHT", "beam": "BEAM", "watch": "WATCHES", "dmg": "HIT", "crack": "CRACK"}[key], a, b])
	return ", ".join(out)


func _tower_icon(type: String, foot: Vector2, on: bool, hidden := false) -> void:
	var tint := Color.WHITE if on else (Color(0.2, 0.16, 0.24) if hidden else Color(0.5, 0.45, 0.55))
	var tex := LanternArt.tex("towers/%s_1_0" % type)
	var src: Rect2 = {"arrow": Rect2(18, 38, 52, 52), "brazier": Rect2(18, 44, 52, 52), "bramble": Rect2(14, 68, 60, 48),
		"lantern": Rect2(16, 34, 52, 52), "mirror": Rect2(18, 35, 52, 52), "owl": Rect2(18, 28, 52, 52),
		"catapult": Rect2(14, 62, 60, 52), "bell": Rect2(18, 44, 52, 52)}[type]
	draw_texture_rect_region(tex, Rect2(foot - Vector2(src.size.x / 2, src.size.y).round(), src.size), src, tint)


# --- Choices --------------------------------------------------------------

## A gift over the fire. It waits there: nothing opens until it is clicked.
func _gift_marker() -> void:
	var at := (LanternMap.FIRE + Vector2(0, -74 + sin(game.time * 4.0) * 4.0)).round()
	var r := Rect2(at - Vector2(20, 18), Vector2(40, 36))
	LanternStyle.panel(self, r, Palette.C["cream"] if _live and r.has_point(mouse) else Palette.C["gold"])
	draw_rect(Rect2(at + Vector2(-10, -4), Vector2(20, 13)), Palette.C["blue2"])
	draw_rect(Rect2(at + Vector2(-12, -8), Vector2(24, 5)), Palette.C["blue3"])
	draw_rect(Rect2(at + Vector2(-2, -12), Vector2(4, 21)), Palette.C["gold"])
	_target(r.grow(6), func(): open_spot = -1; gift_open = true; Audio.sfx("ui"), "gift")


func _dawn() -> void:
	var gift := game.arrival(game.night + 1)
	_window(Rect2(130, 72, 700, 396 if gift != "" else 316))
	var through := game.leaks_tonight()
	_text("DAWN. ROWAN SLEPT THROUGH IT." if through == 0 else "DAWN. ROWAN STIRRED, BUT SLEPT.", 480, 92, Palette.C["gold"], 3, "center")
	var gained := "+%d EMBERS" % int(game.data["dawn_embers"])
	if game.healed > 0:
		gained += ",  +%d SLEEP" % game.healed
	_text("%s GOT THROUGH.  %s" % ["NOTHING" if through == 0 else str(through), gained], 480, 126, Palette.C["cream"], 2, "center")
	if _open_for < HOLD:
		return
	_text("TEACH PIP ONE THING", 480, 160, Palette.C["cream"], 2, "center")
	_cards(186, game.pick_perk)
	if gift != "":
		_tower_icon(gift, Vector2(176, 454), true)
		_text("NEW TODAY: %s" % game.data["towers"][gift]["name"], 216, 408, Palette.C["gold"])
		_text(game.data["towers"][gift]["desc"], 216, 430, Palette.C["cream"])


func _gifts() -> void:
	_window(Rect2(130, 84, 700, 366))
	_text("CAMP. THE NIGHT IS STILL OUT THERE.", 480, 104, Palette.C["gold"], 3, "center")
	_text("TAKE ONE GIFT", 480, 142, Palette.C["cream"], 2, "center")
	_cards(172, func(id: String): game.pick_gift(id); gift_open = false)
	_button(Rect2(370, 392, 220, 42), "NOT YET", close)


func _cards(y: float, pick: Callable) -> void:
	for i in game.offer.size():
		var id: String = game.offer[i]
		var d: Dictionary = game.data["perks"].get(id, game.data["long_night"]["gifts"].get(id))
		var r := Rect2(480 - game.offer.size() * 113 + 9 + i * 226, y, 208, 190)
		_target(r, pick.bind(id), id, i == 0 and _screen != "dawn")
		var on := focus == id
		draw_rect(r, LanternStyle.FACE if on else LanternStyle.OFF)
		if on:
			LanternStyle.focus_edge(self, r)
			LanternStyle.marker(self, r.position + Vector2(16, 18))
		_trick_picture(id, Vector2(r.get_center().x, y + 50))
		_text(d["name"], r.get_center().x, y + 100, Palette.C["gold"], 2, "center")
		var lines: PackedStringArray = String(d["desc"]).split("\n")
		for n in lines.size():
			_text(lines[n], r.get_center().x, y + 134 + n * LanternStyle.LINE, Palette.C["cream"], 2, "center")


## Each trick shown by what it changes.
func _trick_picture(id: String, mid: Vector2) -> void:
	match id:
		"wick":
			_tower_icon("lantern", mid + Vector2(0, 26), true)
		"strings":
			_tower_icon("arrow", mid + Vector2(0, 26), true)
		"mend":
			# Rowan asleep in the tent, from the painted clearing.
			draw_texture_rect_region(LanternArt.tex("clearing"), Rect2(mid - Vector2(32, 26), Vector2(64, 52)), Rect2(804, 290, 64, 52))
		"fetch", "supplies":
			for at: Vector2 in [Vector2(-26, 4), Vector2(0, -8), Vector2(26, 4)]:
				draw_texture(LanternArt.tex("ember_0"), mid + at - Vector2(10, 11))
		_:
			var name: String = {"teeth": "pip/bite_1", "bark": "pip/bark_1", "paws": "pip/run_2"}.get(id, "pip/idle_0")
			draw_texture(LanternArt.tex(name), (mid - Vector2(38, 24)).round())


# --- Menus ----------------------------------------------------------------

## Read once per screen: `_draw` runs every frame, the file does not change.
func _saved_run(long_night: bool) -> Dictionary:
	if _run_seen_in != game.state:
		_run_seen_in = game.state
		_runs = [LanternSave.run(), LanternSave.run(true)]
		_bests = [LanternSave.best(), LanternSave.best(true)]
	return _runs[int(long_night)]


func _leave() -> void:
	leaving.emit()
	menus.clear()
	close()
	game.to_title()


func _ending() -> void:
	var won := game.state == "won"
	_window(Rect2(180, 72, 600, 396))
	_text("THE WIDOW IS DEAD" if won else "THEY WOKE ROWAN", 480, 96, Palette.C["gold"] if won else Palette.C["cream"], 5, "center")
	var line := "GOOD DOG." if won else "NIGHT %d, WAVE %d OF %d" % [game.night + 1, maxi(1, game.wave + 1), game.wave_count()]
	var run := _saved_run(game.long_night)
	if game.long_night:
		line = "%d WAVES CLEARED" % game.cleared
		line += ".  YOUR BEST" if game.cleared >= _bests[1] and game.cleared > 0 else ".  BEST %d" % _bests[1]
	_text(line, 480, 150, Palette.C["cream"], 3 if line.length() < 24 else 2, "center")
	var facts := [["SPIDERS STOPPED", game.stats["kills"]], ["EMBERS FETCHED", game.stats["fetched"]], ["EMBERS GONE COLD", game.stats["cold"]]]
	if not won:
		var since := "SINCE CAMP" if game.long_night and game.watch > 0 else "TONIGHT"
		facts.append(["THROUGH %s, WEST PATH" % since, game.leaked[0]])
		facts.append(["THROUGH %s, NORTH PATH" % since, game.leaked[1]])
	for i in facts.size():
		_text(facts[i][0], 270, 192 + i * LanternStyle.LINE, Palette.C["cream2"])
		_text(str(int(facts[i][1])), 690, 192 + i * LanternStyle.LINE, Palette.C["cream"], 2, "right")
	if _open_for < HOLD:
		return
	if game.long_night:
		_button(Rect2(340, 318, 280, 46), "TRY AGAIN", game.start.bind(true), true, true)
	elif won or run.is_empty():
		_button(Rect2(340, 318, 280, 46), "PLAY AGAIN", game.start, true, true)
	else:
		_button(Rect2(210, 318, 280, 46), "TRY DAY %d AGAIN" % (int(run["night"]) + 1), func(): game.restore(run), true, true)
		_asking_button(Rect2(510, 318, 240, 46), "START OVER", "WIPE THIS RUN?", game.start)
	_button(Rect2(340, 390, 280, LanternStyle.BUTTON_H), "TITLE", game.to_title)


func _paused() -> void:
	_window(Rect2(220, 52, 520, 440))
	_text("PAUSED", 480, 74, Palette.C["gold"], 5, "center")
	_button(Rect2(330, 128, 300, 46), "RESUME", func(): paused = false, true, true)
	_button(Rect2(330, 186, 300, LanternStyle.BUTTON_H), "SETTINGS", open_settings)
	var keeps := game.state != "night" or game.hold and game.wave < 0
	if keeps:
		_button(Rect2(330, 240, 300, LanternStyle.BUTTON_H), "SAVE AND LEAVE", _leave)
	else:
		_asking_button(Rect2(330, 240, 300, LanternStyle.BUTTON_H), "LEAVE", "LOSE THIS NIGHT?", _leave)
		var kept := "THE LAST CAMP" if game.long_night and game.watch > 0 else ("THE TITLE" if game.lesson != null else "NIGHTFALL")
		_text("LEAVING GOES BACK TO %s." % kept, 480, 294, Palette.C["cream"], 2, "center")
	var rows := [["CLICK THE GROUND", "SEND PIP"], ["CLICK A SPIDER", "PIP HUNTS IT"], ["CLICK A STUMP", "BUILD"], ["SPACE", "BARK"]]
	for i in rows.size():
		_text(rows[i][0], 250, 326 + i * LanternStyle.LINE, Palette.C["cream2"])
		_text(rows[i][1], 710, 326 + i * LanternStyle.LINE, Palette.C["cream"], 2, "right")
	var knows: PackedStringArray = []
	for id in game.perks:
		knows.append(game.data["perks"][id]["name"])
	var lines := LanternStyle.wrap("PIP KNOWS: " + (", ".join(knows) if not knows.is_empty() else "NO TRICKS YET"), 460)
	for i in lines.size():
		_text(lines[i], 250, 420 + i * LanternStyle.LINE, Palette.C["gold"])


## Opened from the pause menu, and from the title with `open_settings()`.
func _settings() -> void:
	# Only from the title: in a run it would throw the run away.
	var replay := replay_first_night.is_valid() and game.state == "title"
	var rows := 5 + int(replay)
	var top := 270.0 - (rows * 42 + 134) / 2.0
	_window(Rect2(220, top, 520, rows * 42 + 134))
	_text("SETTINGS", 480, top + 20, Palette.C["gold"], 3, "center")
	var y := top + 56
	for key in ["music", "sound"]:
		var r := Rect2(240, y, 480, 36)
		var level: int = settings[key]
		var adjust := func(by: int): _change(key, clampi(level + by, 0, 10))
		var act := func():
			# A click sets the step under it. Left of the first step is off.
			var at := floori((mouse.x - (r.end.x - 174)) / 12.0) + 1
			if r.has_point(mouse) and at >= 0 and at <= 10:
				_change(key, at)
		_target(r, act, key, false, adjust)
		LanternStyle.steps(self, r, "MUSIC" if key == "music" else "SOUNDS", level, focus == key)
		y += 42
	y = _switch(y, "mute", "ALL SOUND (M)", not Audio.muted, func(): LanternSave.put("muted", Audio.toggle_mute()))
	y = _switch(y, "shake", "SCREEN SHAKE", settings["shake"], func(): _change("shake", not settings["shake"]))
	y = _switch(y, "full", "FULL SCREEN (F)", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, toggle_full_screen)
	if replay:
		var r := Rect2(240, y, 480, 36)
		_target(r, func(): menus.clear(); replay_first_night.call(), "replay")
		LanternStyle.row(self, r, "PLAY THE FIRST NIGHT AGAIN", "", focus == "replay")
		y += 42
	_button(Rect2(370, y + 10, 220, LanternStyle.BUTTON_H), "BACK", back, true, true)


func _switch(y: float, id: String, label: String, on: bool, flip: Callable) -> float:
	var r := Rect2(240, y, 480, 36)
	_target(r, flip, id, false, func(_by: int): flip.call())
	LanternStyle.row(self, r, label, "ON" if on else "OFF", focus == id)
	return y + 42


func toggle_full_screen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
