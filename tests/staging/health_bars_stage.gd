extends Node2D
## Staging harness for Story 005: a real `WorldView` -> `LightView` ->
## `HealthBars` tree at night, so the capture shows the bars above the mask and
## the tower bar colours. Run with `-- --stage-capture=a.png,b.png`.

const WORLD_VIEW := preload("res://scripts/ui/world_view.gd")
const LIGHT_VIEW := preload("res://scripts/ui/light_view.gd")
const HEALTH_BARS := preload("res://scripts/ui/health_bars.gd")

var _capture_paths: Array[String] = []


func _ready() -> void:
	var game := _game()
	for script in [WORLD_VIEW, LIGHT_VIEW, HEALTH_BARS]:
		var view := Node2D.new()
		view.set_script(script)
		view.game = game
		add_child(view)
	# Children draw one frame after they enter the tree.
	await get_tree().process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stage-capture="):
			_capture_paths.assign(arg.trim_prefix("--stage-capture=").split(","))
	if not _capture_paths.is_empty():
		_capture_and_quit()


## Night, one damaged Lantern tower and three enemies: a damaged crawler, an
## armored runner at full health and the Widow.
func _game() -> Game:
	var game := Game.new()
	game.phase = "night"
	game.world.critters = []
	game.world.nodes = []
	game.rowan = null
	var tower := Tower.new("lantern", {"x": 120.0, "y": 200.0})
	tower.level = 2
	tower.hp = tower.maxHp * 0.55
	game.world.pads = [{"tower": tower, "x": 120.0, "y": 200.0}]
	game.enemies = []
	var crawler := Enemy.new(game, "crawler", 0, 400.0, 190.0)
	crawler.hp = crawler.maxHp * 0.3
	game.enemies.append(crawler)
	var armored := Enemy.new(game, "armored", 1, 300.0, 230.0)
	game.enemies.append(armored)
	var boss := Enemy.new(game, "boss", 2, 480.0, 210.0)
	boss.hp = boss.maxHp * 0.7
	game.enemies.append(boss)
	return game


## Writes each requested capture one second apart, then quits the run. The
## second capture zooms onto the Lantern tower, so the 40% mark is readable.
func _capture_and_quit() -> void:
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	camera.make_current()
	for i in _capture_paths.size():
		if i == 1:
			# The tower stands at simulation (120, 200), so its bar sits at
			# render (240, 308). A zoom of 5 shows 192x108 render pixels.
			camera.zoom = Vector2(5.0, 5.0)
			camera.position = Vector2(240.0 - 96.0, 320.0 - 54.0)
		for frame in 8:
			await get_tree().process_frame
		var image: Image = get_viewport().get_texture().get_image()
		var error: int = image.save_png(_capture_paths[i])
		print("stage capture %s -> %s" % [_capture_paths[i],
			"ok" if error == OK else error_string(error)])
		if i + 1 < _capture_paths.size():
			await get_tree().create_timer(1.0).timeout
	get_tree().quit()
