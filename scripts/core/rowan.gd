class_name Rowan
extends RefCounted
## Sir Rowan, awake by day. He walks to the job the player assigns and works
## until dusk, then sleeps through the night.

const HOME := Vector2(214, 152)
const SPEED := 34.0

var x: float = HOME.x
var y: float = HOME.y
var order: String = ""
var state: String = "idle"  # idle, walking, working, asleep, awake
var target: Vector2 = HOME
var work_time: float = 0.0
## Instalments already delivered for this order (see `data/rowan_orders.json`).
var work_ticks: int = 0
var facing: int = 1
var seed: float = 1.7


func reset() -> void:
	x = HOME.x
	y = HOME.y
	order = ""
	state = "idle"
	target = HOME
	work_time = 0.0
	work_ticks = 0
	facing = 1


func assign(p_order: String, p_target: Vector2) -> void:
	order = p_order
	target = p_target
	state = "walking"
	work_time = 0.0
	work_ticks = 0


## Sprite sequence name for the renderer: idle, walk, work, asleep, awake.
func anim_state() -> String:
	match state:
		"walking":
			return "walk"
		"working":
			return "work"
		"asleep":
			return "asleep"
		"awake":
			return "idle"
		_:
			return "idle"


func update(dt: float) -> void:
	match state:
		"walking":
			var dx := target.x - x
			var dy := target.y - y
			var d := sqrt(dx * dx + dy * dy)
			if d < 3.0:
				x = target.x
				y = target.y
				state = "working"
			else:
				facing = -1 if dx < 0.0 else 1
				x += dx / d * SPEED * dt
				y += dy / d * SPEED * dt
		"working":
			work_time += dt
		"working_done":
			pass


func sleep() -> void:
	if state != "asleep":
		state = "asleep"


func wake() -> void:
	state = "awake"


func is_available() -> bool:
	return state in ["idle", "walking", "working", "awake"]
