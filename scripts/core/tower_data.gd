class_name TowerData
extends RefCounted
## Tower stat table and shop helpers, loaded from data/towers.json.

static var DEFS: Dictionary = {}
static var ORDER: Array = []


static func _static_init() -> void:
	GameData.ensure_loaded()
	DEFS = GameData.towers
	ORDER = DEFS.keys()


static func can_afford(resources: Dictionary, cost: Dictionary) -> bool:
	for key in cost.keys():
		if int(resources.get(key, 0)) < int(cost[key]):
			return false
	return true


static func pay(resources: Dictionary, cost: Dictionary) -> void:
	for key in cost.keys():
		resources[key] = int(resources.get(key, 0)) - int(cost[key])


static func cost_string(cost: Dictionary) -> String:
	var names := {"wood": "W", "stone": "S", "herbs": "H", "berries": "B"}
	var bits: Array[String] = []
	for key in cost.keys():
		bits.append("%d%s" % [int(cost[key]), names.get(key, String(key).substr(0, 1).to_upper())])
	return " ".join(bits)
