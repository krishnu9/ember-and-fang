class_name WorldView
extends Node2D
## Draws the shaken world layer: background, pads and y-sorted actors.
## Mirrors renderWorld() from game.js.

## R8 draw rank, low to high. A lower rank draws first at the same `y`.
const RANK_PICKUP := 0
const RANK_NODE := 1
const RANK_PROP := 2
const RANK_CRITTER := 3
const RANK_TENT := 4
const RANK_TOWER := 5
const RANK_FIRE := 6
const RANK_ROWAN := 7
const RANK_ENEMY := 8
const RANK_DOG := 9

const RANK_BY_KIND := {
	"pickup": RANK_PICKUP,
	"node": RANK_NODE,
	"prop": RANK_PROP,
	"critter": RANK_CRITTER,
	"tent": RANK_TENT,
	"tower": RANK_TOWER,
	"fire": RANK_FIRE,
	"rowan": RANK_ROWAN,
	"enemy": RANK_ENEMY,
	"dog": RANK_DOG,
}


## One item in the y-sorted pass (ADR-0001). It carries no kind string: the
## rank is resolved when the entry is built. `obj` is untyped draw data (a
## Node or a pickup Dictionary) and `depth_before` never reads it.
class DepthEntry:
	var y: float
	var rank: int
	var x: float
	var id: int
	var obj = null

	func _init(p_y: float, p_rank: int, p_x: float, p_id: int) -> void:
		y = p_y
		rank = p_rank
		x = p_x
		id = p_id


## Total order for the depth pass: `y`, then `rank`, then `x`, then `id`.
## Every step is a strict `<`, so two distinct entries never compare equal.
## `sort_custom` is not stable, so the order must not rely on it.
## Example: `entries.sort_custom(Callable(WorldView, "depth_before"))`.
static func depth_before(a: DepthEntry, b: DepthEntry) -> bool:
	if a.y != b.y:
		return a.y < b.y
	if a.rank != b.rank:
		return a.rank < b.rank
	if a.x != b.x:
		return a.x < b.x
	return a.id < b.id


## The reserved scratch size. The buffer grows only past this count (R19).
const BUFFER_CAPACITY := 128

## Live entries in the last `build_entries` call that exceeded the buffer.
## Zero when the last call fitted. Tests read this instead of the warning.
static var buffer_overflows: int = 0

## The scratch capacity after the last `build_entries` call. It starts at
## `BUFFER_CAPACITY` and doubles when the entry count exceeds it.
static var buffer_capacity: int = BUFFER_CAPACITY


## Fills `scratch` with every live entry for one frame. Each kind takes its id
## from R9: nodes, towers, critters and props use their registry index,
## pickups use `Game.alloc_pickup_uid()`, enemies use `Enemy.uid`, and tent,
## fire, rowan and dog use `-1` to `-4`. The list is cleared first and never
## truncates: above `BUFFER_CAPACITY` it grows to the next power of two.
## Static so a unit test drives it without a node tree.
static func build_entries(game: Game, scratch: Array[DepthEntry]) -> void:
	scratch.clear()
	buffer_overflows = 0
	for i in game.world.nodes.size():
		var node_entry := DepthEntry.new(game.world.nodes[i].y, RANK_NODE,
			game.world.nodes[i].x, i)
		node_entry.obj = game.world.nodes[i]
		scratch.append(node_entry)
	scratch.append(DepthEntry.new(game.world.tent.y, RANK_TENT,
		game.world.tent.x, -1))
	scratch.append(DepthEntry.new(game.world.campfire.y, RANK_FIRE,
		game.world.campfire.x, -2))
	if game.rowan != null and game.phase != "title":
		scratch.append(DepthEntry.new(game.rowan.y, RANK_ROWAN, game.rowan.x, -3))
	for i in game.world.pads.size():
		var pad = game.world.pads[i]
		if pad.tower != null:
			var tower_entry := DepthEntry.new(pad.tower.y, RANK_TOWER,
				pad.tower.x, i)
			tower_entry.obj = pad.tower
			scratch.append(tower_entry)
	for i in game.world.critters.size():
		var c = game.world.critters[i]
		if c.alive:
			var critter_entry := DepthEntry.new(c.y, RANK_CRITTER, c.x, i)
			critter_entry.obj = c
			scratch.append(critter_entry)
	if game.phase != "title":
		scratch.append(DepthEntry.new(game.dog.y, RANK_DOG, game.dog.x, -4))
	for e in game.enemies:
		if not e.dead:
			var enemy_entry := DepthEntry.new(e.y, RANK_ENEMY, e.x, e.uid)
			enemy_entry.obj = e
			scratch.append(enemy_entry)
	for p in game.pickups:
		var pickup_entry := DepthEntry.new(p["y"], RANK_PICKUP, p["x"], p["uid"])
		pickup_entry.obj = p
		scratch.append(pickup_entry)
	# Above the reserved size, grow to the next power of two. A truncation
	# would drop live enemies, so every entry is always kept.
	if scratch.size() > buffer_capacity:
		buffer_overflows = scratch.size()
		while buffer_capacity < buffer_overflows:
			buffer_capacity *= 2
		scratch.resize(buffer_capacity)
		scratch.resize(buffer_overflows)
		push_warning("WorldView: %d entries exceed the %d-slot buffer; grew to %d"
			% [buffer_overflows, BUFFER_CAPACITY, buffer_capacity])


var game: Game

var _art: ArtBuilder
var _painter: CanvasPainter
var _blitter: Blitter
var _scratch: Array[DepthEntry] = []


## Draws textures for the view. A test swaps in a recorder so the call order
## and the transform stack can be read from outside.
class Blitter:
	var ci: CanvasItem

	func _init(canvas_item: CanvasItem) -> void:
		ci = canvas_item

	## Draws `tex` with its top-left at `at`, in render pixels.
	func textured(tex: Texture2D, at: Vector2) -> void:
		if ci != null:
			ci.draw_texture(tex, at)

	## Draws `tex` with its final left and top in render pixels. A flip mirrors
	## about `left + tex.get_width()`.
	func blitted(tex: Texture2D, left: float, top: float, flip: bool, alpha: float) -> void:
		if ci == null:
			return
		if flip:
			ci.draw_set_transform(Vector2(left + tex.get_width(), top), 0.0, Vector2(-1, 1))
			ci.draw_texture(tex, Vector2.ZERO, Color(1, 1, 1, alpha))
			ci.draw_set_transform(Vector2.ZERO)
		else:
			ci.draw_texture(tex, Vector2(left, top), Color(1, 1, 1, alpha))


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = ArtLibrary.art
	_painter = CanvasPainter.new(self)
	_blitter = Blitter.new(self)
	# Reserve the scratch buffer once. `draw_frame` reuses it every frame and
	# never allocates a new list.
	_scratch.resize(BUFFER_CAPACITY)
	_scratch.clear()


## Replaces the painter and blitter so a test reads the call log. `art` is
## `ArtLibrary.art`; a node outside the tree has no `_ready()` call.
func use_seams(painter_: CanvasPainter, blitter_: Blitter, art_: ArtBuilder) -> void:
	_painter = painter_
	_blitter = blitter_
	_art = art_


func _draw() -> void:
	if game == null:
		return
	draw_frame()


## Paints one frame in three passes: the background, the pad footprints, then
## the sorted objects.
func draw_frame() -> void:
	if game == null:
		return
	# This node is not scaled; reset then scale the procedural painter so all
	# sim-unit art lands on the 2x render surface. Textures are drawn natively.
	_painter.reset_transform()
	_painter.scale(WorldLayout.RENDER_SCALE, WorldLayout.RENDER_SCALE)
	var t := game.time
	_blitter.textured(game.world.bg, Vector2.ZERO)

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

	# Entries sort on the ADR-0001 total order; `obj` is draw data the
	# comparator never reads. The scratch buffer is reused every frame.
	build_entries(game, _scratch)
	_scratch.sort_custom(Callable(WorldView, "depth_before"))
	_draw_cast_shadows()

	for entry in _scratch:
		match entry.rank:
			RANK_NODE:
				var node = entry.obj
				if game.nearNode == node and game.menu == null:
					var progress: float = game.gatherProgress if game.gatherTarget == node else 0.0
					_art.draw_gather_ring(_painter, node.x, node.y, t, progress)
				var sprite := ArtLibrary.node_sprite(node.type, node.variant, node.charges)
				if sprite != null:
					var sway := roundf(sin(node.shake * 70.0) * 2.0) if node.shake > 0.0 else 0.0
					_blit_at(sprite, node.x + sway, node.y,
						ArtLibrary.anchor_of(ArtLibrary.NODE_PROPS[node.type]), false, 1.0)
				_art.draw_node(_painter, node.type, node.x, node.y, node.variant, node.charges,
					node.shake, t, game.nearNode == node)
			RANK_TENT:
				_art.draw_tent_node(_painter, game.world.tent.x, game.world.tent.y, t,
					game.upgrades["tent"])
			RANK_FIRE:
				_art.draw_campfire(_painter, game.world.campfire.x, game.world.campfire.y, t,
					game.upgrades["fire"])
			RANK_TOWER:
				_draw_tower(entry.obj, t)
			RANK_CRITTER:
				_draw_critter(entry.obj, t)
			RANK_DOG:
				_draw_dog(t)
			RANK_ROWAN:
				_draw_rowan(t)
			RANK_ENEMY:
				_draw_enemy(entry.obj, t)
			RANK_PICKUP:
				var p = entry.obj
				var bob := sin(t * 4.0 + p["x"]) * 1.5
				_art.draw_pickup(_painter, p["kind"], p["x"], p["y"] + bob)


## Low-sun shadows at the golden hour, dusk and dawn, laid under every object.
func _draw_cast_shadows() -> void:
	var reach := AtmosphereView.shadow_reach(game.phase, AtmosphereView.progress_of(game))
	if absf(reach) < 1.0:
		return
	_painter.push()
	_painter.alpha = 0.4
	for entry in _scratch:
		var size: float = SHADOW_SIZE.get(entry.rank, 0.0)
		if entry.rank == RANK_NODE and (entry.obj.charges <= 0 or entry.obj.type != "wood"):
			size = 0.35
		if size > 0.0:
			_painter.ellipse(entry.x + reach * size, entry.y, absf(reach) * size + 4.0,
				3.0 + 2.0 * size, Palette.C["purple0"])
	_painter.pop()


## Cast-shadow length per rank, as a share of the full reach.
const SHADOW_SIZE := {
	RANK_NODE: 1.0, RANK_TENT: 1.3, RANK_TOWER: 1.1, RANK_ROWAN: 0.6,
	RANK_DOG: 0.45, RANK_CRITTER: 0.25, RANK_ENEMY: 0.35,
}


## Which of a spider's two frames shows at time `t`.
static func enemy_frame(e: Enemy, t: float) -> int:
	return int(floor(t * 8.0 + e.seed)) % 2


## True when a spider is drawn facing left.
static func enemy_flip(e: Enemy) -> bool:
	return e.vx < -2.0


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
	var anchor := ArtLibrary.anchor_of("tower_" + tower.type)
	_blit_at(frames[fi], tower.x, tower.y, anchor, false, 1.0)
	if tower.flash > 0.0:
		var top := tower.y - float(anchor.y) / WorldLayout.RENDER_SCALE + 10.0
		_painter.px(tower.x + 4.0, top, 3, 1, Palette.C["ember"])
		_painter.px(tower.x + 6.0, top - 1.0, 1, 3, Palette.C["ember"])


func _draw_broken_tower(tower: Tower) -> void:
	var x := roundf(tower.x)
	var y := roundf(tower.y)
	var frames := ArtLibrary.tower_frames(tower.type, tower.level)
	if not frames.is_empty():
		_blit_at(frames[0], tower.x, tower.y,
			ArtLibrary.anchor_of("tower_" + tower.type), false, 0.32)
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


func _draw_critter(c, t: float) -> void:
	var hop := absf(sin(t * 3.0 + c.seed)) > 0.65
	var lift := 2.0 if hop else 0.0
	_painter.push()
	_painter.translate(roundf(c.x), roundf(c.y) - lift)
	_painter.alpha = 0.22
	_painter.ellipse(0, 2, 5, 2, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()
	var anchor := ArtLibrary.anchor_of("rabbit")
	_blit_at(ArtLibrary.rabbit, c.x, c.y - lift, anchor, c.vx < 0.0, 1.0)
	if c.hurtFlash > 0.0:
		_blit_at(ArtLibrary.rabbit_white, c.x, c.y - lift, anchor, c.vx < 0.0, 0.7)


func _draw_dog(t: float) -> void:
	var dog = game.dog
	# The sprite bobs its body in the art; do not add a second code-driven lift
	# or the feet leave the ground.
	var dx := roundf(dog.x)
	var dy := roundf(dog.y)

	_painter.push()
	_painter.translate(dx, dy)
	_painter.alpha = 0.3
	_painter.ellipse(0, 1, 7, 2, Palette.C["black"])
	_painter.alpha = 1.0
	_painter.pop()

	var state: String = dog.anim_state()
	var fi: int = dog.anim_frame()
	var anchor := ArtLibrary.anchor_of("dog")

	# Downed: the ko sequence lies on the ground, upright in the cell, at a
	# lower alpha. No rotation, no flash, no dash trail.
	if state == "ko":
		_blit_at(ArtLibrary.dog_frame("ko", fi), dog.x, dog.y, anchor,
			dog.facing < 0, 0.8)
		for i in range(3):
			var a := t * 3.0 + (float(i) / 3.0) * Util.TAU
			_painter.px(dog.x + cos(a) * 8.0, dog.y - 18.0 + sin(a) * 2.0, 2, 2, Palette.C["gold"])
		return

	var y_bob := dy
	if dog.dash > 0.0:
		for i in range(1, 4):
			var a := 0.22 * (4.0 - i) * 0.5
			_blit_at(ArtLibrary.dog_frame(state, fi), dog.x - dog.facing * i * 5.0,
				dog.y, anchor, dog.facing < 0, a)

	var frame := ArtLibrary.dog_frame(state, fi)
	var white := ArtLibrary.dog_frame_white(state, fi)
	_blit_at(frame, dog.x, dog.y, anchor, dog.facing < 0, 1.0)
	if dog.hurtFlash > 0.35:
		_blit_at(white, dog.x, dog.y, anchor, dog.facing < 0, 0.7)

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

	# The tier pip is a fixed blade beside the body. It is only drawn on the
	# locomotion poses; every action and KO frame carries its own sword art.
	if dog.weaponLevel > 0 and (state == "idle" or state == "run"):
		var wx := -8.0 if dog.facing < 0 else 6.0
		_painter.px(dx + wx, y_bob - 7.0, 2, 2, Palette.C["gold"])
		_painter.px(dx + (-9.0 if dog.facing < 0 else 7.0), y_bob - 11.0, 1, 4,
			Palette.C["tealGlow"] if dog.weaponLevel > 1 else Palette.C["stone4"])
		_painter.px(dx + wx, y_bob - 12.0, 1, 1, Palette.C["gold2"])

	if dog.invuln > 0.0 and int(floor(t * 14.0)) % 2 == 0:
		_blit_at(white, dog.x, dog.y, anchor, dog.facing < 0, 0.45)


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
	_blit_at(frames[fi], r.x, r.y, ArtLibrary.anchor_of("rowan"), r.facing < 0, 1.0)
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
	var bob := enemy_frame(e, t)
	var tex := ArtLibrary.spider(e.type, bob)
	var white := ArtLibrary.spider_white(e.type, bob)
	var flip := enemy_flip(e)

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
	var anchor := ArtLibrary.anchor_of(e.type)
	_blit_at(tex, e.x, e.y, anchor, flip, alpha)
	if e.flash > 0.05:
		_blit_at(white, e.x, e.y, anchor, flip, 0.75)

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


# --------------------------------------------------------------------------
# Texture blitting helper
# --------------------------------------------------------------------------

## Draws `tex` with `anchor` pixels of it above and left of the ground point
## `(x, y)`, both in simulation units. `cx` and `cy` are rounded once (R14a) and
## the integer anchor is subtracted after. Flip mirrors about the anchor.
func _blit_at(tex: Texture2D, x: float, y: float, anchor: Vector2i, flip: bool,
		alpha: float) -> void:
	var cx := roundf(x * WorldLayout.RENDER_SCALE)
	var cy := roundf(y * WorldLayout.RENDER_SCALE)
	var w := tex.get_width()
	var left := cx + anchor.x - w if flip else cx - anchor.x
	_blitter.blitted(tex, left, cy - anchor.y, flip, alpha)
