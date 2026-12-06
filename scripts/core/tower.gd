class_name Tower
extends RefCounted
## One built defense on a pad.

const DEFAULT_COOLDOWN := 0.2

var type: String
var level: int = 1
var x: float
var y: float
var hp: float
var maxHp: float
var cooldown: float = DEFAULT_COOLDOWN
var flash: float = 0.0
var r: float = 9.0
var spent: Dictionary = {}
var broken: bool = false


func _init(p_type: String, pad) -> void:
	type = p_type
	x = pad.x
	y = pad.y
	var def: Dictionary = TowerData.DEFS[p_type]
	var stats: Dictionary = def["levels"][0]
	hp = stats["hp"]
	maxHp = stats["hp"]
	spent = (def["cost"] as Dictionary).duplicate()


## Reset only the per-frame presentation/attack timers. Persistent state such as
## hp, level, spend and broken survives a rollover or a snapshot restore.
func reset_transients() -> void:
	cooldown = DEFAULT_COOLDOWN
	flash = 0.0


func stats() -> Dictionary:
	return TowerData.DEFS[type]["levels"][level - 1]


func def() -> Dictionary:
	return TowerData.DEFS[type]
