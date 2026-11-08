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


static func build_waves(n: int, cycle: int = 1) -> Array:
	GameData.ensure_loaded()
	var out: Array = []
	for wave in GameData.waves:
		var groups: Array = []
		for g in wave["groups"]:
			var count := _group_count(g, n, cycle)
			if count > 0:
				groups.append({"type": String(g["type"]), "count": count})
		out.append({
			"groups": groups,
			"gates": wave["gates"],
			"interval": float(wave["interval"]),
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
	var final := waveIndex == waves.size()
	game.show_banner("THE FINAL WAVE" if final else "WAVE %d" % waveIndex,
		wave_subtitle(wave["groups"]), 2.5)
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


func wave_subtitle(groups: Array) -> String:
	var counts := {}
	for g in groups:
		counts[g["type"]] = counts.get(g["type"], 0) + g["count"]
	var bits: Array[String] = []
	if counts.get("crawler", 0) > 0:
		bits.append("%d CRAWLERS" % counts["crawler"])
	if counts.get("runner", 0) > 0:
		bits.append("%d SKITTERERS" % counts["runner"])
	if counts.get("armored", 0) > 0:
		bits.append("%d CARAPACES" % counts["armored"])
	if counts.get("boss", 0) > 0:
		bits.append("THE WIDOW")
	return " · ".join(bits)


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
		if spawnTimer <= 0.0 and not queue.is_empty():
			var type: String = queue.pop_front()
			var gates: Array = waveGates
			var gate_idx: int = gates[gateCursor % gates.size()]
			gateCursor += 1
			Enemies.spawn(game, type, gate_idx)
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
			var next: Dictionary = waves[waveIndex]
			game.show_banner("A MOMENT TO BREATHE",
				"NEXT: %s" % wave_subtitle(next["groups"]), 3.4)
			game.toast("REPAIR DEFENSES (E) BEFORE THE NEXT WAVE", Palette.C["cream2"], 3.5)
