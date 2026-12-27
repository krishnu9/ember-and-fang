class_name LanternStyle
extends RefCounted
## One look for every screen of the lantern game: colours, type sizes, panels,
## buttons and the focus marker. It only draws; `LanternUI` owns what a click does.
##
## Gold is the main action or the focused item. Red is danger. Ember is embers.
## Whatever a colour says, a word or a shape says too.

const INK := Color("171221")
const PANEL := Color(0.09, 0.07, 0.13, 0.94)
const EDGE := Color("6b4d6e")
const FACE := Color("4a3550")
const OFF := Color("2b2233")
## Text on something that cannot be used now. 5:1 or better on PANEL and OFF.
const DIM := Color("bdb0c2")

## Text sizes, as multiples of the 5x7 font. READ is the smallest in use.
const READ := 2
const HEAD := 3
const TITLE := 5
const BUTTON_H := 42.0
const LINE := 20.0


static func text(ci: CanvasItem, s: String, x: float, y: float, col: Color, size := READ, align := "left", shadow := true) -> void:
	var opts := {"scale": size, "align": align}
	if shadow:
		opts["shadow"] = INK
	BitmapFont.draw_text(ci, s, x, y, col, opts)


static func width(s: String, size := READ) -> float:
	return BitmapFont.text_width(s, size)


## `s` broken into lines no wider than `room`.
static func wrap(s: String, room: float, size := READ) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for word in s.split(" "):
		var longer := word if line == "" else line + " " + word
		if line != "" and width(longer, size) > room:
			out.append(line)
			longer = word
		line = longer
	out.append(line)
	return out


static func panel(ci: CanvasItem, r: Rect2, edge := EDGE) -> void:
	r = Rect2(r.position.round(), r.size)
	ci.draw_rect(r.grow(2), INK)
	ci.draw_rect(r, edge)
	ci.draw_rect(r.grow(-2), Color(PANEL, 1.0))


## A window over the clearing. The world stays visible around it.
static func window(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r.grow(2), INK)
	ci.draw_rect(r, EDGE, false, 2.0)
	ci.draw_rect(r.grow(-1), PANEL)


## The little lantern beside the focused item, so focus is a shape as well as a colour.
static func marker(ci: CanvasItem, at: Vector2) -> void:
	at = at.round()
	ci.draw_rect(Rect2(at + Vector2(-6, -9), Vector2(12, 18)), INK)
	ci.draw_rect(Rect2(at + Vector2(-2, -8), Vector2(4, 2)), Palette.C["cream"])
	ci.draw_rect(Rect2(at + Vector2(-4, -5), Vector2(8, 10)), Palette.C["gold"])
	ci.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(4, 6)), Palette.C["white"])
	ci.draw_rect(Rect2(at + Vector2(-4, 6), Vector2(8, 2)), Palette.C["cream"])


static func focus_edge(ci: CanvasItem, r: Rect2, primary := false) -> void:
	ci.draw_rect(r.grow(1), Palette.C["cream"] if primary else Palette.C["gold"], false, 2.0)


## opts: on, primary, focus, danger
static func button(ci: CanvasItem, r: Rect2, label: String, opts := {}) -> void:
	var on: bool = opts.get("on", true)
	var primary: bool = opts.get("primary", false) and on
	var focus: bool = opts.get("focus", false)
	var face: Color = Palette.C["gold"] if primary else FACE
	if opts.get("danger", false):
		face = Palette.C["red3"]
	if not on:
		face = OFF
	elif focus:
		face = face.lightened(0.12)
	ci.draw_rect(r.grow(3 if focus else 2), INK)
	ci.draw_rect(r, face)
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 4), Vector2(r.size.x, 4)), face.darkened(0.3))
	if focus:
		focus_edge(ci, r, primary)
	text(ci, label, r.get_center().x, r.get_center().y - 8, INK if primary else (Palette.C["cream"] if on else DIM), READ, "center", false)
	if focus and r.size.x - width(label) > 52:
		marker(ci, Vector2(r.position.x + 16, r.get_center().y - 1))


## A row of a settings list: its name on the left, `value` on the right.
static func row(ci: CanvasItem, r: Rect2, label: String, value: String, focus: bool) -> void:
	_row_back(ci, r, label, focus)
	text(ci, value, r.end.x - 14, r.get_center().y - 7, Palette.C["cream"], READ, "right")


## The same with ten steps in place of a word.
static func steps(ci: CanvasItem, r: Rect2, label: String, level: int, focus: bool) -> void:
	_row_back(ci, r, label, focus)
	for i in 10:
		var bit := Rect2(r.end.x - 174 + i * 12, r.get_center().y - 8, 8, 16)
		ci.draw_rect(bit, Palette.C["cream"] if i < level else FACE, i < level, -1.0 if i < level else 2.0)
	text(ci, str(level) if level > 0 else "OFF", r.end.x - 14, r.get_center().y - 7, Palette.C["cream"], READ, "right")


static func _row_back(ci: CanvasItem, r: Rect2, label: String, focus: bool) -> void:
	ci.draw_rect(r, FACE if focus else OFF)
	if focus:
		focus_edge(ci, r)
		marker(ci, Vector2(r.position.x + 16, r.get_center().y))
	text(ci, label, r.position.x + 34, r.get_center().y - 7, Palette.C["cream"])
