class_name LanternMenu
extends RefCounted
## The title screen: the clearing at night, where Pip carries his lantern to the
## row in focus. `LanternUI` calls `update` and `draw` while the title is open and
## owns the focus, the click targets and the asking.
## The reasons are in design/ux/main-menu-and-first-night.md.

const LEFT := 132.0
const TOP := 182.0
const STEP := 70.0
const ROW := Vector2(400, 58)
const OVER := Vector2(162, 58)
const PIP := Vector2(96, 226)
const FADE := 0.6
## Pairs of eyes in the trees, and the ones that open for the Long Night.
const EYES := [Vector2(690, 40), Vector2(800, 36), Vector2(90, 470), Vector2(330, 510), Vector2(560, 470), Vector2(600, 520)]
const MORE_EYES := [Vector2(470, 250), Vector2(740, 130), Vector2(560, 130), Vector2(440, 440), Vector2(930, 60), Vector2(640, 430), Vector2(260, 480)]

var ui: LanternUI
## What to do once Pip is home, while the words fade.
var going := Callable()

var _gone := 0.0
var _fire := 1.0
var _shown := ""
var _runs := [{}, {}]
var _bests := [0, 0]
var _taught := false
var _last := 0


func _init(p_ui: LanternUI) -> void:
	ui = p_ui


## Reads the save again. Call it whenever the title opens.
func open() -> void:
	var all := LanternSave.read()
	_runs = [LanternSave.run(), LanternSave.run(true)]
	_bests = [LanternSave.best(), LanternSave.best(true)]
	_taught = bool(all.get("taught", false))
	_last = clampi(int(all.get("mode", 0)), 0, 1)
	going = Callable()
	_gone = 0.0
	_shown = ""
	ui.game.pip.pos = PIP + Vector2(0, _last * STEP)
	_dress(_last)


func update(dt: float) -> void:
	var game := ui.game
	var low := 0.6 if _row() == 1 and going.is_null() else 1.0
	_fire = move_toward(_fire, low, dt * 1.6)
	if going.is_null():
		if _row() < 2:
			_dress(_row())
		game.stage(PIP + Vector2(0, _row() * STEP), _fire, dt)
		if not game.pip.moving:
			game.pip.left = false
		return
	_gone += dt
	if game.stage(LanternMap.HOME, _fire, dt) and _gone > FADE:
		arrive()


## Starts the chosen game now. A click while Pip runs home does the same.
func arrive() -> void:
	var act := going
	going = Callable()
	act.call()


func _go(mode: int, act: Callable) -> void:
	LanternSave.put("mode", mode)
	going = act
	_gone = 0.0
	Audio.sfx("ui")


func _row() -> int:
	return maxi(0, ["five", "long", "settings", "quit"].find(ui.focus.trim_suffix("_over")))


## The towers of the run in that row stand in the right half of the clearing.
func _dress(mode: int) -> void:
	if _shown != str(mode):
		_shown = str(mode)
		ui.game.dress_stage(_runs[mode])


func _start_five() -> void:
	if _taught:
		ui.game.start()
	else:
		ui.game.start_lesson()


func draw() -> void:
	_eyes(EYES)
	if _row() == 1:
		_eyes(MORE_EYES)
	var a := 1.0 if going.is_null() else 1.0 - _gone / FADE
	if a <= 0.0:
		return
	_say("PIP AND", Vector2(58, 20), Palette.C["gold"], 3, a)
	_say("THE LONG NIGHT", Vector2(56, 50), Palette.C["gold"], 8, a)
	_say("YOUR DOG CARRIES THE LIGHT.", Vector2(58, 116), Palette.C["cream"], 2, a)
	var five: Dictionary = _runs[0]
	var vigil: Dictionary = _runs[1]
	var nights: int = ui.game.data["nights"].size()
	var line := "START HERE. HOLD THE LIGHT."
	if not five.is_empty():
		var day := int(five.get("night", 0)) + (2 if five.has("dawn") else 1)
		line = "DAY %d OF %d   %d EMBERS" % [day, nights, int(five.get("embers", 0))]
	elif _bests[0] > 0:
		line = "BEST %d OF %d NIGHTS" % [_bests[0], nights]
	_draw_row(0, "five", "FIVE NIGHTS", line, a,
		_go.bind(0, _start_five if five.is_empty() else ui.game.restore.bind(five)),
		Callable() if five.is_empty() else _go.bind(0, _start_five))
	line = "NO DAWN. HOW MANY WAVES?"
	if not vigil.is_empty():
		line = "WAVE %d   BEST %d" % [int(vigil.get("cleared", 0)) + 1, _bests[1]]
	elif _bests[1] > 0:
		line = "BEST %d WAVES" % _bests[1]
	_draw_row(1, "long", "THE LONG NIGHT", line, a,
		_go.bind(1, ui.game.start.bind(true) if vigil.is_empty() else ui.game.restore.bind(vigil)),
		Callable() if vigil.is_empty() else _go.bind(1, ui.game.start.bind(true)))
	_draw_row(2, "settings", "SETTINGS", "SOUND, SCREEN, FIRST NIGHT" if ui.replay_first_night.is_valid() else "SOUND AND SCREEN", a, ui.open_settings)
	# A browser tab cannot close itself.
	if not OS.has_feature("web"):
		_draw_row(3, "quit", "QUIT", "PIP KEEPS WATCH.", a, func(): ui.get_tree().quit())


## A row, and beside the one in focus the way to start its run over.
func _draw_row(i: int, id: String, label: String, line: String, a: float, act: Callable, over := Callable()) -> void:
	var r := Rect2(Vector2(LEFT, TOP + i * STEP), ROW)
	var still := going.is_null()
	if still:
		ui._target(r, act, id, i == _last)
	if _row() != i:
		_say(label, r.position + Vector2(14, 18), Palette.C["cream2"], 3, a)
		return
	var on_row := ui.focus == id
	_box(r, Palette.C["gold"] if on_row else LanternStyle.EDGE, a)
	_say(label, r.position + Vector2(14, 8), Palette.C["gold"] if on_row else Palette.C["cream"], 3, a)
	_say(line, r.position + Vector2(14, 36), Palette.C["cream"], 2, a)
	if over.is_null():
		return
	var o := Rect2(r.position + Vector2(ROW.x + 20, 0), OVER)
	var name := id + "_over"
	var asking := ui.is_asking(name)
	if still:
		ui._target(o, ui.ask_first.bind(name, over), name)
	var on := ui.focus == name
	_box(o, Palette.C["gold"] if on else LanternStyle.EDGE, a)
	var col: Color = Palette.C["eye"] if asking else (Palette.C["gold"] if on else Palette.C["cream2"])
	for n in 2:
		var word: String = (["AGAIN", "TO WIPE"] if asking else ["START", "OVER"])[n]
		_say(word, Vector2(o.get_center().x - LanternStyle.width(word) / 2, o.position.y + 11 + n * 22), col, 2, a)


func _box(r: Rect2, edge: Color, a: float) -> void:
	# Outlines and a face that do not lie on each other, so the whole box fades evenly.
	ui.draw_rect(r.grow(1), Color(LanternStyle.INK, a), false, 2.0)
	ui.draw_rect(r.grow(-1), Color(edge, a), false, 2.0)
	ui.draw_rect(r.grow(-2), Color(LanternStyle.PANEL, a))


func _say(s: String, at: Vector2, col: Color, size: int, a: float) -> void:
	BitmapFont.draw_text(ui, s, at.x, at.y, Color(col, a), {"scale": size, "shadow": Color(LanternStyle.INK, a)})


func _eyes(pairs: Array) -> void:
	for i in pairs.size():
		var at: Vector2 = pairs[i]
		if fmod(ui.game.time + i * 1.7, 5.0) > 0.18 and not ui.game.is_lit(at):
			ui.draw_rect(Rect2(at + Vector2(-4, 0), Vector2(3, 3)), Palette.C["eye"])
			ui.draw_rect(Rect2(at + Vector2(2, 0), Vector2(3, 3)), Palette.C["eye"])
