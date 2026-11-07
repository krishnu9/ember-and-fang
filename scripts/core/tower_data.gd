class_name TowerData
extends RefCounted
## Tower stat table and shop helpers from towers.js.

const DEFS := {
	"arrow": {
		"name": "ARROW TOWER",
		"short": "ARROW",
		"desc": "Steady bolts at the lead spider.",
		"cost": {"wood": 12, "stone": 4},
		"levels": [
			{"range": 92.0, "dmg": 9.0, "rate": 1.15, "hp": 70.0},
			{"range": 104.0, "dmg": 14.0, "rate": 1.35, "hp": 105.0},
			{"range": 118.0, "dmg": 20.0, "rate": 1.55, "hp": 145.0},
		],
		"upgrades": [
			{"wood": 14, "stone": 8},
			{"wood": 22, "stone": 16},
		],
	},
	"bramble": {
		"name": "BRAMBLE PATCH",
		"short": "BRAMBLE",
		"desc": "Thorny snare. Slows and shreds nearby.",
		"cost": {"wood": 8, "herbs": 2},
		"levels": [
			{"range": 42.0, "dmg": 3.0, "rate": 1.4, "hp": 95.0, "slow": 0.58},
			{"range": 52.0, "dmg": 4.0, "rate": 1.7, "hp": 130.0, "slow": 0.46},
			{"range": 64.0, "dmg": 6.0, "rate": 2.0, "hp": 170.0, "slow": 0.34},
		],
		"upgrades": [
			{"wood": 10, "herbs": 2},
			{"wood": 16, "herbs": 3},
		],
	},
	"brazier": {
		"name": "EMBER BRAZIER",
		"short": "BRAZIER",
		"desc": "Lobs fire. Splash and lingering burn.",
		"cost": {"wood": 6, "stone": 10, "herbs": 1},
		"levels": [
			{"range": 88.0, "dmg": 10.0, "rate": 0.62, "hp": 80.0, "splash": 22.0, "burn": 3.0, "burnTime": 2.2},
			{"range": 100.0, "dmg": 15.0, "rate": 0.72, "hp": 110.0, "splash": 27.0, "burn": 4.5, "burnTime": 2.8},
			{"range": 114.0, "dmg": 22.0, "rate": 0.82, "hp": 150.0, "splash": 33.0, "burn": 6.5, "burnTime": 3.4},
		],
		"upgrades": [
			{"stone": 12, "herbs": 2},
			{"stone": 20, "herbs": 3, "wood": 8},
		],
	},
}

const ORDER := ["arrow", "bramble", "brazier"]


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
