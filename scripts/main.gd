extends Node2D
## Boot + frame driver. Owns the Game state and the draw layers.

@onready var world_view: WorldView = $WorldView
@onready var light_view: LightView = $LightView
@onready var atmosphere_view: AtmosphereView = $AtmosphereView
@onready var health_bars: HealthBars = $HealthBars
@onready var fx_view: FxView = $FxView

var game: Game

var _prev_mouse_down: bool = false
var _pending_click: bool = false
var _frames: int = 0
var _capture_started: bool = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_pending_click = true


func _ready() -> void:
	DisplayServer.window_set_title("Ember & Fang")
	# The game draws its own pixel crosshair; hide the OS pointer like the web
	# build did with `cursor: none`.
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	game = Game.new()
	# Until the title offers both modes, `--mode=endless` makes it play The Long Night.
	game.mode = Debug.mode

	if Debug.auto_start:
		game.start_run(Debug.mode)
	Debug.prepare(game)

	world_view.game = game
	light_view.game = game
	atmosphere_view.game = game
	health_bars.game = game
	fx_view.game = game

	Debug.game = game


func _process(delta: float) -> void:
	if game == null:
		return

	var dt := minf(delta, 0.05)
	if dt < 0.0:
		dt = 0.0

	_update_mouse()

	if Input.is_action_just_pressed("fullscreen"):
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

	game.update(dt)

	# Camera shake is applied to the world layer only, exactly like the
	# Canvas2D build (lighting/projectiles/HUD stay put). Shake is measured in
	# simulation units; the world layer is not node-scaled, so double it.
	if game.shake > 0.2:
		world_view.position = Vector2(
			roundf((randf() - 0.5) * game.shake) * WorldLayout.RENDER_SCALE,
			roundf((randf() - 0.5) * game.shake) * WorldLayout.RENDER_SCALE)
	else:
		world_view.position = Vector2.ZERO

	world_view.modulate = AtmosphereView.world_tint(game.phase,
		AtmosphereView.progress_of(game), AtmosphereView.widow_present(game))
	fx_view.world_offset = world_view.position

	world_view.queue_redraw()
	atmosphere_view.queue_redraw()
	light_view.queue_redraw()
	fx_view.queue_redraw()

	_frames += 1
	if Debug.capture_path != "" and not _capture_started and _frames >= Debug.capture_frames:
		_capture_started = true
		_capture()


func _update_mouse() -> void:
	# The viewport is 960x540 but gameplay works in 480x270 simulation units.
	var pos := get_viewport().get_mouse_position() / WorldLayout.RENDER_SCALE
	var down := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	game.mouse["x"] = pos.x
	game.mouse["y"] = pos.y
	game.mouse["inside"] = Rect2(0, 0, 480, 270).has_point(pos)
	game.mouse["down"] = down
	game.mouse["clicked"] = _pending_click or (down and not _prev_mouse_down)
	_pending_click = false
	_prev_mouse_down = down


func _capture() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(Debug.capture_path)
	if err == OK:
		print("captured: ", Debug.capture_path)
	else:
		push_error("capture failed: %s" % err)
	if Debug.quit_after_capture:
		get_tree().quit()
