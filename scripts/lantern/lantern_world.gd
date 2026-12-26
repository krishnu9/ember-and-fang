class_name LanternWorld
extends Node2D
## Draws the ground and everything standing on it, back to front.

var game: LanternGame
var ui: LanternUI


func _draw() -> void:
	if game == null:
		return
	draw_texture(LanternArt.tex("clearing"), Vector2.ZERO)
	var things: Array[Dictionary] = [{"y": LanternMap.FIRE.y, "draw": _fire}]
	for i in LanternMap.SPOTS.size():
		if game.post_at(i) == null:
			_stump(i)
	for p in game.posts:
		things.append({"y": p.pos.y, "draw": _post.bind(p)})
	for f in game.foes:
		things.append({"y": f.pos.y, "draw": _foe.bind(f)})
	things.append({"y": game.pip.pos.y, "draw": _pip})
	_orders()
	things.sort_custom(func(a, b): return a["y"] < b["y"])
	for t in things:
		(t["draw"] as Callable).call()


func _stump(i: int) -> void:
	var at: Vector2 = LanternMap.SPOTS[i]
	LanternArt.stamp(self, LanternArt.tex("stump"), at, Vector2(28, 16), false,
		Color(1.25, 1.2, 1.05) if ui.hover_spot == i or ui.open_spot == i else Color.WHITE)


func _orders() -> void:
	if game.state == "title":
		return
	# Where Pip was told to stand, and the ground he guards from there.
	if game.marked == null and game.pip.pos.distance_to(game.pip.post) > 8.0:
		var at := game.pip.post
		var s := 1.0 + 0.12 * sin(game.time * 8.0)
		_ring(at, 13.0 * s, Palette.C["cream"], 2.0)


func _ring(at: Vector2, r: float, col: Color, w: float) -> void:
	draw_set_transform(at.round(), 0.0, Vector2(1.0, 1.0 / LanternMap.SLANT))
	draw_arc(Vector2.ZERO, r, 0, TAU, 48, col, w)
	draw_set_transform(Vector2.ZERO)


func _fire() -> void:
	LanternArt.stamp(self, LanternArt.tex("fire_%d" % (int(game.time * 9.0) % 4)), LanternMap.FIRE, Vector2(32, 48))


func _post(p: LanternGame.Post) -> void:
	LanternArt.shadow(self, p.pos + Vector2(0, 2), 22, 8)
	if p.type == "lantern":
		LanternArt.stamp(self, LanternArt.tex("lantern_%d" % p.level), p.pos, Vector2(22, 86), false,
			Color.WHITE.lerp(Color(0.42, 0.42, 0.58), p.smother))
	else:
		var frames := ArtLibrary.tower_frames(p.type, p.level)
		var foot: Vector2i = ArtLibrary.anchor_of("tower_" + p.type)
		LanternArt.stamp(self, frames[int(game.time * 8.0 + p.pos.x) % frames.size()], p.pos, Vector2(foot))
	if p.web > 0.0:
		LanternArt.stamp(self, LanternArt.tex("web"), p.pos + Vector2(0, -30), Vector2(36, 32))


func _foe(f: LanternGame.Foe) -> void:
	var boss := f.type == "boss"
	LanternArt.shadow(self, f.pos + Vector2(0, 1), 40 if boss else 15, 11 if boss else 5)
	var frame := LanternArt.foe_frame(f, game.time)
	var foot := LanternArt.foe_foot(f)
	LanternArt.stamp(self, LanternArt.tex(frame), f.body(), foot, f.left)
	if f.flash > 0.0:
		LanternArt.stamp(self, LanternArt.white(frame), f.body(), foot, f.left, Color(1, 1, 1, 0.7))
	if f.slow_time > 0.0:
		draw_rect(Rect2(f.pos.round() + Vector2(-9, -2), Vector2(18, 3)), Palette.C["green6"])


func _pip() -> void:
	var p := game.pip
	LanternArt.shadow(self, p.pos + Vector2(0, 1), 21, 7)
	var frame := LanternArt.pip_frame(p)
	LanternArt.stamp(self, LanternArt.tex(frame), p.pos, Vector2(30, 43), p.left)
	if p.hurt > 0.12:
		LanternArt.stamp(self, LanternArt.white(frame), p.pos, Vector2(30, 43), p.left, Color(1, 0.7, 0.7, 0.7))
