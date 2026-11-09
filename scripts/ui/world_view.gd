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
	# This node is not scaled; reset then scale the procedural painter so all
	# sim-unit art lands on the 2x render surface. Textures are drawn natively.
	_painter.reset_transform()
	_painter.scale(WorldLayout.RENDER_SCALE, WorldLayout.RENDER_SCALE)
	var t := game.time
	draw_texture(game.world.bg, Vector2.ZERO)

	for pad in game.world.pads:
		# Only real defenses are drawn; an empty pad is never shown in v1.4.
		if pad.tower == null:
			continue
		var near: bool = (
			not game.placing
			and game.nearNode == null
			and game.dog != null
			and Util.dist(game.dog.x, game.dog.y, pad.x, pad.y) < 27.0
			and game.menu == null
		)
		_art.draw_pad(_painter, pad.x, pad.y, t, near, false)

	var list: Array = []
	for node in game.world.nodes:
		list.append({"y": node.y, "kind": "node", "obj": node})
	list.append({"y": game.world.tent.y, "kind": "tent"})
	list.append({"y": game.world.campfire.y, "kind": "fire"})
	if game.rowan != null and game.phase != "title":
		list.append({"y": game.rowan.y, "kind": "rowan"})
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
				if game.nearNode == node and game.menu == null:
					var progress: float = game.gatherProgress if game.gatherTarget == node else 0.0
					_art.draw_gather_ring(_painter, node.x, node.y, t, progress)
				_art.draw_node(_painter, node.type, node.x, node.y, node.variant, node.charges,
					node.shake, t, game.nearNode == node)
			"tent":
				_art.draw_tent_node(_painter, game.world.tent.x, game.world.tent.y, t,
					game.upgrades["tent"])
			"fire":
				_art.draw_campfire(_painter, game.world.campfire.x, game.world.campfire.y, t,
					game.upgrades["fire"])
			"tower":
				_draw_tower(item["obj"], t)
			"critter":
				_draw_critter(item["obj"], t)
			"dog":
				_draw_dog(t)
			"rowan":
				_draw_rowan(t)
			"enemy":
				_draw_enemy(item["obj"], t)
			"pickup":
				var p = item["obj"]
				var bob := sin(t * 4.0 + p["x"]) * 1.5
				_art.draw_pickup(_painter, p["kind"], p["x"], p["y"] + bob)


func _draw_tower(tower: Tower, t: float) -> void:
	if tower.broken:
		_draw_broken_tower(tower)
		return
	if tower.type == "lantern":
		_draw_lantern(tower, t)
		return
	var frames := ArtLibrary.tower_frames(tower.type, tower.level)
	if frames.is_empty():
		# A data-driven type without a sprite sheet still has to draw.
		_draw_lantern(tower, t)
		return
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


func _draw_broken_tower(tower: Tower) -> void:
	var x := roundf(tower.x)
	var y := roundf(tower.y)
	var frames := ArtLibrary.tower_frames(tower.type, tower.level)
	if not frames.is_empty():
		var anchor: Vector2 = ArtLibrary.TOWER_ANCHORS.get(tower.type, Vector2(32, 64))
		_blit(frames[0], x - anchor.x, y - anchor.y, false, 0.32)
	# Rubble and a red warning mark.
	_painter.px(x - 6, y - 4, 12, 3, Palette.C["ink2"])
	_painter.px(x - 4, y - 7, 3, 3, Palette.C["stone3"])
	_painter.px(x + 2, y - 6, 3, 2, Palette.C["brown3"])
	_painter.px(x - 1, y - 24, 2, 6, Palette.C["red"])
	_painter.px(x - 1, y - 17, 2, 2, Palette.C["red"])


func _draw_lantern(tower: Tower, t: float) -> void:
	var x := roundf(tower.x)
	var y := roundf(tower.y)
	_painter.push()
	_painter.translate(x, y)
	_painter.alpha = 0.3
	_painter.ellipse(0, 1, 6, 2, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()
	var flick := 0.72 + 0.28 * sin(t * 8.0 + tower.x)
	# Post and cap.
	_painter.px(x - 1, y - 26, 2, 26, Palette.C["brown3"])
	_painter.px(x - 4, y - 28, 8, 2, Palette.C["stone3"])
	# Hanging lamp.
	_painter.px(x - 3, y - 36, 6, 6, Palette.C["ink"])
	_painter.px(x - 2, y - 35, 4, 4, Palette.C["gold"])
	_painter.px(x - 1, y - 34, 2, 2, Color(1.0, 0.95, 0.7, flick))
	_painter.ellipse(x, y - 33, 11, 11, Color(1.0, 0.82, 0.35, 0.10 * flick))
	# Level pips.
	for i in range(tower.level):
		_painter.px(x + 3 + i * 2, y - 20, 1, 1, Palette.C["gold2"])
	if tower.hp < tower.maxHp:
		var w := 16.0
		var pct := maxf(0.0, tower.hp / tower.maxHp)
		_painter.px(x - w / 2.0 - 1.0, y - 46.0, w + 2.0, 4.0, Palette.C["ink"])
		_painter.px(x - w / 2.0, y - 45.0, roundf(w * pct), 2.0,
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
	# The 4/6-frame sprite bobs its body in the art; do not add a second
	# code-driven lift or the feet leave the ground.
	var dx := roundf(dog.x)
	var dy := roundf(dog.y)

	_painter.push()
	_painter.translate(dx, dy)
	_painter.alpha = 0.3
	_painter.ellipse(0, 1, 7, 2, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()

	if dog.ko > 0.0:
		draw_set_transform(Vector2(dx * WorldLayout.RENDER_SCALE, (dy + 2.0) * WorldLayout.RENDER_SCALE), PI / 2.0)
		draw_texture(ArtLibrary.dog_idle, Vector2(-20, -48), Color(1, 1, 1, 0.8))
		draw_set_transform(Vector2.ZERO)
		for i in range(3):
			var a := t * 3.0 + (float(i) / 3.0) * Util.TAU
			_painter.px(dog.x + cos(a) * 8.0, dog.y - 18.0 + sin(a) * 2.0, 2, 2, Palette.C["gold"])
		return

	var y_bob := dy
	if dog.dash > 0.0:
		for i in range(1, 4):
			var a := 0.22 * (4.0 - i) * 0.5
			_blit(ArtLibrary.dog_idle, dx - dog.facing * i * 5.0 - 10.0, y_bob - 24.0, dog.facing < 0, a)

	var fi := int(floor(t * (10.0 if dog.moving else 4.0)))
	var frame := ArtLibrary.dog_frame(dog.moving, fi)
	var white := ArtLibrary.dog_frame_white(dog.moving, fi)
	_blit(frame, dx - 10.0, y_bob - 24.0, dog.facing < 0, 1.0)
	if dog.hurtFlash > 0.35:
		_blit(white, dx - 10.0, y_bob - 24.0, dog.facing < 0, 0.7)

	# Caught in the Widow's web: strands across the body until it wears off.
	if dog.slowTimer > 0.0:
		var web: Color = Palette.C["web"]
		var wobble := int(floor(t * 6.0)) % 2
		_painter.alpha = 0.85
		_painter.px(dx - 9.0, dy - 18.0 + wobble, 18, 1, web)
		_painter.px(dx - 7.0, dy - 12.0 - wobble, 14, 1, web)
		_painter.px(dx - 5.0, dy - 22.0, 1, 6, web)
		_painter.px(dx + 4.0, dy - 22.0, 1, 6, Palette.C["purple3"])
		_painter.alpha = 1.0

	if dog.weaponLevel > 0:
		var wx := -8.0 if dog.facing < 0 else 6.0
		_painter.px(dx + wx, y_bob - 7.0, 2, 2, Palette.C["gold"])
		_painter.px(dx + (-9.0 if dog.facing < 0 else 7.0), y_bob - 11.0, 1, 4,
			Palette.C["tealGlow"] if dog.weaponLevel > 1 else Palette.C["stone4"])
		_painter.px(dx + wx, y_bob - 12.0, 1, 1, Palette.C["gold2"])

	if dog.invuln > 0.0 and int(floor(t * 14.0)) % 2 == 0:
		_blit(white, dx - 10.0, y_bob - 24.0, dog.facing < 0, 0.45)


func _draw_rowan(t: float) -> void:
	var r: Rowan = game.rowan
	var px := roundf(r.x)
	var py := roundf(r.y)
	_painter.push()
	_painter.translate(px, py)
	_painter.alpha = 0.3
	_painter.ellipse(0, 1, 5, 2, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()

	var frames := ArtLibrary.rowan_frames(r.anim_state())
	if frames.is_empty():
		_draw_rowan_fallback(t, r)
		return
	# Native 2x sprite: blit on the render surface at the shared ground anchor.
	var rate := 10.0 if r.state == "walking" else 5.0
	var fi := int(floor(t * rate)) % frames.size()
	var anchor := ArtLibrary.ROWAN_ANCHOR / WorldLayout.RENDER_SCALE
	_blit(frames[fi], r.x - anchor.x, r.y - anchor.y, r.facing < 0, 1.0)
	# His current order shows as a coloured flash at the shoulder.
	var tint := _rowan_order_color(r)
	_painter.px(px + (5.0 if r.facing >= 0 else -7.0), py - 21.0, 3, 2, tint)
	if r.state == "working" and int(floor(t * 3.0)) % 2 == 0:
		_painter.px(px + 10, py - 23, 2, 1, Palette.C["gold"])


func _rowan_order_color(r: Rowan) -> Color:
	match r.order:
		"gather":
			return Palette.C["brown3"]
		"fortify":
			return Palette.C["stone3"]
		"scout":
			return Palette.C["green4"]
		"rest":
			return Palette.C["blue3"]
		_:
			return Palette.C["gold2"]


## Procedural standing-in art, used when the optional Rowan sprite is absent.
func _draw_rowan_fallback(t: float, r: Rowan) -> void:
	var px := roundf(r.x)
	var py := roundf(r.y)
	if r.state == "asleep":
		# Curled by the fire, cloak over him.
		_painter.px(px - 5, py - 5, 10, 4, Palette.C["blue4"])
		_painter.px(px - 6, py - 3, 12, 2, Palette.C["blue3"])
		_painter.px(px - 2, py - 7, 4, 3, Palette.C["cream3"])
		return
	var bob := 0.0
	if r.state == "walking":
		bob = -1.0 if int(floor(t * 8.0)) % 2 != 0 else 0.0
	elif r.state == "working":
		bob = -1.0 if int(floor(t * 5.0)) % 2 != 0 else 0.0
	var cloak: Color = Palette.C["blue4"]
	if r.order == "gather":
		cloak = Palette.C["brown3"]
	elif r.order == "fortify":
		cloak = Palette.C["stone3"]
	elif r.order == "scout":
		cloak = Palette.C["green4"]
	# Legs, cloak, head, a touch of gold at the collar.
	_painter.px(px - 2, py - 4, 1, 4, Palette.C["ink"])
	_painter.px(px + 1, py - 4, 1, 4, Palette.C["ink"])
	_painter.px(px - 4, py - 14 + bob, 8, 10, cloak)
	_painter.px(px - 3, py - 15 + bob, 6, 2, Palette.C["cream3"])
	_painter.px(px - 2, py - 18 + bob, 4, 3, Palette.C["cream"])
	_painter.px(px - 2, py - 12 + bob, 4, 1, Palette.C["gold2"])
	if r.state == "working" and int(floor(t * 3.0)) % 2 == 0:
		_painter.px(px + 5, py - 10 + bob, 2, 1, Palette.C["gold"])


func _draw_enemy(e: Enemy, t: float) -> void:
	# Sprites are already native 2x, so they draw at 1.0. The boss-only fx
	# (shadow, status marks, crown) stays visually 2x the normal size.
	var fx_scale := 2.0 if e.type == "boss" else 1.0
	var bob := int(floor(t * 8.0 + e.seed)) % 2
	var tex := ArtLibrary.spider(e.type, bob)
	var white := ArtLibrary.spider_white(e.type, bob)
	var flip := e.vx < -2.0

	# Web telegraph: a sticky patch at the landing point, shrinking as the web
	# falls. Drawn first so the spider and the dog stay readable on top of it.
	if e.web_windup > 0.0:
		var lead := 1.0 - clampf(e.web_windup / 0.6, 0.0, 1.0)
		_painter.push()
		_painter.translate(roundf(e.web_x), roundf(e.web_y))
		_painter.alpha = 0.25 + 0.3 * lead
		_painter.ellipse(0, 0, 26.0 - 10.0 * lead, 9.0 - 4.0 * lead, Palette.C["purple3"])
		_painter.alpha = 1.0
		_painter.pop()

	# An enraged Widow sits in a pulsing bruise of light.
	if e.enraged:
		_painter.push()
		_painter.translate(roundf(e.x), roundf(e.y))
		_painter.alpha = 0.22 + 0.16 * sin(t * 9.0)
		_painter.ellipse(0, 1, 22.0, 8.0, Palette.C["purple3"])
		_painter.alpha = 1.0
		_painter.pop()

	# Ground shadow (unscaled, same as the original).
	_painter.push()
	_painter.translate(roundf(e.x), roundf(e.y))
	_painter.alpha = 0.3
	_painter.ellipse(0, 1, 7.0 * fx_scale, 2.5 * fx_scale, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()

	var alpha := 0.8 if e.stun > 0.0 else 1.0
	_blit_scaled(tex, e.x, e.y, flip, 1.0, alpha)
	if e.flash > 0.05:
		_blit_scaled(white, e.x, e.y, flip, 1.0, 0.75)

	_painter.push()
	_painter.translate(roundf(e.x), roundf(e.y))
	if fx_scale > 1.0:
		_painter.scale(fx_scale, fx_scale)
	if e.slowTimer > 0.0:
		_painter.px(-5.0 * fx_scale, -9.0 * fx_scale, 2, 1, Palette.C["blue4"])
		_painter.px(3.0 * fx_scale, -6.0 * fx_scale, 1, 1, Palette.C["blue4"])
	if e.burnTimer > 0.0:
		_painter.px(-2.0 * fx_scale, -10.0 * fx_scale, 1, 1, Palette.C["ember"])
		_painter.px(3.0 * fx_scale, -11.0 * fx_scale, 1, 1, Palette.C["orange"])
	if e.stun > 0.0:
		for i in range(3):
			var a := t * 8.0 + (float(i) / 3.0) * Util.TAU
			_painter.px(cos(a) * 8.0 * fx_scale, -13.0 * fx_scale + sin(a) * 2.0, 1, 1, Palette.C["gold"])
	_painter.pop()

	if e.type == "boss":
		# Crown offsets are already in boss sim units, so draw after the fx
		# scale; the base painter still maps sim units to the 2x surface.
		_painter.push()
		_painter.translate(roundf(e.x), roundf(e.y))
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
	# Simulation coords in; native texture pixels out.
	var px := roundf(x * WorldLayout.RENDER_SCALE)
	var py := roundf(y * WorldLayout.RENDER_SCALE)
	if flip:
		draw_set_transform(Vector2(px + tex.get_width(), py), 0.0, Vector2(-1, 1))
		draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture(tex, Vector2(px, py), Color(1, 1, 1, alpha))


## Bottom-centered blit. Textures are native 2x, so the sprite spans the same
## simulation footprint the original 1x sprite did.
func _blit_scaled(tex: Texture2D, cx: float, cy: float, flip: bool, scale: float, alpha: float) -> void:
	var w := tex.get_width() * scale
	var h := tex.get_height() * scale
	var left := roundf(cx * WorldLayout.RENDER_SCALE) - w / 2.0
	var top := roundf(cy * WorldLayout.RENDER_SCALE) - h
	var sx := -scale if flip else scale
	if flip:
		left += w
	draw_set_transform(Vector2(left, top), 0.0, Vector2(sx, scale))
	draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
