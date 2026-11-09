extends Node
## Registers the game's input actions once at boot. Mirrors the key handling
## from input.js, but through Godot's InputMap so rebinding is possible later.

const BINDINGS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_E],
	"build_mode": [KEY_B],
	"bite": [KEY_J, KEY_K],
	"dash": [KEY_SPACE, KEY_SHIFT],
	"bark": [KEY_Q],
	"eat": [KEY_R],
	"reroll": [KEY_X],
	"call_night": [KEY_N],
	"mute": [KEY_M],
	"fullscreen": [KEY_F],
	"pause": [KEY_ESCAPE],
	"skip_tutorial": [KEY_BACKSPACE],
	"confirm": [KEY_ENTER, KEY_KP_ENTER],
	"menu_up": [KEY_UP, KEY_W],
	"menu_down": [KEY_DOWN, KEY_S],
	"digit_1": [KEY_1],
	"digit_2": [KEY_2],
	"digit_3": [KEY_3],
	"digit_4": [KEY_4],
	"digit_5": [KEY_5],
	"digit_6": [KEY_6],
	"digit_7": [KEY_7],
	"digit_8": [KEY_8],
	"digit_9": [KEY_9],
}


func _ready() -> void:
	for action in BINDINGS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
