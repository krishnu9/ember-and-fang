extends RefCounted
## Story 003 self-check: `WorldView.draw_frame` paints the background, then the
## pad footprints, then the sorted objects, and the transform stack balances.


## Records the painter's transform stack and every procedural call it makes.
class RecordingPainter extends CanvasPainter:
	var log: Array = []
	var scale_values: Array[Vector2] = []
	var depth: int = 0
	var max_depth: int = 0
	var went_negative: bool = false

	func push() -> void:
		super.push()
		depth += 1
		max_depth = maxi(max_depth, depth)
		log.append("push")

	func pop() -> void:
		super.pop()
		depth -= 1
		if depth < 0:
			went_negative = true
		log.append("pop")

	func reset_transform() -> void:
		super.reset_transform()
		log.append("reset_transform")

	func scale(x: float, y: float) -> void:
		super.scale(x, y)
		scale_values.append(Vector2(x, y))
		log.append("scale")

	func px(x: float, y: float, w: float = 1.0, h: float = 1.0,
		color: Color = Color.WHITE) -> void:
		log.append("px")


## Records every texture the view blits. It never calls the super methods, so a
## null canvas item is safe.
class RecordingBlitter extends "res://scripts/ui/world_view.gd".Blitter:
	var kinds: Array = []
	var lefts: Array = []

	func textured(tex: Texture2D, at: Vector2) -> void:
		kinds.append("textured")

	func blitted(tex: Texture2D, left: float, top: float, flip: bool,
		alpha: float) -> void:
		kinds.append("blit")
		lefts.append(left)


## Counts pad footprints without drawing them.
class RecordingArt extends ArtBuilder:
	var pad_calls: int = 0

	func draw_pad(_s: CanvasPainter, _x: float, _y: float, _t: float,
		_near: bool = false, _empty: bool = true) -> void:
		pad_calls += 1


static func run(check: Callable) -> void:
	_ac8_sibling_order(check)
	_ac3_pass_order(check)
	_ac3_painter_scale(check)
	_ac15_push_pop_balance(check)
	_ac15_null_game(check)


## AC-8: the scene tree draws `HealthBars` after `LightView` and before `FxView`,
## so the night mask never covers a bar. The instance never enters the tree.
static func _ac8_sibling_order(check: Callable) -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	# A missing node reports `-1` rather than aborting the whole suite.
	var light := _index_of(main, "LightView")
	var bars := _index_of(main, "HealthBars")
	var fx := _index_of(main, "FxView")
	check.call(bars > light and bars < fx,
		"HealthBars sits between LightView and FxView: got %d/%d/%d" % [light, bars, fx])
	main.free()


static func _index_of(node: Node, name: String) -> int:
	var child := node.get_node_or_null(name)
	return child.get_index() if child != null else -1


## A day frame with three drawable entries at `y` 190, 200 and 210, the
## geometry of `fixture_depth`. The prop rank has no draw case, so a critter
## stands in for it; both blit once.
static func _game() -> Game:
	var game := Game.new()
	game.time = 0.0
	game.phase = "day"
	game.world.nodes = []
	game.world.pads = []
	game.world.critters = []
	game.enemies = []
	game.pickups = []
	# A fresh Game places Sir Rowan in the camp; his entry would blit first.
	game.rowan = null
	game.dog.x = 240.0
	game.dog.y = 200.0
	game.dog.ko = 0.0
	# A fresh dog can carry spawn invulnerability, which adds a white overlay.
	game.dog.invuln = 0.0
	game.dog.hurtFlash = 0.0
	game.dog.dash = 0.0
	game.world.critters.append(GameWorld.Critter.new(100.0, 190.0, 1.0))
	game.world.critters.append(GameWorld.Critter.new(320.0, 210.0, 2.0))
	return game


## Builds a view outside the tree, runs one frame and frees it.
static func _run(game: Game, art: ArtBuilder = null) -> Dictionary:
	var view := WorldView.new()
	var painter := RecordingPainter.new(null)
	var blitter := RecordingBlitter.new(null)
	view.use_seams(painter, blitter, art if art != null else ArtLibrary.art)
	view.game = game
	view.draw_frame()
	view.free()
	return {"painter": painter, "blitter": blitter}


## The blit lefts with each repeated value dropped. A second texture at the same
## position - a white flash overlay - is part of its owner's entry, not a new one.
static func _runs(lefts: Array) -> Array:
	var out: Array = []
	for left in lefts:
		if out.is_empty() or out[out.size() - 1] != left:
			out.append(left)
	return out


## AC-3: the background comes first, then any pad footprint, then one blit per
## sorted entry. A pass with no items logs no call.
static func _ac3_pass_order(check: Callable) -> void:
	var run := _run(_game())
	var painter: RecordingPainter = run["painter"]
	var blitter: RecordingBlitter = run["blitter"]

	check.call(not blitter.kinds.is_empty() and blitter.kinds[0] == "textured",
		"the background is the first texture call")
	check.call(painter.log.size() >= 2 and painter.log[0] == "reset_transform"
		and painter.log[1] == "scale",
		"the background precedes the first procedural call")
	var rs := WorldLayout.RENDER_SCALE
	# The recorded left is the final left, so the anchor subtracts here too.
	var rabbit_anchor := ArtLibrary.anchor_of("rabbit")
	var dog_anchor := ArtLibrary.anchor_of("dog")
	var expected := [
		roundf(100.0 * rs) - rabbit_anchor.x,
		roundf(240.0 * rs) - dog_anchor.x,
		roundf(320.0 * rs) - rabbit_anchor.x,
	]
	check.call(_runs(blitter.lefts) == expected,
		"three blits follow in depth_before order: got %s want %s"
			% [_runs(blitter.lefts), expected])

	var empty := _run(_game())
	var one_empty_pad := _game()
	one_empty_pad.world.pads = [{"tower": null, "x": 100.0, "y": 195.0}]
	var padded := _run(one_empty_pad)
	check.call(padded["painter"].log == empty["painter"].log
		and padded["blitter"].kinds == empty["blitter"].kinds,
		"an empty pad logs no call")

	var art := RecordingArt.new()
	var two_pads := _game()
	var tower := Tower.new("lantern", {"x": 100.0, "y": 195.0})
	two_pads.world.pads = [
		{"tower": tower, "x": 100.0, "y": 195.0},
		{"tower": null, "x": 140.0, "y": 195.0},
	]
	_run(two_pads, art)
	check.call(art.pad_calls == 1, "one pad footprint per tower pad")


## AC-3: the painter's first procedural call carries `RENDER_SCALE`.
static func _ac3_painter_scale(check: Callable) -> void:
	var run := _run(_game())
	var painter: RecordingPainter = run["painter"]
	var want := Vector2(WorldLayout.RENDER_SCALE, WorldLayout.RENDER_SCALE)
	check.call(not painter.scale_values.is_empty() and painter.scale_values[0] == want,
		"the first procedural call has scale RENDER_SCALE")


## AC-15: the stack ends at depth 0, never goes negative and alpha is 1.0.
static func _ac15_push_pop_balance(check: Callable) -> void:
	_assert_balanced(check, _run(_game())["painter"], "depth fixture")
	var ko := _game()
	ko.dog.ko = 4.0
	_assert_balanced(check, _run(ko)["painter"], "KO dog")


static func _assert_balanced(check: Callable, painter: RecordingPainter, label: String) -> void:
	check.call(painter.depth == 0, "%s: the stack ends at depth 0" % label)
	check.call(not painter.went_negative, "%s: the depth never goes negative" % label)
	check.call(is_equal_approx(painter.alpha, 1.0), "%s: alpha ends at 1.0" % label)


## AC-15: a null game returns before any transform work.
static func _ac15_null_game(check: Callable) -> void:
	var view := WorldView.new()
	var painter := RecordingPainter.new(null)
	view.use_seams(painter, RecordingBlitter.new(null), ArtLibrary.art)
	view.game = null
	view.draw_frame()
	check.call(painter.depth == 0 and painter.log.is_empty(),
		"a null game logs no call and leaves depth 0")
	view.free()
