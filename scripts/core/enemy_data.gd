class_name EnemyData
extends RefCounted
## Enemy stat table, loaded from data/enemies.json.

static var TYPES: Dictionary = {}


static func _static_init() -> void:
	GameData.ensure_loaded()
	TYPES = GameData.enemies
