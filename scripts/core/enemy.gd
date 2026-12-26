class_name Enemy
extends RefCounted
## One spider. Pure data; behaviour lives in Enemies.

static var _next_uid: int = 1

var uid: int
var type: String
## `Game.time` when it appeared; the Widow's entrance is timed from this.
var bornAt: float = 0.0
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
## Widow's Kiss venom. Separate from burn so the two damage-over-time effects
## stack, and so each keeps its own colour signature.
var venomTimer: float = 0.0
var venomDps: float = 0.0
var attackCd: float = 0.6
var localCd: float = 0.0
var dead: bool = false
var seed: float = 0.0
var atTent: bool = false
var specialCd: float = 0.0
var enraged: bool = false
var web_cd: float = 0.0
var web_windup: float = 0.0
var web_x: float = 0.0
var web_y: float = 0.0
var spawnGrace: float = 0.25
var ranged_range: float = 0.0
var ranged_cd: float = 1.4
var split_type: String = ""
var split_count: int = 0


func _init(game, p_type: String, p_lane_index: int, px: float = NAN, py: float = NAN) -> void:
	var cfg: Dictionary = EnemyData.TYPES[p_type]
	var night: int = maxi(1, int(game.day))
	var cycle: int = maxi(1, int(game.cycle))
	var rules: Dictionary = GameData.difficulty().get("enemy", {})
	var hp_mul: float = pow(float(rules.get("hp_per_night", 1.16)), night - 1) \
		* pow(float(rules.get("hp_per_cycle", 1.6)), cycle - 1)
	# Speed stays readable across cycles: a night-5 spider that moves faster than
	# the dog cannot be kited. Only night scales it, up to the cap.
	var speed_mul: float = minf(float(rules.get("speed_cap", 1.25)),
		1.0 + (night - 1) * float(rules.get("speed_per_night", 0.02)))
	var dmg_mul: float = (1.0 + (night - 1) * float(rules.get("dmg_per_night", 0.05))) \
		* pow(float(rules.get("dmg_per_cycle", 1.15)), cycle - 1)
	# The Long Night brings its own curve (ADR-0005); day and cycle are ignored.
	var endless_scale: Dictionary = game.enemy_scale
	if not endless_scale.is_empty():
		hp_mul = endless_scale["hp"]
		speed_mul = endless_scale["speed"]
		dmg_mul = endless_scale["dmg"]
		if p_type == "boss":
			hp_mul *= endless_scale["boss_hp"]

	uid = _next_uid
	_next_uid += 1
	type = p_type
	bornAt = game.time
	laneIndex = p_lane_index
	var lane: Array = game.world.lanes[p_lane_index] if p_lane_index < game.world.lanes.size() else game.world.lanes[0]
	var start: Vector2 = lane[0]
	x = start.x if is_nan(px) else px
	y = start.y if is_nan(py) else py
	r = cfg["r"]
	hp = cfg["hp"] * hp_mul
	maxHp = hp
	speed = cfg["speed"] * speed_mul
	dmg = cfg["dmg"] * dmg_mul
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
	if p_type == "boss":
		var boss: Dictionary = GameData.boss_config()
		specialCd = float(boss.get("phase1_interval", 8.0))
		web_cd = float(boss.get("web_cooldown", 6.0))
