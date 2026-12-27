extends Node2D
## The game's main scene: feeds input to `LanternGame`, pushes its state to the
## views and saves the run each day.

@onready var world: LanternWorld = $World
@onready var night: ColorRect = $Night
@onready var ui: LanternUI = $UI

var game := LanternGame.new()

var _seen_state := ""
var _seen_cleared := 0
var _in_lesson := false


func _ready() -> void:
	DisplayServer.window_set_title("Ember & Fang")
	Audio.set_muted(bool(LanternSave.read().get("muted", false)))
	world.game = game
	world.ui = ui
	ui.game = game
	_seen_state = game.state
	ui.load_settings()
	ui.leaving.connect(_keep_run)
	ui.replay_first_night = func(): game.start_lesson(not LanternSave.run().is_empty())


func _notification(what: int) -> void:
	# A browser sends only the window's own focus notification.
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_node_ready():
		_keep_run()


## Leaving by day, at dawn, at camp or before the first wave is called loses nothing.
func _keep_run() -> void:
	if game.state in ["day", "dawn", "camp"] or game.hold and game.wave < 0:
		LanternSave.put(LanternSave.run_key(game.long_night), game.snapshot())


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if not ui.paused:
		game.update(dt)
	if game.state != _seen_state:
		ui.close()
		_save_on(_seen_state, game.state)
		_seen_state = game.state
	if (game.lesson != null) != _in_lesson:
		_in_lesson = game.lesson != null
		# Finished or skipped, and not just left for the title.
		if not _in_lesson and game.gentle:
			LanternSave.put("taught", true)
			_keep_run()
	if game.cleared != _seen_cleared:
		_seen_cleared = game.cleared
		if game.long_night:
			LanternSave.record_best(game.cleared, true)
	Audio.set_theme(game.state in ["night", "camp"])
	Audio.set_threat(_under_attack())
	ui.mouse = get_global_mouse_position()
	ui.refresh_hover()
	var pointing := ui.hover_spot >= 0 or ui.hover_foe != null
	for b in ui.buttons:
		if b[2] != "" and (b[0] as Rect2).has_point(ui.mouse):
			pointing = true
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if pointing else Input.CURSOR_ARROW)
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * (minf(game.shake, 6.0) * 0.5 if ui.settings["shake"] else 0.0)
	world.queue_redraw()
	_push_lights()


## The music's attack layer comes in once a spider steps into the light, or the
## Widow is out.
func _under_attack() -> bool:
	for f in game.foes:
		if f.lit or f.type == "boss":
			return true
	return false


## A run is kept as it was at dawn or camp, and again as it was when that ended.
func _save_on(before: String, now: String) -> void:
	if game.long_night:
		if now in ["camp", "night"]:
			LanternSave.put("long_run", game.snapshot())
		elif now == "lost":
			LanternSave.put("long_run", {})
		return
	match now:
		"night":
			# The lesson is only kept once it is over.
			if game.lesson == null:
				LanternSave.put("run", game.snapshot())
		"day":
			if before == "dawn":
				LanternSave.put("run", game.snapshot())
		"dawn":
			LanternSave.record_best(game.night + 1)
			LanternSave.put("run", game.snapshot())
		"won":
			LanternSave.record_best(game.night + 1)
			LanternSave.put("run", {})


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
	var ends: Array[Vector4] = []
	var widths: Array[float] = []
	for b in game.beams:
		ends.append(Vector4(b["from"].x, b["from"].y, b["to"].x, b["to"].y))
		widths.append(b["width"])
	m.set_shader_parameter("beam_count", ends.size())
	while ends.size() < 11:
		ends.append(Vector4.ZERO)
		widths.append(1.0)
	m.set_shader_parameter("beam_ends", ends)
	m.set_shader_parameter("beam_widths", widths)
	m.set_shader_parameter("dark", game.dark)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		ui.mouse = get_global_mouse_position()
		ui.refresh_hover()
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click(ui.mouse)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			ui.close()
	elif ui.menu_input(event):
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				game.bark()
			KEY_ESCAPE:
				if game.state in ["day", "night", "camp"]:
					ui.paused = true
			KEY_M:
				LanternSave.put("muted", Audio.toggle_mute())
				ui.say("SOUND OFF. M TURNS IT ON." if Audio.muted else "SOUND ON")
			KEY_F:
				ui.toggle_full_screen()


func _click(at: Vector2) -> void:
	if game.state == "title" and not ui.menu.going.is_null():
		ui.menu.arrive()
		return
	if ui.press(at):
		return
	if ui.open_spot >= 0:
		# The click that leaves the panel still gives its order, except on the same stump.
		var same := ui.hover_spot == ui.open_spot and ui.hover_foe == null
		ui.close()
		if same:
			return
	if game.state not in ["day", "night", "camp"]:
		return
	if ui.hover_foe != null:
		game.sic(ui.hover_foe)
		Audio.sfx("ui")
	elif ui.hover_spot >= 0:
		ui.open_spot = ui.hover_spot
		Audio.sfx("ui")
	else:
		game.send(at)
		Audio.sfx("ui")
