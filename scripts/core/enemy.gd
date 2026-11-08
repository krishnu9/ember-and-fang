class_name Enemy
extends RefCounted
## One spider. Pure data; behaviour lives in Enemies.

static var _next_uid: int = 1

var uid: int
var type: String
var x: float
var y: float
var r: float
var laneIndex: int
var wpIndex: int = 1
var hp: float
var maxHp: float
var speed: float
var dmg: float
var armor: float
var bounty: int
var vx: float = 0.0
var vy: float = 0.0
var knockX: float = 0.0
var knockY: float = 0.0
var flash: float = 0.0
var stun: float = 0.0
var slowTimer: float = 0.0
var slowMul: float = 1.0
var burnTimer: float = 0.0
var burnDps: float = 0.0
var attackCd: float = 0.6
var localCd: float = 0.0
var dead: bool = false
var seed: float = 0.0
var atTent: bool = false
var specialCd: float = 0.0
var spawnGrace: float = 0.25
var ranged_range: float = 0.0
var ranged_cd: float = 1.4
var split_type: String = ""
var split_count: int = 0


func _init(game, p_type: String, p_lane_index: int, px: float = NAN, py: float = NAN) -> void:
	var cfg: Dictionary = EnemyData.TYPES[p_type]
	var night: int = maxi(1, int(game.day))
	var hp_mul: float = pow(1.16, night - 1)
	# The boss already scales with every enemy. A second exponential made night 5
	# a cliff (28% survival vs 100% on nights 1-4); see balance-v1.1.md.
	var speed_mul: float = minf(1.25, 1.0 + (night - 1) * 0.02)

	uid = _next_uid
	_next_uid += 1
	type = p_type
	laneIndex = p_lane_index
	var lane: Array = game.world.lanes[p_lane_index] if p_lane_index < game.world.lanes.size() else game.world.lanes[0]
	var start: Vector2 = lane[0]
	x = start.x if is_nan(px) else px
	y = start.y if is_nan(py) else py
	r = cfg["r"]
	hp = cfg["hp"] * hp_mul
	maxHp = hp
	speed = cfg["speed"] * speed_mul
	dmg = cfg["dmg"] * (1.0 + (night - 1) * 0.05)
	armor = cfg["armor"]
	bounty = cfg["bounty"]
	var ranged: Dictionary = cfg.get("ranged", {})
	if not ranged.is_empty():
		ranged_range = float(ranged.get("range", 0.0))
		ranged_cd = float(ranged.get("cooldown", 1.4))
	var split: Dictionary = cfg.get("split", {})
	if not split.is_empty():
		split_type = String(split.get("type", ""))
		split_count = int(split.get("count", 0))
	attackCd = 0.6 + randf() * 0.5
	seed = randf() * 10.0
	specialCd = 6.0 if p_type == "boss" else 0.0
