class_name LightView
extends Node2D
## Night lighting: a darkness mask with soft holes, warm fire glows, and the
## eyes watching from the treeline. Equivalent to Game.drawLighting().

var game: Game

var _light_map: LightMap
var _painter: CanvasPainter


func _ready() -> void:
	# The mask is low resolution and deliberately upscaled smoothly.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# Draw in 480x270 simulation coords; the node doubles them.
	scale = Vector2(WorldLayout.RENDER_SCALE, WorldLayout.RENDER_SCALE)
	_light_map = LightMap.new()
	_painter = CanvasPainter.new(self)


func _draw() -> void:
	if game == null:
		return
	var dark := game.darkness()
	if dark <= 0.01:
		return
	var t := game.time

	var holes: Array = []
	var fire: Vector2 = game.world.campfire
	holes.append([fire.x, fire.y - 4.0, 92.0 + game.upgrades["fire"] * 16.0, 0.98])
	holes.append([game.world.tent.x, game.world.tent.y - 14.0, 42.0, 0.8])
	# At the title he is drawn above the mask; in defeat nothing warm survives.
	var dog_lit: bool = game.dog != null and not game.phase in ["title", "gameover"]
	if dog_lit:
		# Art bible D1: standing, he is revealed as strongly as the fire is. Downed,
		# his light goes small and dim, and that darkness is the signal.
		var down: bool = game.dog.ko > 0.0
		holes.append([game.dog.x, game.dog.y - 6.0, 18.0 if down else 54.0, 0.72 if down else 0.98])
	for e in game.enemies:
		if e.dead:
			continue
		if e.type == "boss":
			var entrance := widow_entrance(t - e.bornAt)
			holes.append([e.x, e.y - 10.0, 34.0 + 44.0 * entrance, 0.55 + 0.4 * entrance])
		else:
			holes.append([e.x, e.y - 5.0, 17.0, 0.42])
	for pad in game.world.pads:
		if pad.tower == null:
			continue
		if pad.tower.type == "brazier":
			holes.append([pad.tower.x, pad.tower.y - 16.0, 46.0, 0.85])
		else:
			holes.append([pad.tower.x, pad.tower.y - 8.0, 20.0, 0.5])
	for node in game.world.nodes:
		if node.type == "herbs" and node.charges > 0:
			holes.append([node.x, node.y - 6.0, 14.0, 0.45])

	_light_map.build(dark, holes)
	draw_texture_rect(_light_map.texture(), Rect2(0, 0, 480, 270), false)

	# Warm additive-style glow (source-over here, which reads the same on the
	# near-black night scene).
	var flicker := 0.85 + sin(t * 7.0) * 0.08 + sin(t * 13.0) * 0.04
	_draw_glow(fire.x, fire.y - 5.0, (80.0 + game.upgrades["fire"] * 12.0) * flicker,
		Color(1.0, 0.549, 0.235, 0.16))
	_draw_glow(game.world.tent.x + 24.0, game.world.tent.y - 15.0, 26.0,
		Color(1.0, 0.667, 0.314, 0.12))
	if dog_lit and game.dog.ko <= 0.0:
		_draw_glow(game.dog.x, game.dog.y - 8.0, 34.0, Color(Palette.C["ember"], 0.12))
	for pad in game.world.pads:
		if pad.tower != null and pad.tower.type == "brazier":
			_draw_glow(pad.tower.x, pad.tower.y - 16.0, 34.0 * flicker,
				Color(1.0, 0.549, 0.235, 0.15))

	# Eyes watching from the treeline.
	if game.phase == "night" or game.phase == "dusk" or game.phase == "title":
		var rng := Rng32.new(99)
		for i in range(7):
			var x := 26.0 + rng.next_float() * 428.0
			var y := 24.0 + rng.next_float() * 24.0 + (200.0 if rng.next_float() < 0.5 else 0.0)
			var blink := (sin(t * 2.0 + i * 2.3) + 1.0) / 2.0
			if blink < 0.25:
				continue
			_painter.alpha = 0.5 + blink * 0.4
			_painter.px(x, y, 2, 1, Palette.C["eye"])
			_painter.px(x + 4.0, y, 2, 1, Palette.C["eye"])
			_painter.alpha = 1.0


## How strongly the Widow's arrival is staged, 0 to 1, from seconds since she
## appeared: the dark lifts off her, holds, then closes back in.
static func widow_entrance(age: float) -> float:
	if age < 0.0 or age > 3.4:
		return 0.0
	return minf(1.0, minf(age / 0.5, (3.4 - age) / 0.9))


func _draw_glow(cx: float, cy: float, radius: float, color: Color) -> void:
	draw_texture_rect(ArtLibrary.glow(),
		Rect2(cx - radius, cy - radius, radius * 2.0, radius * 2.0), false, color)
