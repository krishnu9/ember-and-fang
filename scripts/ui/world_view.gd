class_name WorldView
extends Node2D
## Draws the shaken world layer: background, pads and y-sorted actors.
## Mirrors renderWorld() from game.js.

var game: Game

var _art: ArtBuilder
var _painter: CanvasPainter


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = ArtLibrary.art
	_painter = CanvasPainter.new(self)


func _draw() -> void:
	if game == null:
		return
	var t := game.time
	draw_texture(game.world.bg, Vector2.ZERO)

	for pad in game.world.pads:
		var near: bool = (
			game.nearNode == null
			and game.dog != null
			and Util.dist(game.dog.x, game.dog.y, pad.x, pad.y) < 27.0
			and game.menu == null
		)
		_art.draw_pad(_painter, pad.x, pad.y, t, near, pad.tower == null)

	var list: Array = []
	for node in game.world.nodes:
		list.append({"y": node.y, "kind": "node", "obj": node})
	list.append({"y": game.world.tent.y, "kind": "tent"})
	list.append({"y": game.world.campfire.y, "kind": "fire"})
	for pad in game.world.pads:
		if pad.tower != null:
			list.append({"y": pad.tower.y, "kind": "tower", "obj": pad.tower})
	for c in game.world.critters:
		if c.alive:
			list.append({"y": c.y, "kind": "critter", "obj": c})
	if game.phase != "title":
		list.append({"y": game.dog.y, "kind": "dog"})
	for e in game.enemies:
		if not e.dead:
			list.append({"y": e.y, "kind": "enemy", "obj": e})
	for p in game.pickups:
		list.append({"y": p["y"], "kind": "pickup", "obj": p})

	list.sort_custom(func(a, b): return a["y"] < b["y"])

	for item in list:
		match item["kind"]:
			"node":
				var node = item["obj"]
				_art.draw_node(_painter, node.type, node.x, node.y, node.variant, node.charges,
					node.shake, t, game.nearNode == node)
			"tent":
				_art.draw_tent_node(_painter, game.world.tent.x, game.world.tent.y, t)
			"fire":
				_art.draw_campfire(_painter, game.world.campfire.x, game.world.campfire.y, t,
					game.upgrades["fire"])
			"tower":
				_draw_tower(item["obj"], t)
			"critter":
				_draw_critter(item["obj"], t)
			"dog":
				_draw_dog(t)
			"enemy":
				_draw_enemy(item["obj"], t)
			"pickup":
				var p = item["obj"]
				var bob := sin(t * 4.0 + p["x"]) * 1.5
				_art.draw_pickup(_painter, p["kind"], p["x"], p["y"] + bob)


func _draw_tower(tower: Tower, t: float) -> void:
	var frames := ArtLibrary.tower_frames(tower.type, tower.level)
	var fi := int(floor(t * 8.0 + tower.x * 0.1)) % frames.size()
	var anchor: Vector2 = ArtLibrary.TOWER_ANCHORS[tower.type]
	_blit(frames[fi], tower.x - anchor.x, tower.y - anchor.y, false, 1.0)
	if tower.flash > 0.0:
		var top := tower.y - anchor.y + 10.0
		_painter.px(tower.x + 4.0, top, 3, 1, Palette.C["ember"])
		_painter.px(tower.x + 6.0, top - 1.0, 1, 3, Palette.C["ember"])
	if tower.hp < tower.maxHp:
		var w := 16.0
		var pct := maxf(0.0, tower.hp / tower.maxHp)
		_painter.px(tower.x - w / 2.0 - 1.0, tower.y - 46.0, w + 2.0, 4.0, Palette.C["ink"])
		_painter.px(tower.x - w / 2.0, tower.y - 45.0, roundf(w * pct), 2.0,
			Palette.C["green4"] if pct > 0.4 else Palette.C["red"])


func _draw_critter(c, t: float) -> void:
	var hop := absf(sin(t * 3.0 + c.seed)) > 0.65
	var py := roundf(c.y) - (2.0 if hop else 0.0)
	_painter.push()
	_painter.translate(roundf(c.x), py)
	_painter.alpha = 0.22
	_painter.ellipse(0, 2, 5, 2, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()
	_blit(ArtLibrary.rabbit, roundf(c.x) - 4.0, py - 8.0, c.vx < 0.0, 1.0)
	if c.hurtFlash > 0.0:
		_blit(ArtLibrary.rabbit_white, roundf(c.x) - 4.0, py - 8.0, c.vx < 0.0, 0.7)


func _draw_dog(t: float) -> void:
	var dog = game.dog
	var bob := 0.0
	if dog.moving:
		bob = -1.0 if int(floor(t * 10.0)) % 2 != 0 else 0.0
	else:
		bob = 0.0 if sin(t * 2.2) > 0.0 else -1.0
	var dx := roundf(dog.x)
	var dy := roundf(dog.y)

	_painter.push()
	_painter.translate(dx, dy)
	_painter.alpha = 0.3
	_painter.ellipse(0, 1, 7, 2, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()

	if dog.ko > 0.0:
		draw_set_transform(Vector2(dx, dy + 2.0), PI / 2.0)
		draw_texture(ArtLibrary.dog_idle, Vector2(-8, -16), Color(1, 1, 1, 0.8))
		draw_set_transform(Vector2.ZERO)
		for i in range(3):
			var a := t * 3.0 + (float(i) / 3.0) * Util.TAU
			_painter.px(dog.x + cos(a) * 8.0, dog.y - 18.0 + sin(a) * 2.0, 2, 2, Palette.C["gold"])
		return

	var y_bob := dy + bob
	if dog.dash > 0.0:
		for i in range(1, 4):
			var a := 0.22 * (4.0 - i) * 0.5
			_blit(ArtLibrary.dog_idle, dx - dog.facing * i * 5.0 - 8.0, y_bob - 16.0, dog.facing < 0, a)

	var fi := int(floor(t * (10.0 if dog.moving else 4.0))) % 2
	var frame := ArtLibrary.dog_frame(dog.moving, fi)
	var white := ArtLibrary.dog_frame_white(dog.moving, fi)
	_blit(frame, dx - 8.0, y_bob - 16.0, dog.facing < 0, 1.0)
	if dog.hurtFlash > 0.35:
		_blit(white, dx - 8.0, y_bob - 16.0, dog.facing < 0, 0.7)

	if dog.weaponLevel > 0:
		var wx := -8.0 if dog.facing < 0 else 6.0
		_painter.px(dx + wx, y_bob - 7.0, 2, 2, Palette.C["gold"])
		_painter.px(dx + (-9.0 if dog.facing < 0 else 7.0), y_bob - 11.0, 1, 4,
			Palette.C["tealGlow"] if dog.weaponLevel > 1 else Palette.C["stone4"])
		_painter.px(dx + wx, y_bob - 12.0, 1, 1, Palette.C["gold2"])

	if dog.invuln > 0.0 and int(floor(t * 14.0)) % 2 == 0:
		_blit(white, dx - 8.0, y_bob - 16.0, dog.facing < 0, 0.45)


func _draw_enemy(e: Enemy, t: float) -> void:
	var scale := 2.0 if e.type == "boss" else 1.0
	var bob := int(floor(t * 8.0 + e.seed)) % 2
	var tex := ArtLibrary.spider(e.type, bob)
	var white := ArtLibrary.spider_white(e.type, bob)
	var flip := e.vx < -2.0

	# Ground shadow (unscaled, same as the original).
	_painter.push()
	_painter.translate(roundf(e.x), roundf(e.y))
	_painter.alpha = 0.3
	_painter.ellipse(0, 1, 7.0 * scale, 2.5 * scale, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()

	var alpha := 0.8 if e.stun > 0.0 else 1.0
	_blit_scaled(tex, e.x, e.y, flip, scale, alpha)
	if e.flash > 0.05:
		_blit_scaled(white, e.x, e.y, flip, scale, 0.75)

	_painter.push()
	_painter.translate(roundf(e.x), roundf(e.y))
	if scale > 1.0:
		_painter.scale(scale, scale)
	if e.slowTimer > 0.0:
		_painter.px(-5.0 * scale, -9.0 * scale, 2, 1, Palette.C["blue4"])
		_painter.px(3.0 * scale, -6.0 * scale, 1, 1, Palette.C["blue4"])
	if e.burnTimer > 0.0:
		_painter.px(-2.0 * scale, -10.0 * scale, 1, 1, Palette.C["ember"])
		_painter.px(3.0 * scale, -11.0 * scale, 1, 1, Palette.C["orange"])
	if e.stun > 0.0:
		for i in range(3):
			var a := t * 8.0 + (float(i) / 3.0) * Util.TAU
			_painter.px(cos(a) * 8.0 * scale, -13.0 * scale + sin(a) * 2.0, 1, 1, Palette.C["gold"])
	if e.type == "boss":
		# Bone crown
		_painter.px(-9, -24, 3, 2, Palette.C["cream2"])
		_painter.px(0, -26, 3, 2, Palette.C["cream2"])
		_painter.px(8, -24, 3, 2, Palette.C["cream2"])
		_painter.px(-10, -22, 20, 2, Palette.C["cream3"])
	_painter.pop()

	# Health bar
	if e.hp < e.maxHp or e.type == "armored" or e.type == "boss":
		var w := 40.0 if e.type == "boss" else 16.0
		var pct := maxf(0.0, e.hp / e.maxHp)
		var yy := e.y - (34.0 if e.type == "boss" else 17.0)
		_painter.px(e.x - w / 2.0 - 1.0, yy, w + 2.0, 4.0, Palette.C["ink"])
		_painter.px(e.x - w / 2.0, yy + 1.0, roundf(w * pct), 2.0,
			Palette.C["red"] if e.type == "boss" else Palette.C["eye"])


# --------------------------------------------------------------------------
# Texture blitting helpers
# --------------------------------------------------------------------------

func _blit(tex: Texture2D, x: float, y: float, flip: bool, alpha: float) -> void:
	if flip:
		draw_set_transform(Vector2(roundf(x) + tex.get_width(), roundf(y)), 0.0, Vector2(-1, 1))
		draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture(tex, Vector2(roundf(x), roundf(y)), Color(1, 1, 1, alpha))


## Blit with the original's "translate + scale(2,2) + blit(-6,-10)" math.
func _blit_scaled(tex: Texture2D, cx: float, cy: float, flip: bool, scale: float, alpha: float) -> void:
	var sx := -scale if flip else scale
	var px := roundf(cx) + (6.0 * scale if flip else -6.0 * scale)
	var py := roundf(cy) - 10.0 * scale
	draw_set_transform(Vector2(px, py), 0.0, Vector2(sx, scale))
	draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
