class_name LanternUI
extends Node2D
## Everything above the night: eyes in the dark, embers, shots, bars and HUD.
## It also owns the click targets, so what is drawn is what can be pressed.

const INK := Color("171221")
const PANEL := Color(0.09, 0.07, 0.13, 0.92)

var game: LanternGame
var mouse := Vector2(-100, -100)
var hover_spot := -1
var hover_foe: LanternGame.Foe = null
var open_spot := -1
## The gift at the camp fire opens only when it is clicked.
var gift_open := false
var paused := false
## Click targets drawn this frame: [Rect2, Callable], topmost last.
var buttons: Array = []

var _hover_type := ""
## The saved run and the record of each mode: the five nights, then the Long Night.
var _runs := [{}, {}]
var _bests := [0, 0]
var _run_seen_in := ""


func _process(_dt: float) -> void:
	queue_redraw()


func close() -> void:
	open_spot = -1
	gift_open = false


## Runs the button under `at`. False means the click is for the world.
func press(at: Vector2) -> bool:
	for i in range(buttons.size() - 1, -1, -1):
		if (buttons[i][0] as Rect2).has_point(at):
			(buttons[i][1] as Callable).call()
			return true
	return false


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
		var box := Rect2(at + Vector2(-26, -18), Vector2(52, 34)) if p == null else Rect2(at + Vector2(-22, -76), Vector2(44, 88))
		if box.has_point(mouse):
			hover_spot = i


func _draw() -> void:
	if game == null:
		return
	buttons.clear()
	_world_marks()
	_particles()
	if game.state == "title":
		_title()
		return
	_hud()
	if game.state in ["day", "night", "camp"]:
		_waves_badges()
		if game.state == "camp" and not game.offer.is_empty():
			_gift_marker()
		if open_spot >= 0:
			_build_panel()
		_hint()
	if game.state == "camp" and gift_open and not game.offer.is_empty():
		_gifts()
	if game.state == "dawn":
		_dawn()
	elif game.state in ["won", "lost"]:
		_ending()
	if paused:
		_paused()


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
			_bar(f.body() + Vector2(-32 if boss else -14, -88 if boss else (16 if f.clinging else -42)), 64 if boss else 28, f.hp / f.max_hp, Palette.C["eye"])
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
		elif p.smother > 0.0:
			_warning("bell", p.pos + Vector2(0, -80 - LanternGame.perch_of(p).y), _light_left(p))
	var pip := game.pip
	if pip.ko > 0.0:
		_bar(pip.pos + Vector2(-20, -40), 40, 1.0 - pip.ko / float(game.data["dog"]["ko_time"]), Palette.C["cream"])
	elif pip.hp < pip.max_hp:
		_bar(pip.pos + Vector2(-20, -58), 40, pip.hp / pip.max_hp, Palette.C["green6"] if pip.hp > pip.max_hp * 0.35 else Palette.C["orange"])
	if hover_spot >= 0 and open_spot < 0:
		var p := game.post_at(hover_spot)
		if p != null:
			_reach(p.type, p.pos, p.level)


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


# --- HUD ------------------------------------------------------------------

func _text(s: String, x: float, y: float, col: Color, scale_by := 2, align := "left") -> void:
	BitmapFont.draw_text(self, s, x, y, col, {"scale": scale_by, "align": align, "shadow": INK})


func _panel(r: Rect2, edge := Color("6b4d6e")) -> void:
	r = Rect2(r.position.round(), r.size)
	draw_rect(r.grow(2), INK)
	draw_rect(r, edge)
	draw_rect(r.grow(-2), PANEL.lightened(0.02) if edge != Color("6b4d6e") else PANEL)


func _button(r: Rect2, label: String, act: Callable, on := true, primary := false) -> void:
	var hot := r.has_point(mouse) and on
	var face: Color = Palette.C["gold"] if primary else Color("4a3550")
	if hot:
		face = face.lightened(0.18)
	if not on:
		face = Color("2b2233")
	draw_rect(r.grow(2), INK)
	draw_rect(r, face)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - 4), Vector2(r.size.x, 4)), face.darkened(0.3))
	var col: Color = INK if primary and on else (Palette.C["cream"] if on else Color("8a7a90"))
	BitmapFont.draw_text(self, label, r.get_center().x, r.get_center().y - 8, col, {"scale": 2, "align": "center"})
	if on:
		buttons.append([r, act])
	else:
		buttons.append([r, func(): Audio.sfx("error")])


func _hud() -> void:
	_run_seen_in = "" if game.state not in ["title", "won", "lost"] else _run_seen_in
	_panel(Rect2(14, 14, 206, 40))
	draw_texture_rect(LanternArt.tex("ember_0"), Rect2(22, 20, 24, 26), false)
	_text(str(game.embers), 52, 27, Palette.C["ember"], 2)
	# Rowan's sleep: what the spiders are really eating
	var hurt: bool = game._heart_flash > 0.0 and int(game.time * 14.0) % 2 == 0
	for i in 10:
		var on := i < game.hearts
		draw_rect(Rect2(112 + i * 10, 26, 8, 16), INK)
		draw_rect(Rect2(113 + i * 10, 27, 6, 14), (Palette.C["white"] if hurt else Palette.C["red"]) if on else Color("33263d"))
	if game.state != "won" and game.state != "lost":
		var label := "DAY %d" % (game.night + 1)
		if game.long_night:
			label = {"day": "THE LAST DAYLIGHT", "camp": "CAMP   %d WAVES CLEARED" % game.cleared}.get(game.state,
				"WAVE %d   CAMP AFTER %d" % [game.long_wave(), (game.watch + 1) * game.wave_count()])
		elif game.state == "night":
			label = "NIGHT %d   WAVE %d OF %d" % [game.night + 1, maxi(1, game.wave + 1), game.wave_count()]
		_text(label, 900, 22, Palette.C["cream"], 2, "right")
	if game.state == "day":
		_button(Rect2(770, 484, 174, 40), "START NIGHT", func(): close(); game.begin_night(), true, true)
	elif game.state == "camp":
		_button(Rect2(770, 484, 174, 40), "BREAK CAMP", func(): close(); game.begin_night(), true, true)
	elif game.state == "night":
		_bark_button()
		if game.gap > 0.0 and game.wave >= 0:
			_button(Rect2(742, 484, 202, 40), "NEXT WAVE  %d" % ceili(game.gap), game.call_wave, true, true)
	if game.state in ["day", "night", "camp"]:
		_button(Rect2(912, 14, 32, 32), "II", func(): paused = true)


func _bark_button() -> void:
	var r := Rect2(16, 470, 118, 54)
	var full := float(game.data["dog"]["bark_cd"])
	var ready := game.pip.bark_cd <= 0.0 and game.pip.ko <= 0.0
	_button(r, "", func(): game.bark(), true, ready)
	if not ready:
		draw_rect(Rect2(r.position, Vector2(r.size.x * (1.0 - game.pip.bark_cd / full), r.size.y)), Color(Palette.C["gold"], 0.25))
	var col := INK if ready else Color("8a7a90")
	BitmapFont.draw_text(self, "BARK", r.get_center().x, 478, col, {"scale": 3, "align": "center"})
	BitmapFont.draw_text(self, "SPACE", r.get_center().x, 504, col, {"scale": 1, "align": "center"})
	if r.has_point(mouse):
		_ring(game.pip.pos, game.bark_radius(), Color(Palette.C["gold"], 0.9))


## What comes next and from where, at the mouth of each lane. No secrets: a
## defense can only be planned against a threat that has been shown.
func _waves_badges() -> void:
	if game.state == "night" and game.gap <= 0.0:
		return
	var by_lane := [{}, {}]
	for g in game.next_wave():
		var lane: Dictionary = by_lane[int(g["lane"])]
		lane[g["type"]] = int(lane.get(g["type"], 0)) + int(g["count"])
	for i in 2:
		var kinds: Dictionary = by_lane[i]
		if kinds.is_empty():
			continue
		var w := 20.0 + kinds.size() * 90.0
		if kinds.has("boss"):
			w += 40.0
		var r := Rect2(14, 172, w, 48) if i == 0 else Rect2(386, 14, w, 48)
		_panel(r, Palette.C["eye"])
		var x := r.position.x + 10
		for type in kinds:
			var t := LanternArt.tex("spiders/%s_0" % type)
			draw_texture(t, Vector2(x, r.position.y + (2 if type != "boss" else -40)))
			x += t.get_width() - (2 if type != "boss" else 6)
			_text(str(kinds[type]), x, r.position.y + 18, Palette.C["cream"], 2)
			x += 34


func _hint() -> void:
	var s := ""
	if open_spot >= 0 or gift_open:
		return
	if hover_foe != null and hover_foe != game.marked:
		s = "%s: CLICK TO SEND PIP AFTER IT" % game.data["enemies"][hover_foe.type]["name"]
	elif game.state == "camp" or game.long_night and game.state == "night" and game.gap > 0.0:
		s = game.omen()
		if game.state == "camp" and not game.offer.is_empty():
			s = "A GIFT WAITS AT THE FIRE. TAKE IT NOW."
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
	var gift := game.arrival(game.progress())
	if gift != "" and game.state in ["day", "camp"] and not game.posts.any(func(p): return p.type == gift):
		_text("NEW DEFENSE: %s" % game.data["towers"][gift]["name"], 480, 474, Palette.C["gold"], 2, "center")
	if s != "":
		_text(s, 480, 500, Palette.C["cream"], 2, "center")


# --- Panels ---------------------------------------------------------------

func _build_panel() -> void:
	var at: Vector2 = LanternMap.SPOTS[open_spot]
	var p := game.post_at(open_spot)
	var types: Array = game.data["towers"].keys()
	var w := 372.0 if p == null else 344.0
	var x := clampf(at.x - w / 2, 10, 950 - w)
	var h := 202.0 if p == null else 118.0
	var y := at.y + 26 if at.y < 300 else at.y - h - (24 if p == null else 96)
	var r := Rect2(x, y, w, h)
	_hover_type = ""
	if p == null:
		for i in types.size():
			var card := Rect2(x + 8 + i % 4 * 90, y + 8 + i / 4 * 84, 86, 78)
			if card.has_point(mouse):
				_hover_type = types[i]
		if _hover_type != "":
			_reach(_hover_type, at, 1)
	else:
		_reach(p.type, p.pos, p.level)
	_panel(r)
	buttons.append([r, func(): pass])
	if p == null:
		for i in types.size():
			var type: String = types[i]
			var d: Dictionary = game.data["towers"][type]
			var card := Rect2(x + 8 + i % 4 * 90, y + 8 + i / 4 * 84, 86, 78)
			if not game.unlocked(type):
				draw_rect(card, Color("281d30"))
				_tower_icon(type, Vector2(card.get_center().x, card.position.y + 56), false, true)
				BitmapFont.draw_text(self, "%s %d" % ["CAMP" if game.long_night else "DAY", int(d["unlock"]) + (0 if game.long_night else 1)],
					card.get_center().x, card.end.y - 17, Color("8a7a90"), {"scale": 2, "align": "center"})
				buttons.append([card, func(): Audio.sfx("error")])
				continue
			var can := game.embers >= int(d["cost"])
			draw_rect(card, Color("5a4260") if _hover_type == type else Color("33263d"))
			_tower_icon(type, Vector2(card.get_center().x, card.position.y + 56), can)
			_text(str(int(d["cost"])), card.get_center().x, card.end.y - 17, Palette.C["ember"] if can else Palette.C["red"], 2, "center")
			buttons.append([card, func(): if game.build(open_spot, type): close()])
		var line := "PICK A DEFENSE"
		if _hover_type != "":
			var d: Dictionary = game.data["towers"][_hover_type]
			line = d["desc"] if game.unlocked(_hover_type) else "%s: NOT YET" % d["name"]
		BitmapFont.draw_text(self, line, x + w / 2, y + 182, Palette.C["cream2"], {"scale": 1 if line.length() > 30 else 2, "align": "center"})
	else:
		var d: Dictionary = game.data["towers"][p.type]
		_text("%s  LEVEL %d" % [d["name"], p.level], x + 14, y + 14, Palette.C["cream"])
		BitmapFont.draw_text(self, d["desc"], x + 14, y + 36, Palette.C["cream2"], {"scale": 2})
		var cost := game.upgrade_cost(p)
		_button(Rect2(x + 12, y + 64, 190, 40), "UPGRADE %d" % cost if cost > 0 else "TOP LEVEL",
			func(): game.upgrade(p), cost > 0 and game.embers >= cost, true)
		_button(Rect2(x + 214, y + 64, 118, 40), "SELL %d" % game.sell_value(p), func(): game.sell(p); close())


func _tower_icon(type: String, foot: Vector2, on: bool, hidden := false) -> void:
	var tint := Color.WHITE if on else (Color(0.2, 0.16, 0.24) if hidden else Color(0.5, 0.45, 0.55))
	var tex := LanternArt.tex("towers/%s_1_0" % type)
	var src: Rect2 = {"arrow": Rect2(18, 38, 52, 52), "brazier": Rect2(18, 44, 52, 52), "bramble": Rect2(14, 68, 60, 48),
		"lantern": Rect2(16, 34, 52, 52), "mirror": Rect2(18, 35, 52, 52), "owl": Rect2(18, 28, 52, 52),
		"catapult": Rect2(14, 62, 60, 52), "bell": Rect2(18, 44, 52, 52)}[type]
	draw_texture_rect_region(tex, Rect2(foot - Vector2(src.size.x / 2, src.size.y).round(), src.size), src, tint)


## Read once per screen: `_draw` runs every frame, the file does not change.
func _saved_run(long_night: bool) -> Dictionary:
	if _run_seen_in != game.state:
		_run_seen_in = game.state
		_runs = [LanternSave.run(), LanternSave.run(true)]
		_bests = [LanternSave.best(), LanternSave.best(true)]
	return _runs[int(long_night)]


func _veil(alpha: float) -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color(0.05, 0.04, 0.1, alpha))
	buttons.append([Rect2(0, 0, 960, 540), func(): pass])


func _title() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color(0.04, 0.04, 0.1, 0.45))
	_text("EMBER & FANG", 480, 112, Palette.C["gold"], 8, "center")
	draw_texture_rect(LanternArt.tex("pip/idle_%d" % (int(game.time * 3.0) % 3)), Rect2(366, 196, 228, 144), false)
	_text("TOWERS SHOOT ONLY WHAT THE LIGHT TOUCHES.", 480, 366, Palette.C["cream"], 2, "center")
	_text("YOUR DOG CARRIES THE LIGHT.", 480, 390, Palette.C["cream"], 2, "center")
	var run := _saved_run(false)
	if run.is_empty():
		_button(Rect2(250, 420, 460, 42), "FIVE NIGHTS", game.start, true, true)
	else:
		_button(Rect2(250, 420, 300, 42), "CONTINUE DAY %d" % (int(run["night"]) + 1), func(): game.restore(run), true, true)
		_button(Rect2(560, 420, 150, 42), "NEW GAME", game.start)
	var vigil := _saved_run(true)
	if vigil.is_empty():
		_button(Rect2(250, 472, 460, 42), "THE LONG NIGHT", game.start.bind(true))
	else:
		_button(Rect2(250, 472, 300, 42), "LONG NIGHT, WAVE %d" % (int(vigil["cleared"]) + 1), func(): game.restore(vigil))
		_button(Rect2(560, 472, 150, 42), "NEW NIGHT", game.start.bind(true))
	if _bests[0] > 0:
		_text("BEST", 730, 424, Palette.C["cream2"])
		_text("%d OF %d NIGHTS" % [_bests[0], game.data["nights"].size()], 730, 444, Palette.C["cream2"])
	if _bests[1] > 0:
		_text("BEST", 730, 476, Palette.C["cream2"])
		_text("%d WAVES" % _bests[1], 730, 496, Palette.C["cream2"])


func _dawn() -> void:
	_veil(0.5)
	_text("DAWN. ROWAN SLEPT THROUGH IT.", 480, 122, Palette.C["gold"], 3, "center")
	_text("TEACH PIP ONE THING", 480, 164, Palette.C["cream"], 2, "center")
	_cards(game.pick_perk)
	var gift := game.arrival(game.night + 1)
	if gift != "":
		_text("TODAY YOU CAN ALSO BUILD", 480, 372, Palette.C["cream"], 2, "center")
		_tower_icon(gift, Vector2(480, 452), true)
		_text(game.data["towers"][gift]["name"], 480, 462, Palette.C["gold"], 2, "center")
		BitmapFont.draw_text(self, game.data["towers"][gift]["desc"], 480, 486, Palette.C["cream2"], {"scale": 2, "align": "center"})


## A gift over the fire. It waits there: nothing opens until it is clicked.
func _gift_marker() -> void:
	var at := (LanternMap.FIRE + Vector2(0, -74 + sin(game.time * 4.0) * 4.0)).round()
	var r := Rect2(at - Vector2(20, 18), Vector2(40, 36))
	_panel(r, Palette.C["cream"] if r.has_point(mouse) else Palette.C["gold"])
	draw_rect(Rect2(at + Vector2(-10, -4), Vector2(20, 13)), Palette.C["red"])
	draw_rect(Rect2(at + Vector2(-12, -8), Vector2(24, 5)), Palette.C["red"].lightened(0.15))
	draw_rect(Rect2(at + Vector2(-2, -12), Vector2(4, 21)), Palette.C["gold"])
	buttons.append([r.grow(6), func(): open_spot = -1; gift_open = true; Audio.sfx("ui")])


func _gifts() -> void:
	_veil(0.5)
	_text("CAMP. THE NIGHT IS STILL OUT THERE.", 480, 122, Palette.C["gold"], 3, "center")
	_text("TAKE ONE", 480, 164, Palette.C["cream"], 2, "center")
	_cards(func(id: String): game.pick_gift(id); gift_open = false)
	_button(Rect2(370, 372, 220, 44), "NOT YET", close)


func _cards(pick: Callable) -> void:
	for i in game.offer.size():
		var id: String = game.offer[i]
		var d: Dictionary = game.data["perks"].get(id, game.data["long_night"]["gifts"].get(id))
		var r := Rect2(480 - game.offer.size() * 113 + 9 + i * 226, 206, 208, 134)
		var hot := r.has_point(mouse)
		_panel(r, Palette.C["gold"] if hot else Color("6b4d6e"))
		_text(d["name"], r.get_center().x, r.position.y + 28, Palette.C["gold"], 2, "center")
		var lines: PackedStringArray = String(d["desc"]).split("\n")
		for n in lines.size():
			BitmapFont.draw_text(self, lines[n], r.get_center().x, r.position.y + 66 + n * 22, Palette.C["cream"], {"scale": 2 if lines[n].length() < 17 else 1, "align": "center"})
		buttons.append([r, pick.bind(id)])


func _ending() -> void:
	_veil(0.62)
	var won := game.state == "won"
	_text("THE WIDOW IS DEAD" if won else "THEY WOKE ROWAN", 480, 128, Palette.C["gold"] if won else Palette.C["eye"], 5, "center")
	var line := "GOOD DOG." if won else "NIGHT %d, WAVE %d" % [game.night + 1, game.wave + 1]
	if game.long_night:
		line = "%d WAVES CLEARED" % game.cleared
	_text(line, 480, 186, Palette.C["cream"], 3, "center")
	_text("SPIDERS STOPPED  %d" % game.stats["kills"], 480, 246, Palette.C["cream2"], 2, "center")
	_text("EMBERS FETCHED %d, LEFT TO GO COLD %d" % [game.stats["fetched"], game.stats["cold"]], 480, 274, Palette.C["cream2"], 2, "center")
	var run := _saved_run(game.long_night)
	_button(Rect2(370, 396, 220, 44), "TITLE", game.to_title)
	if game.long_night:
		_text("YOUR BEST  %d" % _bests[1], 480, 302, Palette.C["gold"], 2, "center")
		_button(Rect2(370, 330, 220, 52), "TRY AGAIN", game.start.bind(true), true, true)
	elif won or run.is_empty():
		_button(Rect2(370, 330, 220, 52), "PLAY AGAIN", game.start, true, true)
	else:
		_button(Rect2(230, 330, 240, 52), "TRY DAY %d AGAIN" % (int(run["night"]) + 1), func(): game.restore(run), true, true)
		_button(Rect2(490, 330, 240, 52), "START OVER", game.start)


func _paused() -> void:
	_veil(0.6)
	_text("PAUSED", 480, 190, Palette.C["gold"], 5, "center")
	_text("CLICK GROUND: SEND PIP      CLICK SPIDER: SIC IT", 480, 256, Palette.C["cream"], 2, "center")
	_text("SPACE: BARK      M: SOUND      F: FULL SCREEN", 480, 284, Palette.C["cream"], 2, "center")
	_button(Rect2(370, 330, 220, 52), "RESUME", func(): paused = false, true, true)
	_button(Rect2(370, 396, 220, 44), "TITLE", func(): paused = false; close(); game.to_title())
	var kept := "THE NIGHT YOU ARE IN" if not game.long_night else "ANYTHING SINCE THE LAST CAMP"
	_text("LEAVING LOSES %s." % kept, 480, 456, Palette.C["cream2"], 2, "center")
