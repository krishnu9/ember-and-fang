class_name GameWorld
extends RefCounted
## Runtime world state, built from WorldLayout. Replaces createWorld() in world.js.

class ResourceNode:
	var type: String
	var x: float
	var y: float
	var variant: int
	var charges: int
	var maxCharges: int
	var amount: int
	var r: float
	var shake: float = 0.0
	var regrow: float = 0.0

	func _init(p_type: String, p_x: float, p_y: float, p_variant: int) -> void:
		type = p_type
		x = p_x
		y = p_y
		variant = p_variant
		var cfg: Dictionary = WorldLayout.NODE_CONFIG[type]
		charges = cfg["charges"]
		maxCharges = cfg["charges"]
		amount = cfg["amount"]
		r = cfg["r"]


class Pad:
	var x: float
	var y: float
	var tower = null

	func _init(p_x: float, p_y: float) -> void:
		x = p_x
		y = p_y


class Critter:
	var x: float
	var y: float
	var homeX: float
	var homeY: float
	var seed: float
	var vx: float = 0.0
	var vy: float = 0.0
	var alive: bool = true
	var respawn: float = 0.0
	var r: float = 5.0
	var hp: int = 2
	var hurtFlash: float = 0.0
	var wanderTimer: float = 0.0
	var aliveTime: float = 0.0

	func _init(p_x: float, p_y: float, p_seed: float) -> void:
		x = p_x
		y = p_y
		homeX = p_x
		homeY = p_y
		seed = p_seed


class Tent:
	var x: float = WorldLayout.TENT_X
	var y: float = WorldLayout.TENT_Y
	var hp: float = WorldLayout.TENT_MAX_HP
	var maxHp: float = WorldLayout.TENT_MAX_HP


var bg: Texture2D
var nodes: Array = []
## Pads exist only where a tower has been placed. Free placement (v1.4) leaves
## this empty at world creation.
var pads: Array = []
## Every position the player may build on, from `WorldLayout.buildable_spots`.
var build_spots: Array = []
var colliders: Array = []
var critters: Array = []
var tent: Tent
var campfire: Vector2 = WorldLayout.CAMPFIRE
var tentAttackPoint: Vector2 = WorldLayout.TENT_ATTACK_POINT
var gates: Array = []
var lanes: Array = []


static func create(seed_value: int = 11) -> GameWorld:
	var world := GameWorld.new()
	world.bg = ArtLibrary.bake_world(seed_value)
	world.lanes = WorldLayout.LANES
	world.gates = WorldLayout.GATES

	for def in WorldLayout.RESOURCE_NODES:
		world.nodes.append(ResourceNode.new(def[0], float(def[1]), float(def[2]), int(def[3])))

	world.build_spots = WorldLayout.buildable_spots(world.nodes)

	world.tent = Tent.new()

	for node in world.nodes:
		if node.r > 0.0:
			world.colliders.append({"kind": "circle", "x": node.x, "y": node.y - 2.0, "r": node.r})
	world.colliders.append({
		"kind": "rect",
		"x": WorldLayout.TENT_X - 28.0,
		"y": WorldLayout.TENT_Y - 36.0,
		"w": 56.0,
		"h": 34.0,
	})
	world.colliders.append({
		"kind": "circle",
		"x": WorldLayout.CAMPFIRE.x,
		"y": WorldLayout.CAMPFIRE.y,
		"r": 9.0,
	})

	for c in WorldLayout.CRITTER_SPAWNS:
		world.critters.append(Critter.new(c["x"], c["y"], c["seed"]))

	return world
