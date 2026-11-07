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


func _init(p_day: int) -> void:
	day = p_day
	waves = build_waves(p_day)


static func build_waves(n: int) -> Array:
	var armored := maxi(0, n - 1)
	var boss := 1 if n % 5 == 0 else 0
	var wave1_groups: Array = [{"type": "crawler", "count": 3 + n}]
	if n >= 3:
		wave1_groups.append({"type": "runner", "count": 2})

	var wave2_groups: Array = [{"type": "crawler", "count": 4 + n}]
	if n >= 2:
		wave2_groups.append({"type": "runner", "count": 1 + int(floor(n * 0.4))})

	var wave3_groups: Array = [
		{"type": "crawler", "count": 5 + n},
		{"type": "runner", "count": 1 + n if n >= 2 else 0},
	]
	if armored > 0:
		wave3_groups.append({"type": "armored", "count": armored})
	if boss > 0:
		wave3_groups.append({"type": "boss", "count": 1})

	return [
		{"groups": wave1_groups, "gates": [0, 2], "interval": 0.85},
		{"groups": wave2_groups, "gates": [1, 3], "interval": 0.75},
		{"groups": wave3_groups, "gates": [0, 1, 2, 3], "interval": 0.7},
	]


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
			game.toast("REPAIR OR UPGRADE (E) BEFORE THE NEXT WAVE", Palette.C["cream2"], 3.5)
