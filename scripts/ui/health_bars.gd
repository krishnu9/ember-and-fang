class_name HealthBars
extends Node2D
## Story 005: health bars above the night mask. `build` is pure and returns every
## record in render pixels; `_draw` paints them. UI-1 to UI-8.

const FILL_H := 4
const BORDER := 2

## The bar width by kind, in render pixels: a tower and a common enemy are 32
## wide, the Widow is 80.
const W_TOWER := 32.0
const W_ENEMY := 32.0
const W_BOSS := 80.0

## The fill's top offset above its owner, in render pixels. AC-9.
const TOP_TOWER := 92.0
const TOP_ENEMY := 34.0
const TOP_BOSS := 68.0

## The 40% mark: one `cream3` column, 2 render pixels wide (UI-5).
const MARK_AT := 0.4
const MARK_W := 2.0

var game: Game


## Every bar this frame, in render pixels, as
## `{x, y, w, pct, color, kind}`. `x` and `y` are the fill's left and top;
## `kind` is `"tower"`, `"enemy"` or `"boss"`. The simulation coordinate is
## scaled by `WorldLayout.RENDER_SCALE` once here (UI-2), so the drawing node
## applies no transform. Returns `[]` when `game == null` (UI-8).
static func build(game) -> Array:
	var out: Array = []
	if game == null:
		return out
	var rs := float(WorldLayout.RENDER_SCALE)
	for pad in game.world.pads:
		var tower = pad.tower
		# An empty, broken, undamaged or zero-health tower shows no bar (UI-3).
		if tower == null or tower.broken:
			continue
		if tower.maxHp <= 0.0 or tower.hp >= tower.maxHp:
			continue
		out.append({
			"x": tower.x * rs - W_TOWER / 2.0,
			"y": tower.y * rs - TOP_TOWER,
			"w": W_TOWER,
			"pct": clampf(tower.hp / tower.maxHp, 0.0, 1.0),
			"color": Palette.C["cream"],
			"kind": "tower",
		})
	for e in game.enemies:
		if e.dead or e.maxHp <= 0.0:
			continue
		var boss: bool = e.type == "boss"
		# An armored or boss enemy always shows a bar; any other shows one only
		# while damaged (UI-3).
		if not boss and e.type != "armored" and e.hp >= e.maxHp:
			continue
		var w := W_BOSS if boss else W_ENEMY
		out.append({
			"x": e.x * rs - w / 2.0,
			"y": e.y * rs - (TOP_BOSS if boss else TOP_ENEMY),
			"w": w,
			"pct": clampf(e.hp / e.maxHp, 0.0, 1.0),
			"color": Palette.C["red"] if boss else Palette.C["eye"],
			"kind": "boss" if boss else "enemy",
		})
	return out


## The fill's drawn width in render pixels: `w · pct`, rounded and clamped to
## `[0, w]` (UI-4). Below `1 / (2·w)` it rounds to 0, so the bar shows its
## border alone.
static func fill_width(w: float, pct: float) -> float:
	return clampf(roundf(w * pct), 0.0, w)


## The 40% mark's left edge for a fill starting at `x` and `w` wide (UI-5).
static func mark_left(x: float, w: float) -> float:
	return x + roundf(MARK_AT * w)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for record in build(game):
		var x: float = record["x"]
		var y: float = record["y"]
		var w: float = record["w"]
		draw_rect(Rect2(x - BORDER, y - BORDER, w + 2.0 * BORDER, FILL_H + 2.0 * BORDER),
			Palette.C["ink"])
		draw_rect(Rect2(x, y, fill_width(w, record["pct"]), FILL_H),
			record["color"])
		if record["kind"] == "tower":
			# The 40% mark sits on the fill's left, over its full border height.
			draw_rect(Rect2(mark_left(x, w), y - BORDER, MARK_W,
				FILL_H + 2.0 * BORDER), Palette.C["cream3"])
