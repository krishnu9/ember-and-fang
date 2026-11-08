class_name BalanceSim
extends Node
## Headless balance harness.
##
##   ./run.sh --headless res://tests/balance_sim.tscn
##
## Drives the real Game/WaveRunner/Enemies/Towers code with input disabled and
## a fixed build policy, so runs are comparable. It measures *combat* difficulty,
## not the economy: the policy is given unlimited materials on purpose.

const MAX_NIGHTS := 5
const STEP := 0.05
const NIGHT_TIMEOUT := 240.0

## A plausible human build, by night. Actions: ["build", type, pad] or
## ["upgrade", pad].
## Pads: 0 east, 1 south-east, 2 south, 3 south-west, 4 west, 5 north, 6 north-east.
## Night 1 waves arrive north/west, so the first towers cover those lanes.
const POLICY := {
	1: [["build", "arrow", 5], ["build", "bramble", 4]],
	2: [["upgrade", 5], ["build", "arrow", 2], ["build", "bramble", 0]],
	3: [["upgrade", 5], ["upgrade", 4], ["build", "brazier", 6]],
	4: [["upgrade", 2], ["build", "brazier", 3], ["build", "lantern", 1]],
	5: [["upgrade", 6], ["upgrade", 0], ["upgrade", 2]],
}


func _ready() -> void:
	var seeds := 200
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = int(arg.split("=")[1])
	var report := run_suite(seeds)
	print_report(report)
	get_tree().quit(0)


## Run `seed_count` simulations and aggregate per-night outcomes.
func run_suite(seed_count: int) -> Dictionary:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = true
	var nights := {}
	for n in range(1, MAX_NIGHTS + 1):
		nights[n] = {"runs": 0, "survived": 0, "tent_hp": 0.0, "time": 0.0, "wave": 0}
	for s in range(seed_count):
		var runs := run_one(1000 + s)
		for r in runs:
			var row: Dictionary = nights[r["night"]]
			row["runs"] += 1
			if r["survived"]:
				row["survived"] += 1
				row["tent_hp"] += r["tent_hp"]
				row["time"] += r["time"]
			row["wave"] += r["wave"]
	SaveGame.suspended = was_suspended
	return {"seeds": seed_count, "nights": nights}


## One full run. Returns one row per night reached, stopping at a loss.
func run_one(seed_value: int) -> Array:
	seed(seed_value)
	var game := Game.new()
	# Game.new() bakes the title world and consumes RNG; reset so the run itself
	# depends only on the seed, not on what ran before it.
	seed(seed_value)
	# Audio synthesis draws from the global RNG and its caches vary between runs;
	# mute it so a seed alone determines the simulation.
	var was_muted: bool = Audio.muted
	Audio.muted = true
	game.input_enabled = false
	game.start_run()
	var out: Array = []
	for night in range(1, MAX_NIGHTS + 1):
		_apply_policy(game, night)
		var row := _run_night(game, night)
		out.append(row)
		if not row["survived"]:
			break
	Audio.muted = was_muted
	return out


func _apply_policy(game: Game, night: int) -> void:
	# Combat balance only: the policy may build whatever it plans to.
	game.resources = {"wood": 999, "stone": 999, "berries": 999, "herbs": 999}
	for action in POLICY.get(night, []):
		if action[0] == "build":
			var pad = game.world.pads[int(action[2])]
			if pad.tower == null:
				Towers.create(game, String(action[1]), pad)
		elif action[0] == "upgrade":
			var pad = game.world.pads[int(action[1])]
			if pad.tower != null and pad.tower.broken:
				Towers.repair(game, pad)
			elif pad.tower != null:
				Towers.upgrade(game, pad)
	for pad in game.world.pads:
		if pad.tower != null and pad.tower.broken:
			Towers.repair(game, pad)


func _run_night(game: Game, night: int) -> Dictionary:
	game.day = night
	game.phase = "dusk"
	game.begin_night()
	var elapsed := 0.0
	while game.phase == "night" and elapsed < NIGHT_TIMEOUT:
		autopilot(game)
		game.update(STEP)
		elapsed += STEP
	var survived := game.phase != "gameover"
	var wave := 0
	if game.waveRunner != null:
		wave = int(game.waveRunner.waveIndex)
	return {
		"night": night,
		"survived": survived,
		"tent_hp": game.world.tent.hp,
		"time": elapsed,
		"wave": wave,
		"kills": int(game.stats.get("kills", 0)),
	}


## A fixed, honest policy: bite and bark whatever is closest to Sir Pip.
## Movement is left out (input is disabled); this measures a stationary dog.
func autopilot(game: Game) -> void:
	var dog = game.dog
	if not dog.alive:
		return
	var target = null
	var best := INF
	for e in game.enemies:
		if e.dead:
			continue
		var d := Util.dist(dog.x, dog.y, e.x, e.y)
		if d < best:
			best = d
			target = e
	if target == null:
		return
	game.mouse["inside"] = true
	game.mouse["x"] = target.x
	game.mouse["y"] = target.y
	# Close the distance like an engaged player would. Input stays disabled, so
	# movement is applied directly through the same collision helper.
	if best > 20.0:
		var dir := Vector2(target.x - dog.x, target.y - dog.y).normalized()
		Util.move_circle(dog, dir.x * dog.speed * STEP, dir.y * dog.speed * STEP,
			game.world.colliders, WorldLayout.BOUNDS)
	if dog.biteCd <= 0.0:
		dog.try_bite(game)
	if dog.barkCd <= 0.0 and best < 55.0:
		dog.try_bark(game)
	# A real player heals when low; the policy has berries to spend.
	if dog.healCd <= 0.0 and dog.hp < dog.effective_max_hp(game) * 0.45:
		dog.eat_berry(game)


func print_report(report: Dictionary) -> void:
	var nights: Dictionary = report["nights"]
	print("== Ember & Fang balance report ==")
	print("seeds: %d" % report["seeds"])
	print("night | runs | survival | avg tent hp | avg time | avg wave")
	for n in range(1, MAX_NIGHTS + 1):
		var row: Dictionary = nights[n]
		if row["runs"] == 0:
			continue
		var surv := float(row["survived"]) / float(row["runs"]) * 100.0
		var hp := 0.0
		var time := 0.0
		if row["survived"] > 0:
			hp = row["tent_hp"] / row["survived"]
			time = row["time"] / row["survived"]
		print("%5d | %4d | %7.1f%% | %11.1f | %8.1fs | %8.2f" % [
			n, row["runs"], surv, hp, time, float(row["wave"]) / row["runs"]])
	var prev := -1.0
	for n in range(1, MAX_NIGHTS + 1):
		var row: Dictionary = nights[n]
		if row["runs"] == 0:
			continue
		var surv := float(row["survived"]) / float(row["runs"]) * 100.0
		if prev >= 0.0 and prev - surv > 25.0:
			print("FLAG: night %d drops %.1f points vs night %d" % [n, prev - surv, n - 1])
		prev = surv

