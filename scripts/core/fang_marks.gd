class_name FangMarks
extends RefCounted
## The Fang Mark roster and the acquisition rules the merchant and the Widow
## share.
##
## Nothing here touches `Game`, the scene tree or the filesystem after load:
## callers pass the marks they own and receive ids back, so a shelf or a grant
## is testable and the same inputs can be replayed from a save.

const FILE := "res://data/fang_marks.json"
const FAMILIES := ["bite", "dash", "survival", "widow"]
## Every effect an entry may name must appear here, and every name here needs a
## handler in the dog/enemy hooks. `_validate_entries` refuses the mismatch.
const EFFECTS := [
	"burn", "cleave", "lifesteal",
	"thorns", "echo", "web_sever",
	"guard", "regrow", "scavenge",
	"venom", "dash_web", "brood",
]
const STACK_KINDS := ["unique", "stackable"]
const OFFERS := 3

static var defs: Dictionary = {}
## Sorted ids, so offer generation never depends on dictionary iteration order.
static var order: Array = []
static var loaded: bool = false
static var last_error: String = ""


## Load and validate the roster once. Returns false and leaves `last_error`
## naming the file and key when the data is malformed.
static func ensure_loaded() -> bool:
	if loaded:
		return last_error == ""
	loaded = true
	if not FileAccess.file_exists(FILE):
		return _fail("%s: file not found" % FILE)
	var text := FileAccess.get_file_as_string(FILE)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _fail("%s: not a JSON object" % FILE)
	var entries = (parsed as Dictionary).get("marks", [])
	if typeof(entries) != TYPE_ARRAY or (entries as Array).is_empty():
		return _fail("%s: 'marks' must be a non-empty array" % FILE)
	var error := validate_entries(entries)
	if error != "":
		return _fail(error)
	defs = {}
	for entry in entries:
		defs[String(entry["id"])] = entry
	order = defs.keys()
	order.sort()
	return true


## Validate a candidate roster without touching the loaded tables, so a test can
## feed it a broken entry and watch it refuse. Returns "" when valid.
static func validate_entries(entries: Array) -> String:
	var seen := {}
	for i in range(entries.size()):
		var entry = entries[i]
		if typeof(entry) != TYPE_DICTIONARY:
			return "%s: marks[%d] is not an object" % [FILE, i]
		var e: Dictionary = entry
		for key in ["id", "name", "family", "verb", "effect", "stack", "params"]:
			if not e.has(key):
				return "%s: marks[%d] missing '%s'" % [FILE, i, key]
		var id := String(e["id"])
		if id == "":
			return "%s: marks[%d] has an empty id" % [FILE, i]
		if seen.has(id):
			return "%s: duplicate mark id '%s'" % [FILE, id]
		seen[id] = true
		for key in ["name", "verb"]:
			if String(e[key]) == "":
				return "%s: marks.%s has an empty '%s'" % [FILE, id, key]
		if not FAMILIES.has(String(e["family"])):
			return "%s: marks.%s has unknown family '%s'" % [FILE, id, String(e["family"])]
		if not EFFECTS.has(String(e["effect"])):
			return "%s: marks.%s has no handler for effect '%s'" % [FILE, id, String(e["effect"])]
		if typeof(e["stack"]) != TYPE_DICTIONARY:
			return "%s: marks.%s stack must be an object" % [FILE, id]
		var stack: Dictionary = e["stack"]
		if not STACK_KINDS.has(String(stack.get("kind", ""))):
			return "%s: marks.%s has unknown stack kind '%s'" % [FILE, id, String(stack.get("kind", ""))]
		var cap := int(stack.get("max", 0))
		if cap < 1:
			return "%s: marks.%s stack max must be at least 1" % [FILE, id]
		if String(stack["kind"]) == "unique" and cap != 1:
			return "%s: marks.%s is unique and must have max 1" % [FILE, id]
		if typeof(e["params"]) != TYPE_DICTIONARY:
			return "%s: marks.%s params must be an object" % [FILE, id]
	return ""


static func has(id: String) -> bool:
	ensure_loaded()
	return defs.has(id)


## The definition for `id`, or {} for an unknown id (including the no-mark option).
static func mark(id: String) -> Dictionary:
	ensure_loaded()
	return defs.get(id, {})


static func stacks(marks: Dictionary, id: String) -> int:
	return int(marks.get(id, 0))


static func max_stacks(id: String) -> int:
	var def := mark(id)
	if def.is_empty():
		return 0
	return int((def["stack"] as Dictionary).get("max", 1))


## A tuning value from the roster entry. Unknown ids, unknown keys and a missing
## entry all fall back, so an effect can never divide by zero or crash on data.
static func param(id: String, key: String, fallback = 0.0):
	var def := mark(id)
	var params: Dictionary = def.get("params", {})
	return params.get(key, fallback)


static func is_unique(id: String) -> bool:
	var def := mark(id)
	if def.is_empty():
		return true
	return String((def["stack"] as Dictionary).get("kind", "unique")) == "unique"


## Add one stack, clamped to the mark's cap. Unknown ids leave the dictionary
## unchanged.
static func apply(marks: Dictionary, id: String) -> Dictionary:
	var out := marks.duplicate()
	if not has(id):
		return out
	out[id] = mini(max_stacks(id), stacks(out, id) + 1)
	return out


## The signature the Widow gives away for this cycle's first kill: an unowned
## one, picked from the sorted signature ids so the same seed always grants the
## same mark. "" when the player already holds all three.
static func signature_to_grant(marks: Dictionary, world_seed: int, cycle: int) -> String:
	ensure_loaded()
	var pool: Array = []
	for id in order:
		if String(defs[id]["family"]) != "widow":
			continue
		if stacks(marks, String(id)) >= max_stacks(String(id)):
			continue
		pool.append(String(id))
	if pool.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_for(world_seed, cycle, 0, 0)
	return String(pool[rng.randi_range(0, pool.size() - 1)])


## The merchant's row for one day: at most `count` non-Widow marks the player
## can still use, in a stable order. The same world, cycle and day always give
## the same row, so a reload cannot reroll the shop.
static func merchant_offers(world_seed: int, cycle: int, day: int, marks: Dictionary,
		count: int = OFFERS) -> Array:
	ensure_loaded()
	var pool: Array = []
	for id in order:
		if String(defs[id]["family"]) == "widow":
			continue
		if stacks(marks, String(id)) >= max_stacks(String(id)):
			continue
		pool.append(String(id))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_for(world_seed, cycle, day, 0)
	_shuffle(pool, rng)
	if pool.size() > count:
		pool.resize(count)
	return pool


## The mark on a Long Night camp's gift card: one non-Widow mark the player can
## still use and the camp's `shelf` does not sell, fixed by seed and watch number.
## "" when there is none.
static func gift_mark(world_seed: int, watch: int, marks: Dictionary, shelf: Array) -> String:
	ensure_loaded()
	var pool: Array = order.filter(func(id) -> bool:
		return String(defs[id]["family"]) != "widow" and not shelf.has(String(id)) \
			and stacks(marks, String(id)) < max_stacks(String(id)))
	if pool.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	# The last argument keeps this stream apart from the shelf's.
	rng.seed = seed_for(world_seed, 0, watch, 1)
	return String(pool[rng.randi_range(0, pool.size() - 1)])


## A stable seed from the four facts that define a dawn. Integer mixing is used
## instead of a string hash so the offers are reproducible across runs.
static func seed_for(world_seed: int, cycle: int, day: int, reroll_count: int) -> int:
	var h: int = int(world_seed) & 0x7FFFFFFF
	h = (h * 73856093) ^ (int(cycle) * 19349663)
	h = h & 0x7FFFFFFF
	h = (h * 83492791) ^ (int(day) * 2654435761)
	h = h & 0x7FFFFFFF
	h = (h * 40503) ^ (int(reroll_count) * 83492791)
	return h & 0x7FFFFFFF


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _fail(message: String) -> bool:
	last_error = message
	push_error(message)
	return false
