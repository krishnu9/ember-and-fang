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
const DIFFICULTY_FILE := "res://data/difficulty.json"
const MERCHANT_FILE := "res://data/merchant.json"
const ENDLESS_FILE := "res://data/endless.json"
## Documented safe range of every endless curve constant, `[min, max]`.
const ENDLESS_CURVE := {
	"hp_ceil": [2.0, 6.0], "hp_half": [10.0, 40.0],
	"tail_start": [5.0, 60.0], "tail_rate": [0.02, 0.5],
	"count_ceil": [1.5, 3.0], "count_half": [10.0, 40.0],
	"dmg_ceil": [1.5, 3.0], "dmg_half": [15.0, 50.0],
	"boss_first": [0.2, 1.5], "boss_step": [0.0, 0.5],
}
const RESOURCES := ["wood", "stone", "berries", "herbs"]
## A Fang Mark is bought with what the forest regrows, never with timber or
## stone: the defenses already compete for those.
const MARK_CURRENCIES := ["berries", "herbs"]

const ENEMY_KEYS := ["name", "hp", "speed", "dmg", "r", "armor", "bounty"]
## Kinds a drop group may name. Meat comes from carcasses, not kills.
const DROP_KINDS := ["berry", "herb", "stone", "wood"]
const LEVEL_KEYS := ["range", "dmg", "rate", "hp"]

static var enemies: Dictionary = {}
static var towers: Dictionary = {}
static var waves: Array = []
static var rowan_orders: Dictionary = {}
static var nights: Dictionary = {}
static var difficulty_data: Dictionary = {}
static var merchant_data: Dictionary = {}
static var endless_data: Dictionary = {}
## Why The Long Night is unavailable; empty when it can start.
static var endless_error: String = ""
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
	load_endless()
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
	var difficulty_raw := _read(DIFFICULTY_FILE)
	if difficulty_raw.is_empty():
		return false
	difficulty_data = difficulty_raw
	if not _validate_difficulty():
		return false
	var merchant_raw := _read(MERCHANT_FILE)
	if merchant_raw.is_empty():
		return false
	merchant_data = merchant_raw
	if not _validate_merchant():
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
		if not _validate_bounty(id, entry):
			return false
		if not _validate_drops(id, entry):
			return false
	return true


## `bounty_resources` pays straight into the resource pool on death.
static func _validate_bounty(id, entry: Dictionary) -> bool:
	if not entry.has("bounty_resources"):
		return true
	var bounty = entry["bounty_resources"]
	if typeof(bounty) != TYPE_DICTIONARY:
		return _fail("%s: enemies.%s bounty_resources must be an object" % [ENEMY_FILE, id])
	for kind in bounty.keys():
		if not RESOURCES.has(String(kind)):
			return _fail("%s: enemies.%s bounty_resources names unknown resource '%s'" % [ENEMY_FILE, id, String(kind)])
		if not _is_number(bounty[kind]) or int(bounty[kind]) <= 0:
			return _fail("%s: enemies.%s bounty_resources.%s must be positive" % [ENEMY_FILE, id, String(kind)])
	return true


## `drops` is a list of independent chance groups: one roll each, then `count`
## weighted picks scattered at the body.
static func _validate_drops(id, entry: Dictionary) -> bool:
	if not entry.has("drops"):
		return true
	var drops = entry["drops"]
	if typeof(drops) != TYPE_ARRAY:
		return _fail("%s: enemies.%s drops must be an array" % [ENEMY_FILE, id])
	for g in range(drops.size()):
		var group = drops[g]
		if typeof(group) != TYPE_DICTIONARY:
			return _fail("%s: enemies.%s drops[%d] must be an object" % [ENEMY_FILE, id, g])
		var chance = group.get("chance")
		if not _is_number(chance) or float(chance) < 0.0 or float(chance) > 1.0:
			return _fail("%s: enemies.%s drops[%d].chance must be between 0 and 1" % [ENEMY_FILE, id, g])
		var count = group.get("count")
		if not _is_number(count) or int(count) <= 0:
			return _fail("%s: enemies.%s drops[%d].count must be positive" % [ENEMY_FILE, id, g])
		if group.has("life") and (not _is_number(group["life"]) or float(group["life"]) <= 0.0):
			return _fail("%s: enemies.%s drops[%d].life must be positive" % [ENEMY_FILE, id, g])
		var picks = group.get("pick")
		if typeof(picks) != TYPE_ARRAY or (picks as Array).is_empty():
			return _fail("%s: enemies.%s drops[%d].pick must be a non-empty array" % [ENEMY_FILE, id, g])
		for p in picks:
			if typeof(p) != TYPE_DICTIONARY:
				return _fail("%s: enemies.%s drops[%d].pick entries must be objects" % [ENEMY_FILE, id, g])
			if not DROP_KINDS.has(String(p.get("kind", ""))):
				return _fail("%s: enemies.%s drops[%d] names unknown pickup kind '%s'" % [ENEMY_FILE, id, g, String(p.get("kind", ""))])
			if not _is_number(p.get("weight")) or float(p["weight"]) <= 0.0:
				return _fail("%s: enemies.%s drops[%d].pick weights must be positive" % [ENEMY_FILE, id, g])
	return true


static func _is_number(v) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT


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
			if (group as Dictionary).has("cycle_add") and float(group["cycle_add"]) < 0.0:
				return _fail("%s: waves[%d].%s cycle_add must be >= 0" % [WAVE_FILE, i, type])
	return true


static func _validate_rowan() -> bool:
	for id in rowan_orders:
		var entry: Dictionary = rowan_orders[id]
		if not entry.has("label") or not entry.has("target"):
			return _fail("%s: rowan_orders.%s missing label/target" % [ROWAN_FILE, id])
		if (entry["target"] as Array).size() != 2:
			return _fail("%s: rowan_orders.%s target must be [x, y]" % [ROWAN_FILE, id])
		# An order that names node types walks to a real node of that kind.
		if entry.has("node_types"):
			var types = entry["node_types"]
			if typeof(types) != TYPE_ARRAY:
				return _fail("%s: rowan_orders.%s node_types must be an array" % [ROWAN_FILE, id])
			for kind in types:
				if not WorldLayout.NODE_CONFIG.has(String(kind)):
					return _fail("%s: rowan_orders.%s names unknown node type '%s'" % [ROWAN_FILE, id, String(kind)])
	return true


static func _validate_nights() -> bool:
	for id in nights:
		var entry: Dictionary = nights[id]
		if not entry.has("name") or not entry.has("darkness"):
			return _fail("%s: nights.%s missing name/darkness" % [NIGHTS_FILE, id])
		if float(entry["darkness"]) < 0.0 or float(entry["darkness"]) > 1.0:
			return _fail("%s: nights.%s darkness must be 0..1" % [NIGHTS_FILE, id])
	return true


static func _validate_difficulty() -> bool:
	for section in ["enemy", "cycles", "slots", "economy", "heal", "waves", "boss"]:
		if not difficulty_data.has(section):
			return _fail("%s: missing '%s'" % [DIFFICULTY_FILE, section])
		if typeof(difficulty_data[section]) != TYPE_DICTIONARY:
			return _fail("%s: '%s' must be an object" % [DIFFICULTY_FILE, section])
	for key in ["hp_per_night", "dmg_per_night", "hp_per_cycle", "dmg_per_cycle", "speed_cap"]:
		var entry: Dictionary = difficulty_data["enemy"]
		if not entry.has(key) or float(entry[key]) <= 0.0:
			return _fail("%s: enemy.%s must be positive" % [DIFFICULTY_FILE, key])
	var cycles: Dictionary = difficulty_data["cycles"]
	if int(cycles.get("nights", 0)) < 1:
		return _fail("%s: cycles.nights must be at least 1" % DIFFICULTY_FILE)
	var slots: Dictionary = difficulty_data["slots"]
	if int(slots.get("start", -1)) < 0 or int(slots.get("max", 0)) < int(slots.get("start", 0)):
		return _fail("%s: slots start/max are invalid" % DIFFICULTY_FILE)
	if not slots.has("awards") or not (slots["awards"] is Array) or (slots["awards"] as Array).is_empty():
		return _fail("%s: slots.awards must be a non-empty array" % DIFFICULTY_FILE)
	var economy: Dictionary = difficulty_data["economy"]
	if float(economy.get("day_length", 0.0)) <= 0.0:
		return _fail("%s: economy.day_length must be positive" % DIFFICULTY_FILE)
	if not economy.has("start"):
		return _fail("%s: economy.start is missing" % DIFFICULTY_FILE)
	for resource in ["wood", "stone", "berries", "herbs"]:
		if not (economy["start"] as Dictionary).has(resource):
			return _fail("%s: economy.start.%s is missing" % [DIFFICULTY_FILE, resource])
	var heal: Dictionary = difficulty_data["heal"]
	if float(heal.get("berry_pool", 0.0)) <= 0.0:
		return _fail("%s: heal.berry_pool must be positive" % DIFFICULTY_FILE)
	var share := float(heal.get("berry_instant_share", -1.0))
	if share < 0.0 or share > 1.0:
		return _fail("%s: heal.berry_instant_share must be between 0 and 1" % DIFFICULTY_FILE)
	if float(heal.get("berry_overtime_seconds", 0.0)) <= 0.0:
		return _fail("%s: heal.berry_overtime_seconds must be positive" % DIFFICULTY_FILE)
	if float(heal.get("berry_cooldown", -1.0)) < 0.0:
		return _fail("%s: heal.berry_cooldown must not be negative" % DIFFICULTY_FILE)
	var waves: Dictionary = difficulty_data["waves"]
	if float(waves.get("night_1_2_scale", -1.0)) < 0.0:
		return _fail("%s: waves.night_1_2_scale must not be negative" % DIFFICULTY_FILE)
	var boss: Dictionary = difficulty_data["boss"]
	if float(boss.get("enrage_at", 0.0)) <= 0.0 or float(boss.get("enrage_at", 0.0)) >= 1.0:
		return _fail("%s: boss.enrage_at must be between 0 and 1" % DIFFICULTY_FILE)
	return true


## The merchant's offers and prices. The prices must cover every mark the
## merchant may sell (everything but the Widow's own signatures), or a day could
## offer a mark the player can never buy.
static func _validate_merchant() -> bool:
	if int(merchant_data.get("offer_count", 0)) < 1:
		return _fail("%s: offer_count must be at least 1" % MERCHANT_FILE)
	if int(merchant_data.get("max_purchases_per_day", 0)) < 1:
		return _fail("%s: max_purchases_per_day must be at least 1" % MERCHANT_FILE)
	var prices = merchant_data.get("mark_prices", null)
	if typeof(prices) != TYPE_DICTIONARY:
		return _fail("%s: mark_prices must be an object" % MERCHANT_FILE)
	if not FangMarks.ensure_loaded():
		return _fail("%s: cannot price marks without %s" % [MERCHANT_FILE, FangMarks.FILE])
	for id in FangMarks.defs:
		var family := String(FangMarks.defs[id].get("family", ""))
		if family == "widow":
			continue
		if not (prices as Dictionary).has(id):
			return _fail("%s: mark_prices.%s is missing" % [MERCHANT_FILE, id])
	for id in prices:
		var price = prices[id]
		if typeof(price) != TYPE_DICTIONARY or (price as Dictionary).is_empty():
			return _fail("%s: mark_prices.%s must be a non-empty object" % [MERCHANT_FILE, id])
		for currency in price:
			if not MARK_CURRENCIES.has(String(currency)):
				return _fail("%s: mark_prices.%s pays in '%s'; marks cost berries or herbs" % [MERCHANT_FILE, id, currency])
			if int(price[currency]) <= 0:
				return _fail("%s: mark_prices.%s.%s must be positive" % [MERCHANT_FILE, id, currency])
	var trades = merchant_data.get("trades", null)
	if typeof(trades) != TYPE_ARRAY or (trades as Array).is_empty():
		return _fail("%s: trades must be a non-empty array" % MERCHANT_FILE)
	for i in range((trades as Array).size()):
		var trade = trades[i]
		if typeof(trade) != TYPE_DICTIONARY:
			return _fail("%s: trades[%d] is not an object" % [MERCHANT_FILE, i])
		for key in ["label", "desc", "cost", "gain"]:
			if not (trade as Dictionary).has(key):
				return _fail("%s: trades[%d] missing '%s'" % [MERCHANT_FILE, i, key])
		for side in ["cost", "gain"]:
			var amounts = (trade as Dictionary)[side]
			if typeof(amounts) != TYPE_DICTIONARY or (amounts as Dictionary).is_empty():
				return _fail("%s: trades[%d].%s must be a non-empty object" % [MERCHANT_FILE, i, side])
			for resource in amounts:
				if not RESOURCES.has(String(resource)):
					return _fail("%s: trades[%d].%s has unknown resource '%s'" % [MERCHANT_FILE, i, side, resource])
				if int(amounts[resource]) <= 0:
					return _fail("%s: trades[%d].%s.%s must be positive" % [MERCHANT_FILE, i, side, resource])
	return true


## Whole tuning table. Falls back to the checked-in defaults so a headless tool
## that loads `Game` before `ensure_loaded()` still runs.
static func difficulty() -> Dictionary:
	if not difficulty_data.is_empty():
		return difficulty_data
	return {
		"enemy": {
			"hp_per_night": 1.16, "dmg_per_night": 0.05,
			"hp_per_cycle": 1.6, "dmg_per_cycle": 1.15,
			"speed_per_night": 0.02, "speed_cap": 1.25,
		},
		"cycles": {"nights": 5, "camp_tier_per_cycle": 1, "max_camp_tier": 4},
		"slots": {"start": 2, "max": 5, "awards": [2, 4, 5]},
		"economy": {
			"day_length": 72.0,
			"start": {"wood": 8, "stone": 4, "berries": 3, "herbs": 2},
			"clear": {
				"wood_base": 8, "wood_per_night": 2,
				"stone_base": 6, "stone_per_night": 1,
				"berries": 2, "herbs": 2,
			},
			"dawn_cache_ratio": 0.25, "dawn_cache_cap": 6,
		},
		"heal": {
			"berry_pool": 20.0, "berry_instant_share": 0.5,
			"berry_overtime_seconds": 4.0, "berry_cooldown": 3.0,
		},
		"waves": {"night_1_2_scale": 1.0},
		"boss": {
			"enrage_at": 0.5, "phase1_summons": 2, "phase1_interval": 8.0,
			"phase2_summons": 3, "phase2_interval": 5.0,
			"web_cooldown": 6.0, "web_range": 90.0,
			"web_slow": 0.55, "web_slow_time": 3.0,
		},
	}


static func economy() -> Dictionary:
	return difficulty().get("economy", {})


static func slot_awards() -> Array:
	return difficulty().get("slots", {}).get("awards", [2, 4, 5])


static func boss_config() -> Dictionary:
	return difficulty().get("boss", {})


## The berry heal table: how big the pool is, how much of it lands at once, how
## long the rest takes and how soon another berry may be eaten.
static func heal() -> Dictionary:
	return difficulty().get("heal", {})


## The wave tuning table. `night_1_2_scale` multiplies ordinary wave counts on
## nights 1 and 2 only; the default 1.0 leaves the v1.4 curve untouched.
static func waves_config() -> Dictionary:
	return difficulty().get("waves", {})


## The merchant table: offer count, the daily purchase cap, mark prices and the
## repeatable trades. Falls back to the checked-in values like `difficulty()`.
static func merchant() -> Dictionary:
	if not merchant_data.is_empty():
		return merchant_data
	return {
		"offer_count": 3,
		"max_purchases_per_day": 1,
		"mark_prices": {
			"cinder_fang": {"berries": 4, "herbs": 2},
			"wide_fang": {"berries": 3, "herbs": 2},
			"red_tooth": {"berries": 3, "herbs": 2},
			"thorncoat": {"berries": 3, "herbs": 2},
			"echo_step": {"berries": 4, "herbs": 2},
			"silk_sever": {"berries": 3, "herbs": 3},
			"guard": {"berries": 2, "herbs": 3},
			"regrow": {"berries": 2, "herbs": 3},
			"scavenge": {"berries": 3, "herbs": 1},
		},
		"trades": [
			{"label": "WOOD FOR BERRIES", "desc": "4 WOOD BECOMES 2 BERRIES",
				"cost": {"wood": 4}, "gain": {"berries": 2}},
			{"label": "STONE FOR HERBS", "desc": "3 STONE BECOMES 2 HERBS",
				"cost": {"stone": 3}, "gain": {"herbs": 2}},
			{"label": "HERBS FOR WOOD", "desc": "2 HERBS BECOMES 5 WOOD",
				"cost": {"herbs": 2}, "gain": {"wood": 5}},
			{"label": "BERRIES FOR STONE", "desc": "3 BERRIES BECOMES 2 STONE",
				"cost": {"berries": 3}, "gain": {"stone": 2}},
		],
	}


## The Long Night's table (`data/endless.json`), with gates and counts as ints.
## Empty when the file or any shape is bad; `endless_error` then says why. There
## are deliberately no built-in defaults: endless never substitutes other waves.
static func endless() -> Dictionary:
	ensure_loaded()
	return endless_data


## Read and validate the endless table. A failure is kept in `endless_error` and
## leaves `last_error` alone, so it never stops the campaign loading.
static func load_endless(path: String = ENDLESS_FILE) -> bool:
	var campaign_error := last_error
	var raw := _read(path)
	endless_data = {}
	if last_error == "" and _validate_endless(raw):
		endless_data = raw
	endless_error = last_error
	last_error = campaign_error
	return endless_error == ""


## Checks the whole table, clamping curve constants and normalising numbers that
## JSON hands over as floats.
static func _validate_endless(data: Dictionary) -> bool:
	for key in ["last_daylight", "waves_per_watch", "salvage_cap", "live_cap",
			"summon_cap", "spawn_interval", "boss_interval"]:
		if not _is_number(data.get(key)) or float(data[key]) <= 0.0:
			return _fail("%s: %s must be positive" % [ENDLESS_FILE, key])
	for key in ["waves_per_watch", "salvage_cap", "live_cap", "summon_cap"]:
		data[key] = int(data[key])
		if data[key] < 1:
			return _fail("%s: %s must be at least 1" % [ENDLESS_FILE, key])
	var watch: int = data["waves_per_watch"]
	if watch < 3 or watch > 6:
		return _fail("%s: waves_per_watch must be 3 to 6" % ENDLESS_FILE)
	# A boss interval is a whole number of watches, at most 20 waves.
	var interval := clampi(roundi(float(data["boss_interval"]) / watch), 1, 20 / watch) * watch
	if interval != float(data["boss_interval"]):
		push_warning("%s: boss_interval clamped to %d" % [ENDLESS_FILE, interval])
	data["boss_interval"] = interval
	var curve = data.get("curve")
	if typeof(curve) != TYPE_DICTIONARY:
		return _fail("%s: curve must be an object" % ENDLESS_FILE)
	for key in ENDLESS_CURVE:
		if not _is_number(curve.get(key)):
			return _fail("%s: curve.%s must be a number" % [ENDLESS_FILE, key])
		var value := float(curve[key])
		var clamped := clampf(value, ENDLESS_CURVE[key][0], ENDLESS_CURVE[key][1])
		if clamped != value:
			push_warning("%s: curve.%s %s clamped to %s" % [ENDLESS_FILE, key, value, clamped])
		curve[key] = clamped
	var shapes = data.get("shapes")
	if typeof(shapes) != TYPE_ARRAY or (shapes as Array).is_empty():
		return _fail("%s: shapes must be a non-empty array" % ENDLESS_FILE)
	var seen := {}
	for i in range((shapes as Array).size()):
		var shape = shapes[i]
		if typeof(shape) != TYPE_DICTIONARY or String(shape.get("id", "")) == "" or seen.has(shape["id"]):
			return _fail("%s: shapes[%d] needs a unique id" % [ENDLESS_FILE, i])
		seen[shape["id"]] = true
		if not _validate_shape("%s: shape '%s'" % [ENDLESS_FILE, shape["id"]], shape):
			return false
	return true


static func _validate_shape(where: String, shape: Dictionary) -> bool:
	if typeof(shape.get("line")) != TYPE_STRING:
		return _fail("%s needs a line" % where)
	if not _is_number(shape.get("min_wave")) or int(shape["min_wave"]) < 1:
		return _fail("%s min_wave must be at least 1" % where)
	shape["min_wave"] = int(shape["min_wave"])
	if shape.has("max_wave"):
		if not _is_number(shape["max_wave"]) or int(shape["max_wave"]) < shape["min_wave"]:
			return _fail("%s max_wave is below min_wave" % where)
		shape["max_wave"] = int(shape["max_wave"])
	if shape.has("interval") and (not _is_number(shape["interval"]) or float(shape["interval"]) <= 0.0):
		return _fail("%s interval must be positive" % where)
	var gates = shape.get("gates")
	if typeof(gates) != TYPE_ARRAY or (gates as Array).is_empty():
		return _fail("%s names no gates" % where)
	for i in range((gates as Array).size()):
		if not _is_number(gates[i]) or not [0.0, 1.0, 2.0, 3.0].has(float(gates[i])):
			return _fail("%s names unknown gate %s" % [where, gates[i]])
		gates[i] = int(gates[i])
	var groups = shape.get("groups")
	if typeof(groups) != TYPE_ARRAY or (groups as Array).is_empty():
		return _fail("%s has no groups" % where)
	for group in groups:
		if typeof(group) != TYPE_DICTIONARY or not enemies.has(String(group.get("type", ""))):
			return _fail("%s names an unknown enemy type" % where)
		if not _is_number(group.get("count")) or int(group["count"]) < 1 \
				or not _is_number(group.get("max_count")) or int(group["max_count"]) < int(group["count"]):
			return _fail("%s needs 1 <= count <= max_count" % where)
		group["count"] = int(group["count"])
		group["max_count"] = int(group["max_count"])
	return true


static func _fail(message: String) -> bool:
	last_error = message
	push_error(message)
	return false
