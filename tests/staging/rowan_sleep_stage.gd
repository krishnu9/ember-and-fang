extends Node2D
## Staging harness for Sir Rowan's three night sleep states. It builds a real
## 960x540 SubViewport: the camp at night (`WorldView`), the three Rowan poses,
## then the night mask (`LightView`). Labels draw after the mask so they stay
## readable. Capture with `-- --stage-capture=/absolute/path.png`.
##
## The state derivation is `Rowan.sleep_state(ratio, stir_ratio)`:
## r > 0.5 asleep, 0 < r <= 0.5 stirring, r <= 0 roused.

const WORLD_VIEW := preload("res://scripts/ui/world_view.gd")
const LIGHT_VIEW := preload("res://scripts/ui/light_view.gd")

const VIEW_W := 960
const VIEW_H := 540
## Deterministic clock: the stirring frame is picked from this value.
const STAGE_TIME := 3.0
const STIR_FPS := 5.0
const POSE_Y := 205.0
const POSE_XS := [186.0, 246.0, 306.0]
const POSE_STATES := ["asleep", "stirring", "idle"]
const POSE_LABELS := ["ASLEEP", "STIRRING", "ROUSED"]
const POSE_RATIOS := ["R > 0.5", "0 < R <= 0.5", "R <= 0"]

var _capture_path: String = ""


## The three poses. `asleep` uses its only frame; `stirring` picks a real frame
## from the clock at draw time; `roused` uses the standing idle pose, which is
## what the tent-loss moment shows.
class PoseCanvas:
	extends Node2D
	var time: float = 3.0
	var stir_fps: float = 5.0
	var pose_y: float = 198.0
	var xs: Array = []
	var states: Array = []

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var anchor := ArtLibrary.anchor_of("rowan")
		for i in xs.size():
			var frames := ArtLibrary.rowan_frames(states[i])
			if frames.is_empty():
				continue
			var fi := 0
			if states[i] == "stirring":
				fi = int(floor(time * stir_fps)) % frames.size()
			var tex: Texture2D = frames[fi]
			var cx := roundf(float(xs[i]) * 2.0)
			var cy := roundf(pose_y * 2.0)
			# A local warm pocket in the stage only, so each silhouette reads
			# through the night mask.
			draw_texture_rect(ArtLibrary.glow(),
				Rect2(cx - 60.0, cy - 88.0, 120.0, 120.0), false,
				Color(1.0, 0.72, 0.42, 0.42))
			draw_texture(tex, Vector2(cx - anchor.x, cy - anchor.y))


## Labels draw after the light mask so they are not dimmed.
class LabelCanvas:
	extends Node2D
	var xs: Array = []
	var labels: Array = []
	var ratios: Array = []
	var pose_y: float = 198.0
	var width: float = 960.0

	func _draw() -> void:
		BitmapFont.draw_text_shadow(self, "SIR ROWAN - NIGHT SLEEP STATES",
			width / 2.0, 16.0, Color("f7c879"), {"scale": 2, "align": "center"})
		for i in xs.size():
			var cx := roundf(float(xs[i]) * 2.0)
			var y := roundf(pose_y * 2.0) + 20.0
			BitmapFont.draw_text_shadow(self, labels[i], cx, y, Color("f2e8cc"),
				{"scale": 2, "align": "center"})
			BitmapFont.draw_text_shadow(self, ratios[i], cx, y + 22.0,
				Color("aab0cf"), {"scale": 1, "align": "center"})


func _ready() -> void:
	var game := _game()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(VIEW_W, VIEW_H)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.transparent_bg = false
	add_child(viewport)

	var world := Node2D.new()
	world.set_script(WORLD_VIEW)
	world.game = game
	viewport.add_child(world)

	var poses := PoseCanvas.new()
	poses.time = STAGE_TIME
	poses.stir_fps = STIR_FPS
	poses.pose_y = POSE_Y
	poses.xs = POSE_XS
	poses.states = POSE_STATES
	viewport.add_child(poses)

	var light := Node2D.new()
	light.set_script(LIGHT_VIEW)
	light.game = game
	viewport.add_child(light)

	var labels := LabelCanvas.new()
	labels.xs = POSE_XS
	labels.labels = POSE_LABELS
	labels.ratios = POSE_RATIOS
	labels.pose_y = POSE_Y
	labels.width = VIEW_W
	viewport.add_child(labels)

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage-capture="):
			_capture_path = arg.trim_prefix("--stage-capture=")
	if not _capture_path.is_empty():
		_capture_and_quit(viewport)


## Night camp. `rowan` is null so `WorldView` never draws the real Rowan a second
## time; the stage draws the three poses itself.
func _game() -> Game:
	var game := Game.new()
	game.phase = "night"
	game.time = STAGE_TIME
	game.rowan = null
	return game


func _capture_and_quit(viewport: SubViewport) -> void:
	for frame in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	var error: int = image.save_png(_capture_path)
	print("stage capture %s (%dx%d) -> %s" % [_capture_path,
		image.get_width(), image.get_height(),
		"ok" if error == OK else error_string(error)])
	get_tree().quit()
