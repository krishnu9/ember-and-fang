extends Node2D
## Prototype scene: feeds input to `LanternGame` and pushes its state to the views.
## Run it with `./run.sh res://scenes/lantern.tscn`.

@onready var world: LanternWorld = $World
@onready var night: ColorRect = $Night
@onready var ui: LanternUI = $UI

var game := LanternGame.new()


func _ready() -> void:
	DisplayServer.window_set_title("Ember & Fang: Lantern prototype")
	SaveGame.suspended = true
	world.game = game
	world.ui = ui
	ui.game = game


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	game.axis = Vector2.ZERO
	if game.direct:
		game.axis = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if not ui.paused:
		game.update(dt)
	ui.mouse = get_global_mouse_position()
	ui.refresh_hover()
	var pointing := ui.hover_spot >= 0 or ui.hover_foe != null
	for b in ui.buttons:
		if (b[0] as Rect2).has_point(ui.mouse):
			pointing = true
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if pointing else Input.CURSOR_ARROW)
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * minf(game.shake, 6.0) * 0.5
	world.queue_redraw()
	_push_lights()


func _push_lights() -> void:
	var packed: Array[Vector4] = []
	for i in mini(24, game.lights.size()):
		var l := game.lights[i]
		packed.append(Vector4(l.x, l.y, l.z, 1.0))
	while packed.size() < 24:
		packed.append(Vector4.ZERO)
	var m: ShaderMaterial = night.material
	m.set_shader_parameter("lights", packed)
	m.set_shader_parameter("light_count", mini(24, game.lights.size()))
	m.set_shader_parameter("dark", game.dark)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		ui.mouse = get_global_mouse_position()
		ui.refresh_hover()
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click(ui.mouse)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			ui.close()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				game.bark()
			KEY_TAB:
				game.direct = not game.direct
				game.send(game.pip.pos)
			KEY_ESCAPE:
				if ui.open_spot >= 0:
					ui.close()
				elif game.state in ["day", "night"]:
					ui.paused = not ui.paused
			KEY_M:
				Audio.toggle_mute()


func _click(at: Vector2) -> void:
	if ui.press(at):
		return
	if ui.open_spot >= 0:
		ui.close()
		return
	if game.state not in ["day", "night"]:
		return
	if game.direct and game.state == "night" and ui.hover_spot < 0:
		game.bite_toward(at)
	elif ui.hover_foe != null:
		game.sic(ui.hover_foe)
		Audio.sfx("ui")
	elif ui.hover_spot >= 0:
		ui.open_spot = ui.hover_spot
		Audio.sfx("ui")
	else:
		game.send(at)
		Audio.sfx("ui")
