class_name WaveRunner
extends RefCounted
## Night wave scheduling (waves.js).

var day: int
var waves: Array
var waveIndex: int = 0
var state: String = "intermission"
var timer: float = 3.2
var queue: Array = []
var spawnTimer: float = 0.0
var gateCursor: int = 0
var done: bool = false
var waveGates: Array = [0, 2]
var waveInterval: float = 0.8
var first: bool = true


func _init(p_day: int, p_cycle: int = 1) -> void:
	day = p_day
	waves = build_waves(p_day, p_cycle)


## Resolve every wave for one night. A wave may name a second gate set
## (`gates_late`) that replaces `gates` from its `min_night` onward, and
## `waves.night_1_2_scale` scales the ordinary groups on nights 1-2 (never the
## Widow's group). `start_wave` therefore keeps reading one `gates` array.
static func build_waves(n: int, cycle: int = 1) -> Array:
	GameData.ensure_loaded()
	var night_scale := 1.0
	if n <= 2:
		night_scale = float(GameData.waves_config().get("night_1_2_scale", 1.0))
	var out: Array = []
	for wave in GameData.waves:
		var gates: Array = wave["gates"]
		if wave.has("gates_late") and n >= int(wave.get("min_night", 0)):
			gates = wave["gates_late"]
		var groups: Array = []
		for g in wave["groups"]:
			var count := _group_count(g, n, cycle)
			if n <= 2 and String(g["type"]) != "boss":
				count = roundi(float(count) * night_scale)
			if count > 0:
				groups.append({"type": String(g["type"]), "count": count})
		out.append({
			"groups": groups,
			"gates": gates,
			"interval": float(wave["interval"]),
			"subtitle": String(wave.get("subtitle", "")),
		})
	return out


## Evaluate one group spec for a given night. Specs live in data/waves.json:
## `base + per_night*n`, or `fixed`, or `every` (1 when n divides evenly).
## `early` lets a late-night type arrive a night earlier per cycle, and
## `cycle_add` thickens it without touching cycle 1.
static func _group_count(g: Dictionary, n: int, cycle: int = 1) -> int:
	var gate_n := n
	if bool(g.get("early", false)):
		gate_n = n + maxi(0, cycle - 1)
	if g.has("every"):
		return 1 if gate_n % int(g["every"]) == 0 else 0
	if int(g.get("min_night", 0)) > gate_n:
		return 0
	var count := 0.0
	if g.has("fixed"):
		count = float(g["fixed"])
	else:
		count = float(g.get("base", 0)) + float(g.get("per_night", 0)) * float(n)
		if bool(g.get("floor", false)):
			count = floor(count)
	count += float(g.get("cycle_add", 0)) * float(maxi(0, cycle - 1))
	return maxi(int(g.get("min", 0)), int(count))


static func _interleave(groups: Array) -> Array:
	var queues: Array = []
	for g in groups:
		var q: Array = []
		for _i in range(g["count"]):
			q.append(g["type"])
		queues.append(q)
	var out: Array = []
	var added := true
	while added:
		added = false
		for q in queues:
			if not q.is_empty():
				out.append(q.pop_front())
				added = true
	return out


func wave_number() -> int:
	if state == "spawning" or state == "waiting":
		return waveIndex
	return mini(waves.size(), waveIndex + 1)


func total_waves() -> int:
	return waves.size()


func finished() -> bool:
	return done


func start_wave(game) -> void:
	var wave: Dictionary = waves[waveIndex]
	queue = _interleave(wave["groups"])
	spawnTimer = 0.3 if first else 0.6
	state = "spawning"
	gateCursor = 0
	waveGates = wave["gates"]
	waveInterval = wave["interval"]
	waveIndex += 1
	PlayLog.event("wave_start", {"wave": waveIndex, "of": waves.size(),
		"bodies": queue.size(), "gates": wave["gates"]})
	var final := waveIndex == waves.size()
	var number := waveIndex
	if game.mode == "endless":
		# Set before the first spawn; summons and splitter children read it too.
		number = game.wave_offset + waveIndex
		game.enemy_scale = Endless.scale(number)
		final = false
	game.show_banner("THE FINAL WAVE" if final else "WAVE %d" % number,
		wave_flavor(wave), 2.0)
	Audio.sfx("wave")
	for gate_idx in wave["gates"]:
		var gate: Dictionary = game.world.gates[gate_idx]
		Particles.spawn_particles(game, gate["x"], gate["y"], 12, {
			"colors": [Palette.C["green3"], Palette.C["green2"], Palette.C["brown2"]],
			"speed": 30,
			"gravity": -25,
			"life": 1.0,
			"type": "dust",
		})


## The wave's atmosphere line from `data/waves.json`. No enemy is ever counted:
## what arrives is meant to be a surprise, so the banner names a mood instead.
func wave_flavor(wave: Dictionary) -> String:
	return String(wave.get("subtitle", ""))


func update(game, dt: float) -> void:
	if done:
		return

	if state == "intermission":
		timer -= dt
		if timer <= 0.0:
			if waveIndex >= waves.size():
				done = true
				game.night_cleared()
				return
			start_wave(game)
			first = false
		return

	if state == "spawning":
		spawnTimer -= dt
		# The Long Night holds a due spawn while the field is full; nothing is dropped.
		var crowded: bool = game.mode == "endless" \
			and Enemies.live_count(game) >= int(GameData.endless().get("live_cap", 40))
		if spawnTimer <= 0.0 and not queue.is_empty() and not crowded:
			var type: String = queue.pop_front()
			var gates: Array = waveGates
			var gate_idx: int = gates[gateCursor % gates.size()]
			gateCursor += 1
			Enemies.spawn(game, type, gate_idx)
			game.stats["spawned"] = int(game.stats.get("spawned", 0)) + 1
			spawnTimer = 1.8 if type == "boss" else waveInterval
		if queue.is_empty():
			state = "waiting"
			timer = 0.4
		return

	if state == "waiting":
		timer -= dt
		if timer > 0.0:
			return
		var any_alive := false
		for e in game.enemies:
			if not e.dead:
				any_alive = true
				break
		if any_alive:
			timer = 0.4
			return
		if waveIndex >= waves.size():
			done = true
			state = "done"
			game.night_cleared()
		else:
			state = "intermission"
			timer = 7.0
			PlayLog.event("wave_clear", {"wave": waveIndex, "of": waves.size()})
			# The watch's last wave is recorded by `make_camp`.
			if game.mode == "endless":
				SaveGame.save_best_wave(game.waves_cleared())
