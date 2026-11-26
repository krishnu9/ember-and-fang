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
## Index into `GameWorld.nodes` when the order names a resource node; -1 for a
## point target. Persisted so a gather walk resumes where it left off.
var target_node: int = -1
var work_time: float = 0.0
## Instalments already delivered for this order (see `data/rowan_orders.json`).
var work_ticks: int = 0
var facing: int = 1
var seed: float = 1.7
## True while the tent is hurt at night: he turns in his sleep. Feedback only.
var stirred: bool = false


func reset() -> void:
	x = HOME.x
	y = HOME.y
	order = ""
	state = "idle"
	target = HOME
	target_node = -1
	work_time = 0.0
	work_ticks = 0
	facing = 1


## Point him at an order's destination. `p_node` is the resource-node index for
## a gather order, or -1 when the destination is just a point.
func assign(p_order: String, p_target: Vector2, p_node: int = -1) -> void:
	order = p_order
	target = p_target
	target_node = p_node
	state = "walking"
	work_time = 0.0
	work_ticks = 0


## Sprite sequence name for the renderer: idle, walk, work, asleep, awake.
func anim_state() -> String:
	if state == "asleep" and stirred:
		return "stirring"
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


## Show the stirring frame while he sleeps. Cleared when the night ends.
func set_stirred(value: bool) -> void:
	stirred = value


func is_available() -> bool:
	return state in ["idle", "walking", "working", "awake"]


## Derived night sleep state for a tent HP ratio. Feedback only.
static func sleep_state(ratio: float, stir_ratio: float = 0.5) -> String:
	if ratio <= 0.0:
		return "roused"
	if ratio <= stir_ratio:
		return "stirring"
	return "asleep"
