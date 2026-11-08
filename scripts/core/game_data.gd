class_name GameData
extends RefCounted
## Loads enemy, tower and wave definitions from `data/*.json`.
##
## One place parses and validates the files. Callers read the cached tables, so
## a malformed file fails once, at load, with the file and key named.

const ENEMY_FILE := "res://data/enemies.json"
const TOWER_FILE := "res://data/towers.json"
const WAVE_FILE := "res://data/waves.json"
const ROWAN_FILE := "res://data/rowan_orders.json"
const NIGHTS_FILE := "res://data/nights.json"

const ENEMY_KEYS := ["name", "hp", "speed", "dmg", "r", "armor", "bounty"]
const LEVEL_KEYS := ["range", "dmg", "rate", "hp"]

static var enemies: Dictionary = {}
static var towers: Dictionary = {}
static var waves: Array = []
static var rowan_orders: Dictionary = {}
static var nights: Dictionary = {}
static var loaded: bool = false
static var last_error: String = ""


static func ensure_loaded() -> bool:
	if loaded:
		return last_error == ""
	loaded = true
	var raw := _read(ENEMY_FILE)
	if raw.is_empty():
		return false
	enemies = raw
	if not _validate_enemies():
		return false
	raw = _read(TOWER_FILE)
	if raw.is_empty():
		return false
	towers = raw
	if not _validate_towers():
		return false
	var wave_raw := _read(WAVE_FILE)
	if wave_raw.is_empty():
		return false
	waves = wave_raw.get("waves", [])
	if not _validate_waves():
		return false
	var rowan_raw := _read(ROWAN_FILE)
	if rowan_raw.is_empty():
		return false
	rowan_orders = rowan_raw
	if not _validate_rowan():
		return false
	var nights_raw := _read(NIGHTS_FILE)
	if nights_raw.is_empty():
		return false
	nights = nights_raw
	if not _validate_nights():
		return false
	return true


static func _read(path: String) -> Dictionary:
	last_error = ""
	if not FileAccess.file_exists(path):
		last_error = "%s: file not found" % path
		push_error(last_error)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		last_error = "%s: not a JSON object" % path
		push_error(last_error)
		return {}
	return parsed


static func _validate_enemies() -> bool:
	for id in enemies:
		var entry: Dictionary = enemies[id]
		for key in ENEMY_KEYS:
			if not entry.has(key):
				return _fail("%s: enemies.%s missing '%s'" % [ENEMY_FILE, id, key])
		if float(entry["hp"]) <= 0.0 or float(entry["speed"]) <= 0.0:
			return _fail("%s: enemies.%s has non-positive hp/speed" % [ENEMY_FILE, id])
	return true


static func _validate_towers() -> bool:
	for id in towers:
		var entry: Dictionary = towers[id]
		for key in ["name", "short", "desc", "cost", "levels", "upgrades"]:
			if not entry.has(key):
				return _fail("%s: towers.%s missing '%s'" % [TOWER_FILE, id, key])
		var levels: Array = entry["levels"]
		if levels.is_empty():
			return _fail("%s: towers.%s has no levels" % [TOWER_FILE, id])
		for i in range(levels.size()):
			for key in LEVEL_KEYS:
				if not (levels[i] as Dictionary).has(key):
					return _fail("%s: towers.%s.levels[%d] missing '%s'" % [TOWER_FILE, id, i, key])
		if (entry["upgrades"] as Array).size() != levels.size() - 1:
			return _fail("%s: towers.%s upgrades must be levels-1" % [TOWER_FILE, id])
	return true


static func _validate_waves() -> bool:
	if waves.is_empty():
		return _fail("%s: no waves" % WAVE_FILE)
	for i in range(waves.size()):
		var wave: Dictionary = waves[i]
		for key in ["gates", "interval", "groups"]:
			if not wave.has(key):
				return _fail("%s: waves[%d] missing '%s'" % [WAVE_FILE, i, key])
		for group in wave["groups"]:
			var type: String = String((group as Dictionary).get("type", ""))
			if not enemies.has(type):
				return _fail("%s: waves[%d] unknown type '%s'" % [WAVE_FILE, i, type])
	return true


static func _validate_rowan() -> bool:
	for id in rowan_orders:
		var entry: Dictionary = rowan_orders[id]
		if not entry.has("label") or not entry.has("target"):
			return _fail("%s: rowan_orders.%s missing label/target" % [ROWAN_FILE, id])
		if (entry["target"] as Array).size() != 2:
			return _fail("%s: rowan_orders.%s target must be [x, y]" % [ROWAN_FILE, id])
	return true


static func _validate_nights() -> bool:
	for id in nights:
		var entry: Dictionary = nights[id]
		if not entry.has("name") or not entry.has("darkness"):
			return _fail("%s: nights.%s missing name/darkness" % [NIGHTS_FILE, id])
		if float(entry["darkness"]) < 0.0 or float(entry["darkness"]) > 1.0:
			return _fail("%s: nights.%s darkness must be 0..1" % [NIGHTS_FILE, id])
	return true


static func _fail(message: String) -> bool:
	last_error = message
	push_error(message)
	return false
