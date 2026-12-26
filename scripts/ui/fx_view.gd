class_name FxView
extends Node2D
## Everything drawn above the lighting: projectiles, particles, floaters and
## the whole HUD/menu/title UI layer (game.js render tail + ui.js).

var game: Game
## Camera shake on the world layer, in render pixels, so night outlines stay on
## the bodies they belong to.
var world_offset := Vector2.ZERO

var _art: ArtBuilder
var _painter: CanvasPainter

const PANEL := Color(15.0 / 255.0, 12.0 / 255.0, 22.0 / 255.0, 0.82)
const PANEL_SOLID := Color(18.0 / 255.0, 14.0 / 255.0, 26.0 / 255.0, 0.94)
const BORDER := Color("4a3550")
const BORDER_LIGHT := Color("6b4d6e")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# This node is scaled 2x, so drawing stays in 480x270 simulation coords
	# while landing on the 960x540 render surface.
	scale = Vector2(WorldLayout.RENDER_SCALE, WorldLayout.RENDER_SCALE)
	_art = ArtLibrary.art
	_painter = CanvasPainter.new(self)


func _draw() -> void:
	if game == null:
		return
	_draw_night_threats()
	_draw_projectiles()
	_draw_particles()
	_draw_foreshadow()
	if game.tutorial != null:
		var at: Vector2 = game.tutorial.target(game)
		if at.is_finite():
			_draw_tutorial_marker(at)
	if game.gift_available():
		_draw_tutorial_marker(game.world.campfire)

	# Buildable ground is drawn above the lighting layer and below the HUD, so
	# placement stays readable at dusk without covering the interface.
	if game.placing and game.menu == null:
		_draw_build_markers()

	var in_play := game.phase in ["day", "dusk", "night", "dawn", "camp"]
	if in_play:
		_draw_hud()
		_draw_mark_tray()
		if game.menu != null:
			_draw_menu()
		if game.paused:
			_draw_pause()
	elif game.phase == "title":
		_draw_title()
		# Toasts live in the HUD; the title shows only this one.
		if not game.toasts.is_empty() and String(game.toasts.back()["text"]).begins_with("SAVE UNREADABLE"):
			_text(game.toasts.back()["text"], 240, 150, game.toasts.back()["color"], 1, "center", Palette.C["black"])
	elif game.phase == "gameover":
		_draw_end_screen(false)
	elif game.phase == "win":
		_draw_end_screen(true)

	_draw_cursor()

	# CRT scanlines, matching the web build's CSS overlay.
	for y in range(0, 270, 3):
		draw_rect(Rect2(0, y, 480, 1), Color(0, 0, 0, 0.032))


# --------------------------------------------------------------------------
# Foreshadowing
# --------------------------------------------------------------------------

## Every spider's lit outline and eyes, above the darkness, so a threat reads by
## shape even where no light falls. Fades out with the dark.
func _draw_night_threats() -> void:
	var strength := clampf(game.darkness() * 1.15, 0.0, 1.0)
	if strength <= 0.05 or not game.phase in ["dusk", "night"]:
		return
	for e in game.enemies:
		if e.dead:
			continue
		if e.type == "boss":
			_draw_widow_web(e, LightView.widow_entrance(game.time - e.bornAt))
		var tex := ArtLibrary.spider_rim(e.type, WorldView.enemy_frame(e, game.time))
		var anchor := ArtLibrary.anchor_of(e.type)
		var flip := WorldView.enemy_flip(e)
		var at := (Vector2(e.x, e.y) * WorldLayout.RENDER_SCALE).round() + world_offset
		var left := at.x + anchor.x if flip else at.x - anchor.x
		# This node is scaled 2x; undo it so the outline lands at native density.
		draw_set_transform(Vector2(left, at.y - anchor.y) / WorldLayout.RENDER_SCALE, 0.0,
			Vector2(-0.5 if flip else 0.5, 0.5))
		draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, strength * 0.9))
	draw_set_transform(Vector2.ZERO)


## Her threads snap taut across the clearing's edge as she arrives.
func _draw_widow_web(e: Enemy, entrance: float) -> void:
	if entrance <= 0.0:
		return
	var centre := Vector2(e.x, e.y - 8.0)
	var thread := Color(Palette.C["web"], 0.42 * entrance)
	var tips: Array[Vector2] = []
	for i in range(11):
		var a := i / 11.0 * Util.TAU + 0.2
		var reach := (62.0 + 16.0 * sin(i * 2.4)) * entrance
		tips.append(Vector2(cos(a), sin(a) * 0.72) * reach)
		draw_line(centre, centre + tips[i], thread, 0.5)
	for ring in [0.4, 0.68, 0.94]:
		for i in range(tips.size()):
			draw_line(centre + tips[i] * ring, centre + tips[(i + 1) % tips.size()] * ring, thread, 0.5)


## A held pair of eyes at the treeline, on nights 2-4. Drawn above the lighting
## so it reads at native scale.
func _draw_foreshadow() -> void:
	if game.foreshadow.is_empty():
		return
	var f: Dictionary = game.foreshadow
	var life: float = float(f["life"])
	var max_life: float = float(f["maxLife"])
	var a: float = clampf(minf((max_life - life) * 3.0, life * 1.4), 0.0, 1.0)
	var x: float = float(f["x"])
	var y: float = float(f["y"])
	var pulse := 0.8 + 0.2 * sin(game.time * 6.0)
	var eye: Color = Palette.C["eye"]
	_painter.ellipse(x, y, 10, 4, Color(0.35, 0.2, 0.55, 0.22 * a))
	_painter.px(x - 4, y - 1, 3, 2, Color(eye.r, eye.g, eye.b, a * pulse))
	_painter.px(x + 2, y - 1, 3, 2, Color(eye.r, eye.g, eye.b, a * pulse))
	_painter.px(x - 3, y - 1, 1, 1, Color(1, 1, 1, a * 0.7))
	_painter.px(x + 3, y - 1, 1, 1, Color(1, 1, 1, a * 0.7))


## Amber corner ticks around the tutorial's target. Above the light mask, so
## the target stays findable at night.
func _draw_tutorial_marker(at: Vector2) -> void:
	var col: Color = Palette.C["gold"]
	col.a = 0.8 + 0.2 * sin(game.time * 4.0)
	var x := roundf(at.x) - 11.0
	var y := roundf(at.y) - 11.0
	# Corner ticks: shape as well as colour, so it reads without colour vision.
	_painter.px(x, y, 5, 1, col)
	_painter.px(x, y, 1, 5, col)
	_painter.px(x + 18, y, 5, 1, col)
	_painter.px(x + 22, y, 1, 5, col)
	_painter.px(x, y + 22, 5, 1, col)
	_painter.px(x, y + 18, 1, 5, col)
	_painter.px(x + 18, y + 22, 5, 1, col)
	_painter.px(x + 22, y + 18, 1, 5, col)
	var bob := roundf(sin(game.time * 4.0) * 1.5)
	_painter.px(at.x - 3.0, y - 6.0 + bob, 7, 1, col)
	_painter.px(at.x - 2.0, y - 5.0 + bob, 5, 1, col)
	_painter.px(at.x - 1.0, y - 4.0 + bob, 3, 1, col)
	_painter.px(at.x, y - 3.0 + bob, 1, 1, col)


## The marked ground while placing: a small ring on every free spot, brighter
## and filled under the dog. Only free spots are drawn, so an expended one
## cannot look buildable.
func _draw_build_markers() -> void:
	for spot in game.world.build_spots:
		if not game.spot_is_clear(spot):
			continue
		var under: bool = game.placement_spot != null and spot.distance_to(game.placement_spot) < 0.5
		_art.draw_build_marker(_painter, spot.x, spot.y, game.time, under)


# --------------------------------------------------------------------------
# Projectiles and particles
# --------------------------------------------------------------------------

func _draw_projectiles() -> void:
	for p in game.projectiles:
		if p["kind"] == "arrow":
			_painter.push()
			_painter.translate(p["x"], p["y"])
			_painter.rotate(p["angle"])
			_art.draw_projectile_arrow(_painter)
			_painter.pop()
		else:
			_painter.push()
			_painter.translate(p["x"], p["y"])
			_art.draw_fireball(_painter, game.time)
			_painter.pop()


func _draw_particles() -> void:
	for p in game.particles:
		var a: float = maxf(0.0, p["life"] / p["maxLife"])
		match p["type"]:
			"ring":
				_painter.alpha = a * 0.8
				var steps: int = maxi(16, int(floor(p["radius"] * 2.5)))
				for i in range(steps):
					var ang := (float(i) / steps) * Util.TAU
					_painter.px(roundf(p["x"] + cos(ang) * p["radius"]),
						roundf(p["y"] + sin(ang) * p["radius"] * 0.85), 1, 1, p["color"])
				_painter.alpha = 1.0
			"slash":
				_painter.alpha = a
				var radius := 16.0
				for i in range(-5, 6):
					var ang: float = p["angle"] + i * 0.13
					var r := radius + absf(float(i)) * 0.8
					_painter.px(roundf(p["x"] + cos(ang) * r), roundf(p["y"] + sin(ang) * r),
						2 if i == 0 else 1, 2 if i == 0 else 1, p["color"])
				_painter.alpha = 1.0
			"firefly":
				_painter.alpha = a * 0.25
				_painter.circle(p["x"], p["y"], 3, Palette.C["tealGlow"])
				_painter.alpha = a * 0.8
				_painter.px(p["x"], p["y"], 1, 1, Palette.C["ember"])
				_painter.alpha = 1.0
			"mote":
				_painter.alpha = a * 0.3
				_painter.circle(p["x"], p["y"], p["size"] + 1.0, p["color"])
				_painter.alpha = a * 0.9
				_painter.px(p["x"], p["y"], p["size"], p["size"], p["color"])
				_painter.alpha = 1.0
			"dust":
				_painter.alpha = a * 0.35
				_painter.circle(p["x"], p["y"], p["size"] + 1.0, p["color"])
				_painter.alpha = 1.0
			"ember":
				_painter.alpha = a
				_painter.px(roundf(p["x"]), roundf(p["y"]), p["size"], p["size"], p["color"])
				_painter.alpha = a * 0.3
				_painter.circle(p["x"], p["y"], 2, Palette.C["orange"])
				_painter.alpha = 1.0
			_:
				_painter.alpha = a
				_painter.px(roundf(p["x"]), roundf(p["y"]), p["size"], p["size"], p["color"])
				_painter.alpha = 1.0

	for f in game.floaters:
		var a: float = minf(1.0, (f["life"] / f["maxLife"]) * 2.0)
		var col: Color = f["color"]
		col.a *= a
		var shadow := Color(23.0 / 255.0, 18.0 / 255.0, 33.0 / 255.0, a)
		BitmapFont.draw_text(self, f["text"], f["x"], f["y"], col, {
			"scale": int(f["scale"]),
			"align": "center",
			"shadow": shadow,
		})


# --------------------------------------------------------------------------
# UI primitives
# --------------------------------------------------------------------------

func _panel(x: float, y: float, w: float, h: float, opts: Dictionary = {}) -> void:
	x = roundf(x)
	y = roundf(y)
	draw_rect(Rect2(x, y, w, h), opts.get("border", BORDER))
	draw_rect(Rect2(x + 1, y + 1, w - 2, h - 2), opts.get("fill", PANEL))
	if opts.get("highlight", true):
		draw_rect(Rect2(x + 1, y + 1, w - 2, 1), Color(1, 0.941, 0.824, 0.06))
	if opts.get("strong", false):
		var gold2: Color = Palette.C["gold2"]
		_painter.px(x, y, 3, 1, gold2)
		_painter.px(x, y, 1, 3, gold2)
		_painter.px(x + w - 3, y + h - 1, 3, 1, gold2)
		_painter.px(x + w - 1, y + h - 3, 1, 3, gold2)


func _draw_bar(x: float, y: float, w: float, h: float, pct: float, color: Color, opts: Dictionary = {}) -> void:
	draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), Palette.C["ink"])
	draw_rect(Rect2(x, y, w, h), opts.get("bg", Color("2a2030")))
	var fill := clampf(pct, 0.0, 1.0)
	var fw := roundf(w * fill)
	if fw > 0.0:
		draw_rect(Rect2(x, y, fw, h), color)
		draw_rect(Rect2(x, y, fw, 1), Color(1, 1, 1, 0.22))
	var i := 12
	while i < int(w):
		draw_rect(Rect2(x + i, y, 1, h), Color(0, 0, 0, 0.25))
		i += 12


func _text(str: String, x: float, y: float, color: Color, scale_val: int = 1, align: String = "left", shadow = null) -> void:
	var opts := {"scale": scale_val, "align": align}
	if shadow != null:
		opts["shadow"] = shadow
	BitmapFont.draw_text(self, str, x, y, color, opts)


func _icon(name: String, x: float, y: float, scale_val: int = 1) -> void:
	var tex: Texture2D = ArtLibrary.icons.get(name)
	if tex == null:
		return
	draw_texture_rect(tex, Rect2(roundf(x), roundf(y), 7.0 * scale_val, 7.0 * scale_val), false)


func _time_string(seconds: float) -> String:
	return Util.time_string(seconds)


# --------------------------------------------------------------------------
# Fang Marks
# --------------------------------------------------------------------------

func _family_color(family: String) -> Color:
	match family:
		"bite":
			return Palette.C["gold"]
		"dash":
			return Palette.C["blue4"]
		"survival":
			return Palette.C["green5"]
		"widow":
			return Palette.C["purple3"]
	return Palette.C["cream3"]


func _short_mark_name(id: String) -> String:
	var def: Dictionary = FangMarks.mark(id)
	return String(def.get("short", String(def.get("name", id)))).to_upper()


## The marks held this run, as a compact tray under the resource block. Two
## family-coloured columns, capped so it cannot cover the play field's centre.
func _draw_mark_tray() -> void:
	if game.marks.is_empty():
		return
	var entries: Array = []
	for id in game.marks:
		if FangMarks.has(String(id)) and int(game.marks[id]) > 0:
			entries.append(String(id))
	if entries.is_empty():
		return
	entries.sort_custom(func(a, b): return _mark_sort_key(a) < _mark_sort_key(b))
	var rows: int = int(ceil(entries.size() / 2.0))
	var h := 14 + rows * 10
	var x := 342.0
	var y := 32.0
	_panel(x, y, 132, h)
	_text("FANG MARKS", x + 4, y + 4, Palette.C["gold"])
	for i in range(entries.size()):
		var id: String = entries[i]
		var def: Dictionary = FangMarks.mark(id)
		var cx := x + 4 + (i % 2) * 63
		var cy := y + 15 + (i / 2) * 10
		draw_rect(Rect2(cx, cy + 1, 3, 5), _family_color(String(def["family"])))
		_text(_short_mark_name(id), cx + 6, cy, Palette.C["cream2"])
		_text("x%d" % int(game.marks[id]), cx + 60, cy, Palette.C["gold"], 1, "right")


func _mark_sort_key(id: String) -> String:
	var def: Dictionary = FangMarks.mark(id)
	return "%d_%s" % [FangMarks.FAMILIES.find(String(def.get("family", ""))), id]


# --------------------------------------------------------------------------
# HUD
# --------------------------------------------------------------------------

func _draw_hud() -> void:
	var dog = game.dog
	var tent = game.world.tent
	var phase: String = game.phase

	# ---- Left: dog, tent and phase in one compact block ----
	# The north lane enters at x=240, so nothing is drawn across the top centre.
	_panel(6, 6, 150, 62)
	_icon("paw", 11, 10)
	_text("SIR PIP", 22, 11, Palette.C["cream"])
	var max_hp: float = dog.effective_max_hp(game)
	var hp_pct: float = dog.hp / max_hp
	var hp_color: Color = Palette.C["green4"] if hp_pct > 0.55 else (Palette.C["gold"] if hp_pct > 0.28 else Palette.C["red"])
	_text("%d/%d" % [ceili(dog.hp), roundi(max_hp)], 149, 11,
		Palette.C["eye"] if dog.ko > 0.0 else Palette.C["cream2"], 1, "right")
	_draw_bar(11, 19, 134, 3, hp_pct, Palette.C["red2"] if dog.ko > 0.0 else hp_color)
	_icon("bag", 11, 25)
	_text("TENT", 22, 26, Palette.C["cream3"])
	_draw_bar(50, 28, 95, 3, tent.hp / tent.maxHp,
		Palette.C["gold"] if tent.hp / tent.maxHp > 0.4 else Palette.C["red"])

	var endless: bool = game.mode == "endless"
	var is_night := phase == "night" or phase == "camp"
	var wr = game.waveRunner
	var label := "DAY"
	var sub := _time_string(game.phaseTime)
	if phase == "dusk":
		label = "DUSK"
		sub = "THE TREES STIR"
	elif phase == "night":
		label = "NIGHT %d" % game.day
		sub = "WAVE %d/%d" % [wr.wave_number(), wr.total_waves()] if wr != null else "DEFEND"
		if endless and wr != null:
			label = "WAVE %d" % (game.wave_offset + wr.wave_number())
			sub = "BEST %d" % SaveGame.best_wave
	elif phase == "camp":
		label = "MAKE CAMP"
		sub = "CLEARED %d" % game.waves_cleared()
	elif phase == "dawn":
		label = "SUNRISE"
		sub = "YOU SURVIVED"
	elif phase == "win":
		label = "DAWN"
		sub = "RESCUED"
	_icon("moon" if is_night else "sun", 11, 34)
	_text(label, 22, 35, Palette.C["blue4"] if is_night else Palette.C["gold"])
	_text(sub, 149, 35, Palette.C["cream2"], 1, "right")
	if phase == "day":
		_draw_bar(11, 44, 134, 2, game.phaseTime / game.dayLength, Palette.C["gold"])
	elif phase == "night" and endless and wr != null:
		# One segment per wave of the watch: how far until camp.
		var step: float = 136.0 / wr.total_waves()
		for i in range(wr.total_waves()):
			draw_rect(Rect2(11 + i * step, 44, step - 2.0, 2),
				Palette.C["purple4"] if i < wr.wave_number() else Palette.C["ink3"])
	elif phase == "night":
		_draw_bar(11, 44, 134, 2, game.night_progress(), Palette.C["purple4"])
	elif phase == "dusk":
		_draw_bar(11, 44, 134, 2, 1.0 - game.phaseTime / game.duskLength, Palette.C["purple3"])
	elif phase != "camp":
		_draw_bar(11, 44, 134, 2, 1.0 - maxf(0.0, game.phaseTime) / 5.0, Palette.C["gold"])

	# The cycle number and the free build slots each get their own line: the
	# slot label is long enough to collide with the cycle when they share one.
	var slots_free: int = maxi(0, game.slots_total - game.slots_used())
	if not endless:
		_text("CYCLE %d" % game.cycle, 11, 50, Palette.C["cream3"])
	_text("SLOTS AVAILABLE — %d" % slots_free, 11, 58,
		Palette.C["red"] if slots_free == 0 else Palette.C["cream2"])

	# ---- Right: resources ----
	_panel(342, 6, 132, 22)
	var res: Dictionary = game.resources
	var kinds := ["wood", "stone", "berries", "herbs"]
	for i in range(kinds.size()):
		var x := 348 + i * 32
		_icon(kinds[i], x, 10)
		_text(str(int(res[kinds[i]])), x + 10, 11, Palette.C["cream"])

	# ---- Bottom-left: abilities ----
	var abilities := [
		{"icon": "sword", "key": "LMB", "cd": 0.0, "max": 1.0, "label": "BITE"},
		{"icon": "paw", "key": "SPC", "cd": dog.dashCd, "max": 3.4, "label": "DASH"},
		{"icon": "fire", "key": "Q", "cd": dog.barkCd, "max": 10.5, "label": "BARK"},
		{"icon": "berries", "key": "R", "cd": 0.0, "max": 1.0, "label": "EAT"},
	]
	var bx := 6.0
	var by := 242.0
	_panel(bx, by, 196, 22)
	for i in range(abilities.size()):
		var ab: Dictionary = abilities[i]
		var x := bx + 4.0 + i * 48.0
		var ready: bool = ab["cd"] <= 0.0
		draw_rect(Rect2(x, by + 3, 16, 16), Palette.C["ink2"])
		_painter.px(x, by + 3, 16, 1, Palette.C["gold2"] if ready else Palette.C["ink3"])
		_icon(ab["icon"], x + 5, by + 7)
		if not ready:
			var frac: float = minf(1.0, ab["cd"] / ab["max"])
			draw_rect(Rect2(x, by + 3, 16, ceilf(16.0 * frac)), Color(0, 0, 0, 0.64))
			_text(str(ceili(ab["cd"])), x + 8, by + 7, Palette.C["cream2"], 1, "center")
		var dim: bool = i == 3 and res["berries"] <= 0
		_text(ab["label"], x + 19, by + 4, Palette.C["cream2"] if ready and not dim else Palette.C["cream3"])
		_text(ab["key"], x + 19, by + 12, Palette.C["gold"] if ready and not dim else Palette.C["cream3"])
		if i == 3:
			_text("x%d" % int(res["berries"]), x + 28, by + 12,
				Palette.C["red2"] if dim else Palette.C["gold"])
		if i < 3:
			_painter.px(x + 45, by + 3, 1, 16, Palette.C["ink3"])

	# ---- Bottom-right hint ----
	var hint := ""
	if phase == "camp":
		hint = "HOLD N TO END CAMP"
		# Its own line: on the hint's row it would run into the ability bar.
		if game.gift_available():
			_text("A GIFT WAITS BY THE FIRE", 470, 242, Palette.C["gold"], 1, "right")
	elif game.tutorial != null:
		hint = game.tutorial.hint()
	elif phase == "day":
		hint = _day_hint()
	elif phase == "night":
		hint = "STOP THEM BEFORE THE TENT"
	if hint != "":
		var hint_col := Color(244.0 / 255.0, 227.0 / 255.0, 193.0 / 255.0,
			0.9 if game.tutorial != null else 0.55)
		_text(hint, 470, 252, hint_col, 1, "right")

	# ---- Interaction prompt ----
	if game.prompt != null:
		var w: float = maxf(90.0, BitmapFont.text_width(game.prompt["text"], 1) + 26.0)
		var x: float = 240.0 - w / 2.0
		_panel(x, 216, w, 17, {"fill": Color(12.0 / 255.0, 9.0 / 255.0, 18.0 / 255.0, 0.88)})
		_text(game.prompt["text"], 240, 221, game.prompt["color"], 1, "center")
		if game.gatherProgress > 0.0:
			_draw_bar(x + 8, 229, w - 16, 2, game.gatherProgress, Palette.C["gold"])

	# ---- Toasts ----
	var start: int = maxi(0, game.toasts.size() - 3)
	var shown: Array = game.toasts.slice(start)
	for i in range(shown.size()):
		var toast: Dictionary = shown[i]
		var a: float = minf(1.0, minf(toast["life"] * 2.0, (toast["maxLife"] - toast["life"]) * 4.0 + 0.2))
		var ty: float = 206.0 - (shown.size() - 1 - i) * 13.0
		var col: Color = toast["color"]
		col.a *= a
		var shadow := Color(0, 0, 0, a)
		_text(toast["text"], 240, ty, col, 1, "center", shadow)

	# ---- Banner ----
	if game.banner != null and game.banner["life"] > 0.0:
		var b: Dictionary = game.banner
		var fade_in: float = minf(1.0, (b["maxLife"] - b["life"]) * 3.0)
		var fade_out: float = minf(1.0, b["life"] * 2.2)
		var a: float = minf(fade_in, fade_out)
		var title_col: Color = Palette.C["gold"]
		title_col.a = a
		var sub_col: Color = Palette.C["cream2"]
		sub_col.a = a
		var sh := Color(0, 0, 0, a)
		var gold_line := Color(240.0 / 255.0, 182.0 / 255.0, 74.0 / 255.0, 0.6 * a)
		# Compact banner: no band, title at glyph scale 1, framed by two rules.
		# It sits above the tent, so a wave call never hides what it warns about.
		var rule := maxf(156.0, BitmapFont.text_width(b["sub"], 1) + 8.0)
		# The upper rule stays inside the gap between the two HUD panels.
		draw_rect(Rect2(162, 55, 156, 1), gold_line)
		draw_rect(Rect2(roundf(240.0 - rule / 2.0), 79, rule, 1), gold_line)
		_text(b["title"], 240, 59, title_col, 1, "center", sh)
		_text(b["sub"], 240, 70, sub_col, 1, "center", sh)

	# ---- Night wave pips ----
	if not endless and game.waveRunner != null and (phase == "night" or phase == "dusk"):
		var total_waves: int = wr.total_waves()
		for i in range(total_waves):
			var active: bool = i < wr.wave_number()
			var x: float = 240.0 - (total_waves * 9.0) / 2.0 + i * 9.0
			draw_rect(Rect2(roundf(x), 47, 6, 3), Palette.C["purple4"] if active else Palette.C["ink3"])

	# ---- Scout report: how many waves, and what the first one feels like ----
	# y=78 sits below the top panels (which end at 68) so a long mood line never
	# runs through the slot count.
	if game.next_wave_preview != "" and game.banner == null:
		_text(game.next_wave_preview, 240, 78, Color(158.0 / 255.0, 240.0 / 255.0, 226.0 / 255.0, 0.8),
			1, "center")


func _day_hint() -> String:
	if game.day == 1 and not game.hints.get("gathered", false):
		return "TAP OR HOLD E TO GATHER"
	if game.phaseTime < 12.0:
		return "NIGHTFALL IS CLOSE"
	return "HOLD N TO CALL NIGHT EARLY"


# --------------------------------------------------------------------------
# Menus
# --------------------------------------------------------------------------

func _draw_menu() -> void:
	var m = game.menu
	if m == null:
		return
	var layout = game.menu_layout()
	if layout == null:
		return

	draw_rect(Rect2(0, 0, 480, 270), Color(7.0 / 255.0, 5.0 / 255.0, 11.0 / 255.0, 0.6))
	_panel(layout["x"], layout["y"], layout["w"], layout["h"], {
		"fill": Color(24.0 / 255.0, 18.0 / 255.0, 28.0 / 255.0, 0.97),
		"border": Palette.C["gold3"],
		"strong": true,
	})

	var lx: float = layout["x"]
	var ly: float = layout["y"]
	var lw: float = layout["w"]
	_text(m["title"], lx + 14, ly + 10, Palette.C["gold"], 2, "left", Palette.C["black"])
	if m["subtitle"] != "":
		_text(m["subtitle"], lx + lw - 14, ly + 16, Palette.C["cream3"], 1, "right")
	draw_rect(Rect2(lx + 10, ly + 36, lw - 20, 1), Palette.C["ink3"])
	_painter.px(lx + 10, ly + 36, 26, 1, Palette.C["gold2"])

	var rows: Array = layout["rows"]
	for i in range(m["options"].size()):
		var opt: Dictionary = m["options"][i]
		var r: Rect2 = rows[i]
		var selected: bool = i == int(m["index"])
		var affordable: bool = not opt.has("cost") or TowerData.can_afford(game.resources, opt["cost"])
		if selected:
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y),
				Color(240.0 / 255.0, 182.0 / 255.0, 74.0 / 255.0, 0.12))
			_painter.px(r.position.x, r.position.y, 2, r.size.y, Palette.C["gold"])
			_painter.px(r.position.x + r.size.x - 1, r.position.y, 1, r.size.y, Palette.C["gold3"])
		var badge_color: Color = Palette.C["ink2"] if affordable else Palette.C["red3"]
		draw_rect(Rect2(r.position.x + 4, r.position.y + 6, 12, 12), badge_color)
		_text(str(i + 1), r.position.x + 10, r.position.y + 8,
			Palette.C["gold"] if affordable else Palette.C["cream3"], 1, "center")
		var label_col: Color
		if not affordable:
			label_col = Palette.C["cream3"]
		elif selected:
			label_col = Palette.C["cream"]
		else:
			label_col = Palette.C["cream2"]
		_text(opt["label"], r.position.x + 22, r.position.y + 6, label_col)
		if opt.get("desc", "") != "":
			_text(opt["desc"], r.position.x + 22, r.position.y + 17,
				Color(217.0 / 255.0, 195.0 / 255.0, 155.0 / 255.0, 0.86) if affordable else Palette.C["cream3"])
		if opt.has("cost"):
			_draw_cost(opt["cost"], r.position.x + r.size.x - 6, r.position.y + 5, affordable)
		if opt.get("level", "") != "":
			_text(opt["level"], r.position.x + r.size.x - 6, r.position.y + 18, Palette.C["gold2"], 1, "right")
		if opt.get("icon", "") != "" and not opt.has("cost"):
			_icon(opt["icon"], r.position.x + r.size.x - 16, r.position.y + 5)

	var strip = layout.get("detail", null)
	if strip != null:
		_draw_detail_strip(m, strip)

	_text("ENTER SELECT  ·  ESC CLOSE", 240, ly + layout["h"] - 14, Palette.C["cream3"], 1, "center")


## The two-line strip under the mark rows: the selected mark's effect text, then
## its numbers, with the held/cap and the price kept in view as the selection
## moves. A row with no detail (BACK) leaves the strip's room empty, so the panel
## never changes height under the cursor.
func _draw_detail_strip(m: Dictionary, strip: Rect2) -> void:
	draw_rect(Rect2(strip.position.x, strip.position.y - 3, strip.size.x, 1), Palette.C["ink3"])
	var opt: Dictionary = m["options"][int(m["index"])]
	var detail := String(opt.get("detail", ""))
	if detail == "":
		return
	var lines: PackedStringArray = detail.split("\n")
	var left: float = strip.position.x + 2
	var top: float = strip.position.y
	_text(lines[0], left, top, Palette.C["cream2"])
	if opt.has("stock"):
		_text(opt["stock"], strip.end.x - 2, top, Palette.C["gold2"], 1, "right")
	if lines.size() < 2:
		return
	var lower: float = top + 10
	_text(lines[1], left, lower,
		Color(217.0 / 255.0, 195.0 / 255.0, 155.0 / 255.0, 0.86))
	if opt.has("cost"):
		_draw_cost(opt["cost"], strip.end.x - 2, lower + 1,
			TowerData.can_afford(game.resources, opt["cost"]))


func _draw_cost(cost: Dictionary, x_right: float, y: float, affordable: bool) -> void:
	var total := 0.0
	for key in cost.keys():
		total += 13.0 + BitmapFont.text_width(str(int(cost[key])), 1)
	total += (cost.size() - 1) * 5.0
	var x := x_right - total
	for key in cost.keys():
		_icon(key, x, y)
		_text(str(int(cost[key])), x + 9, y + 1, Palette.C["cream"] if affordable else Palette.C["red"])
		x += 13.0 + BitmapFont.text_width(str(int(cost[key])), 1) + 5.0


# --------------------------------------------------------------------------
# Title / end / pause / cursor
# --------------------------------------------------------------------------

func _draw_title() -> void:
	var t := game.time
	draw_texture_rect(ArtLibrary.vignette(), Rect2(0, 0, 480, 270), false)
	draw_rect(Rect2(0, 0, 480, 270), Color(8.0 / 255.0, 6.0 / 255.0, 14.0 / 255.0, 0.12))

	draw_set_transform(Vector2(120, 110), 0.0, Vector2(1, 1))
	draw_texture(ArtLibrary.dog_idle, Vector2(-20, -48))
	draw_set_transform(Vector2(360, 106), 0.0, Vector2(1, 1))
	draw_texture(ArtLibrary.spider("crawler", int(floor(t * 3.0)) % 2), Vector2(-12, -20),
		Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2.ZERO)

	# The logo clears the tent's peak, so the camp is the picture under it.
	_text("EMBER & FANG", 240, 22, Palette.C["gold"], 5, "center", Color("3a1f2e"))
	_text("A KNIGHT'S BEST FRIEND", 240, 64, Palette.C["cream2"], 1, "center", Palette.C["black"])

	if sin(t * 4.0) > -0.3:
		_text("CLICK OR PRESS ENTER", 240, 166, Palette.C["cream"], 2, "center", Palette.C["black"])
	_text("SIR ROWAN SLEEPS. SIR PIP MUST HOLD THE CAMP TILL DAWN.", 240, 185,
		Palette.C["cream3"], 1, "center", Palette.C["black"])

	_panel(62, 196, 356, 60, {"fill": Color(12.0 / 255.0, 9.0 / 255.0, 18.0 / 255.0, 0.8)})
	_text("DAY - GATHER & BUILD", 78, 201, Palette.C["gold"])
	_text("WASD MOVE · TAP OR HOLD E GATHER / INTERACT", 78, 211, Palette.C["cream2"])
	_text("B MARK GROUND · E BUILD · E AT TENT UPGRADE", 78, 221, Palette.C["cream2"])
	_text("NIGHT - DEFEND THE TENT", 78, 233, Palette.C["cream"])
	_text("LMB BITE · SPACE DASH · Q BARK · R BERRY", 78, 243, Palette.C["cream2"])

	_text("SURVIVE 5 NIGHTS", 240, 262, Palette.C["gold2"], 1, "center")


func _draw_end_screen(victory: bool) -> void:
	draw_texture_rect(ArtLibrary.vignette(), Rect2(0, 0, 480, 270), false)
	if victory:
		draw_rect(Rect2(0, 0, 480, 270), Color(40.0 / 255.0, 28.0 / 255.0, 18.0 / 255.0, 0.42))
	else:
		draw_rect(Rect2(0, 0, 480, 270), Color(30.0 / 255.0, 4.0 / 255.0, 14.0 / 255.0, 0.55))

	if victory:
		_text("SUNRISE", 240, 44, Palette.C["gold"], 4, "center", Color("3a1f2e"))
		_text("SIR ROWAN WAKES. THE CAMP HELD.", 240, 84, Palette.C["cream2"], 1, "center", Palette.C["black"])
	else:
		_text("THE CAMP HAS FALLEN", 240, 44, Palette.C["eye"], 3, "center", Palette.C["black"])
		_text("THE SPIDERS TOOK THE TENT AT NIGHTFALL", 240, 78, Palette.C["cream3"], 1, "center", Palette.C["black"])

	_panel(130, 100, 220, 92, {"fill": Color(10.0 / 255.0, 8.0 / 255.0, 15.0 / 255.0, 0.85)})
	var endless: bool = game.mode == "endless"
	_text("WAVES CLEARED" if endless else "NIGHTS SURVIVED", 146, 112, Palette.C["cream3"])
	_text(str(game.waves_cleared() if endless else game.total_nights), 334, 112, Palette.C["gold"], 1, "right")
	_text("BEST WAVE" if endless else "CYCLE REACHED", 146, 128, Palette.C["cream3"])
	_text(str(SaveGame.best_wave if endless else game.cycle), 334, 128, Palette.C["cream"], 1, "right")
	_text("SPIDERS SLAIN", 146, 144, Palette.C["cream3"])
	_text(str(game.stats["kills"]), 334, 144, Palette.C["cream"], 1, "right")
	_text("RESOURCES GATHERED", 146, 160, Palette.C["cream3"])
	_text(str(game.stats["gathered"]), 334, 160, Palette.C["cream"], 1, "right")
	_text("DEFENSES BUILT", 146, 176, Palette.C["cream3"])
	_text(str(game.stats["towersBuilt"]), 334, 176, Palette.C["cream"], 1, "right")

	_text("PRESS ENTER TO PLAY AGAIN", 240, 216, Palette.C["cream"], 2, "center", Palette.C["black"])
	_text("OR CLICK ANYWHERE", 240, 236, Palette.C["cream3"], 1, "center", Palette.C["black"])


func _draw_pause() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(7.0 / 255.0, 5.0 / 255.0, 11.0 / 255.0, 0.65))
	_panel(160, 80, 160, 118, {
		"fill": Color(22.0 / 255.0, 16.0 / 255.0, 26.0 / 255.0, 0.97),
		"border": Palette.C["gold3"],
		"strong": true,
	})
	_text("PAUSED", 240, 94, Palette.C["gold"], 3, "center", Palette.C["black"])
	_text("ESC RESUME", 240, 130, Palette.C["cream2"], 1, "center")
	_text("M MUTE SOUND", 240, 144, Palette.C["cream2"], 1, "center")
	_text("ENTER RESTART RUN", 240, 158, Palette.C["cream2"], 1, "center")
	_text("F FULLSCREEN", 240, 172, Palette.C["cream2"], 1, "center")
	_text("BACKSPACE SKIP TUTORIAL" if game.tutorial != null else "THE FOREST WAITS...",
		240, 187, Palette.C["cream3"], 1, "center")


func _draw_cursor() -> void:
	if not game.mouse["inside"]:
		return
	var mx := roundf(game.mouse["x"])
	var my := roundf(game.mouse["y"])
	var color: Color = Palette.C["gold"] if game.menu != null else Palette.C["cream"]
	draw_rect(Rect2(mx - 4, my, 3, 1), Palette.C["ink"])
	draw_rect(Rect2(mx + 2, my, 3, 1), Palette.C["ink"])
	draw_rect(Rect2(mx, my - 4, 1, 3), Palette.C["ink"])
	draw_rect(Rect2(mx, my + 2, 1, 3), Palette.C["ink"])
	draw_rect(Rect2(mx - 3, my, 3, 1), color)
	draw_rect(Rect2(mx + 1, my, 3, 1), color)
	draw_rect(Rect2(mx, my - 3, 1, 3), color)
	draw_rect(Rect2(mx, my + 1, 1, 3), color)
	draw_rect(Rect2(mx, my, 1, 1), color)
