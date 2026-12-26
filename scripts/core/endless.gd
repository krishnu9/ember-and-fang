class_name Endless
extends RefCounted
## The Long Night's wave composer and difficulty curve (F1-F5 of
## design/gdd/endless-wave-generator.md). Needs no Game, so it can be swept.
## Each function reads `data/endless.json` unless given another table with the same
## `curve`, `boss_interval` and `shapes`; the lantern game passes its own.

# Shape picks already replayed for one (data, seed) pair. Only a cache: it holds
# exactly what a replay from wave 1 would produce, so `compose` stays pure.
static var _data: Dictionary = {}
static var _seed: int = 0
static var _rng := RandomNumberGenerator.new()
static var _picks: Array = []


## Spider HP multiplier at wave `n`. Rises forever.
static func hp_mul(n: int, data := GameData.endless()) -> float:
	n = maxi(n, 1)
	return _rise(data, n, "hp_ceil", "hp_half") \
		+ _curve(data, "tail_rate") * maxf(0.0, n - _curve(data, "tail_start"))


## Group count multiplier at wave `n`; stays below `count_ceil`.
static func count_scale(n: int, data := GameData.endless()) -> float:
	return _rise(data, maxi(n, 1), "count_ceil", "count_half")


## Spider damage multiplier at wave `n`; stays below `dmg_ceil`.
static func dmg_mul(n: int, data := GameData.endless()) -> float:
	return _rise(data, maxi(n, 1), "dmg_ceil", "dmg_half")


## Extra HP multiplier for the Widow alone at wave `n`; grows with each visit.
static func boss_hp(n: int, data := GameData.endless()) -> float:
	var visit := maxi(1, floori(float(n) / int(data["boss_interval"])))
	return _curve(data, "boss_first") + _curve(data, "boss_step") * (visit - 1)


## The `game.enemy_scale` value for wave `n`. Speed never scales (F5).
static func scale(n: int) -> Dictionary:
	return {"hp": hp_mul(n), "dmg": dmg_mul(n), "speed": 1.0, "boss_hp": boss_hp(n)}


static func is_boss_wave(n: int, data := GameData.endless()) -> bool:
	return n > 0 and n % int(data["boss_interval"]) == 0


## Wave `n` of the run seeded with `seed`, in the shape `WaveRunner` reads, plus
## the shape id. Returns `{}` for `n < 1` or when endless data is unavailable.
static func compose(n: int, seed: int) -> Dictionary:
	var data := GameData.endless()
	if n < 1 or data.is_empty():
		push_error("Endless.compose(%d): %s" % [n,
			GameData.endless_error if data.is_empty() else "waves start at 1"])
		return {}
	var shape := pick(data, n, seed)
	var scaled := count_scale(n)
	var groups: Array = []
	for g in shape["groups"]:
		groups.append({"type": String(g["type"]),
			"count": clampi(roundi(g["count"] * scaled), 1, g["max_count"])})
	return {
		"shape": String(shape["id"]),
		"groups": groups,
		"gates": (shape["gates"] as Array).duplicate(),
		"interval": float(shape.get("interval", data["spawn_interval"])),
		"subtitle": String(shape["line"]),
	}


static func _curve(data: Dictionary, key: String) -> float:
	return float(data["curve"][key])


## The decelerating rise from 1 toward `ceil_key` that F1-F3 share.
static func _rise(data: Dictionary, n: int, ceil_key: String, half_key: String) -> float:
	return 1.0 + (_curve(data, ceil_key) - 1.0) * (n - 1) / (_curve(data, half_key) + n - 1)


## The shape wave `n` of the run seeded with `seed` uses.
static func pick(data: Dictionary, n: int, seed: int) -> Dictionary:
	if not is_same(data, _data) or seed != _seed:
		_data = data
		_seed = seed
		_rng.seed = seed
		_picks = []
	while _picks.size() < n:
		var wave := _picks.size() + 1
		var pool := _pool(data, wave)
		# No immediate repeat, unless it is the only choice (E1).
		if wave > 1 and pool.size() > 1:
			pool.erase(_picks[wave - 2])
		_picks.append(pool[_rng.randi() % pool.size()])
	return _picks[n - 1]


## Shapes wave `n` may draw from; never empty.
static func _pool(data: Dictionary, n: int) -> Array:
	var shapes: Array = data["shapes"]
	var boss := is_boss_wave(n, data)
	var pool := _in_band(shapes, n, boss)
	if pool.is_empty() and boss:
		push_warning("endless: no boss shape for wave %d" % n)  # E4
		pool = _in_band(shapes, n, false)
	if not pool.is_empty():
		return pool
	# E3: the nearest band below, then above, then the first shape in the file.
	var below := 0
	var above := 0
	for s in shapes:
		if s.get("boss", false):
			continue
		var last: int = s.get("max_wave", n)
		if last < n:
			below = maxi(below, last)
		if s["min_wave"] > n and (above == 0 or s["min_wave"] < above):
			above = s["min_wave"]
	if below > 0:
		return _in_band(shapes, below, false)
	if above > 0:
		return _in_band(shapes, above, false)
	return [shapes[0]]


static func _in_band(shapes: Array, n: int, boss: bool) -> Array:
	return shapes.filter(func(s: Dictionary) -> bool:
		return s.get("boss", false) == boss and s["min_wave"] <= n and n <= s.get("max_wave", n))
