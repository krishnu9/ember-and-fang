extends Node
## Headless Long Night simulator (the-long-night, story 007).
##
##   ./run.sh --headless res://tests/endless_sim.tscn -- --seeds=25 --first-seed=1 \
##       --policy=active --max-wave=100 --set=curve.hp_half=30,boss_interval=10 \
##       --set-shape=widow_walks.groups.1.count=2
##
## `--set` and `--set-shape` override the loaded endless table in memory only.
## The day and the night are played by `balance_sim.gd`; the camp is played here.

const STEP := 0.05
const STALL_SECONDS := 400.0
const BERRY_RESERVE := 6
## `balance_sim` slot anchors and the defenses put on them, in the order bought.
const SLOTS := [5, 4, 2, 3, 0, 1, 6]
const KINDS := ["arrow", "bramble", "brazier", "arrow", "brazier", "arrow", "bramble"]

var sim := BalanceSim.new()


func _ready() -> void:
	SaveGame.suspended = true
	SaveGame.tutorial_done = true
	Audio.muted = true
	var opts := {"seeds": "25", "first-seed": "1", "policy": "active", "max-wave": "100"}
	var overrides: Array = []
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		if pair.size() < 2:
			continue
		if pair[0] in ["set", "set-shape"]:
			for item in pair[1].split(",", false):
				overrides.append([pair[0], item])
		else:
			opts[pair[0]] = pair[1]
	GameData.ensure_loaded()
	if GameData.endless().is_empty() or not overrides.all(_override):
		push_error("endless_sim: cannot start. %s" % GameData.endless_error)
		get_tree().quit(1)
		return

	var runs: Array = []
	for i in range(int(opts["seeds"])):
		var run := _run(int(opts["first-seed"]) + i, opts["policy"], int(opts["max-wave"]))
		if run.is_empty():
			get_tree().quit(1)
			return
		runs.append(run)
	_summary(runs)
	sim.free()
	get_tree().quit()


## Apply one `path=value` override. False when the path names no number.
func _override(entry: Array) -> bool:
	var pair: PackedStringArray = String(entry[1]).split("=")
	var path := Array(pair[0].split("."))
	var node: Variant = GameData.endless()
	if entry[0] == "set-shape":
		var id: String = path.pop_front()
		var found: Array = node["shapes"].filter(func(s: Dictionary) -> bool: return s["id"] == id)
		node = null if found.is_empty() else found[0]
	var key: Variant = null
	for i in range(path.size()):
		if node is Array and String(path[i]).is_valid_int() and int(path[i]) < node.size():
			key = int(path[i])
		elif node is Dictionary and node.has(path[i]):
			key = path[i]
		else:
			node = null
			break
		if i < path.size() - 1:
			node = node[key]
	if node == null or key == null or pair.size() != 2 or not pair[1].is_valid_float() \
			or not typeof(node[key]) in [TYPE_INT, TYPE_FLOAT]:
		push_error("endless_sim: bad override %s" % entry[1])
		return false
	node[key] = int(pair[1]) if typeof(node[key]) == TYPE_INT and pair[1].is_valid_int() \
		else float(pair[1])
	return true


func _run(seed_value: int, policy: String, max_wave: int) -> Dictionary:
	var active := policy == "active"
	seed(seed_value)
	var game := Game.new()
	# Game.new() consumes RNG; reseed so the run depends only on the seed.
	seed(seed_value)
	game.input_enabled = false
	game.start_run("endless")
	if active:
		sim._run_day(game, 1)

	var tents: Array = []
	var cleared := 0
	var stall := 0.0
	var repair_cd := 0.0
	var end := "died"
	while game.phase != "gameover":
		if game.waves_cleared() > cleared:
			cleared = game.waves_cleared()
			stall = 0.0
		if cleared >= max_wave:
			end = "cap"
			break
		if stall >= STALL_SECONDS:
			end = "stall"
			break
		if game.phase == "camp":
			tents.append(roundi(game.world.tent.hp))
			if active:
				_camp(game)
			game.leave_camp()
			if game.phase != "night":
				push_error("endless_sim: seed %d is stuck in camp" % seed_value)
				return {}
			continue
		if active and game.phase == "dusk":
			game.begin_night()
		elif active and game.phase == "night":
			sim._combat_policy(game)
			repair_cd -= STEP
			if repair_cd <= 0.0:
				repair_cd = 2.0
				sim._try_repairs(game)
		game.update(STEP)
		if game.phase == "night":
			stall += STEP
	cleared = maxi(cleared, game.waves_cleared())

	var marks := 0
	for id in game.marks:
		marks += int(game.marks[id])
	print("RUN seed=%d cleared=%d end=%s seconds=%d tent@camps=%s towers=%d marks=%d" % [
		seed_value, cleared, end, roundi(game.time),
		",".join(tents.map(func(hp: int) -> String: return str(hp))) if tents else "-",
		game.slots_used(), marks])
	return {"cleared": cleared, "end": end, "camped": not tents.is_empty()}


## One camp as a sensible mid-skill player, through the game's own APIs and prices.
func _camp(game: Game) -> void:
	if game.slots_total < int(GameData.difficulty().get("slots", {}).get("max", 5)):
		game.take_gift("camp")
	elif not game.take_gift("mark"):
		game.take_gift("supplies")
	game.menu = null
	_trade(game)
	_buy_mark(game)
	sim._try_repairs(game)
	while game.world.tent.hp < game.world.tent.maxHp * 0.7 \
			and sim._camp_action(game, "PATCH THE TENT"):
		pass
	for slot in SLOTS:
		var kind: String = KINDS[game.slots_used() % KINDS.size()]
		if game.has_free_slot() and sim._find_pad_for_slot(game, slot) == null \
				and TowerData.can_afford(game.resources, TowerData.DEFS[kind]["cost"]):
			game.try_place_build(kind, sim._slot_spot(game, slot))
	# Lowest levels first.
	for level in [1, 2]:
		for pad in game.world.pads:
			if pad.tower != null and not pad.tower.broken and pad.tower.level == level:
				Towers.upgrade(game, pad)
	for label in ["REINFORCE TENT", "STOKE THE CAMPFIRE", "SHARPEN THE BLADE", "REINFORCE ARMOR"]:
		sim._camp_action(game, label)


## Turn surplus into whatever is short. Each pair of thresholds is far enough
## apart that no trade undoes another.
func _trade(game: Game) -> void:
	var trades: Array = GameData.merchant()["trades"]
	var stock: Dictionary = game.resources
	while stock["berries"] < BERRY_RESERVE and stock["wood"] >= 20:
		game.do_trade(trades[0])
	while stock["herbs"] < 4 and stock["stone"] >= 20:
		game.do_trade(trades[1])
	while stock["herbs"] > 8 and stock["wood"] < 30:
		game.do_trade(trades[2])
	while stock["berries"] > BERRY_RESERVE * 2 and stock["stone"] < 24:
		game.do_trade(trades[3])


## One mark from the shelf by `MARK_PRIORITY`, never eating into the healing berries.
func _buy_mark(game: Game) -> void:
	game.ensure_merchant_offers()
	for id in BalanceSim.MARK_PRIORITY:
		if not game.mark_purchase_available():
			return
		var price := game.mark_price(id)
		if game.merchant_offers.has(id) and TowerData.can_afford(game.resources, price) \
				and game.resources["berries"] - int(price.get("berries", 0)) >= BERRY_RESERVE \
				and FangMarks.stacks(game.marks, id) < FangMarks.max_stacks(id):
			game.buy_mark(id)


func _summary(runs: Array) -> void:
	var waves: Array = runs.map(func(r: Dictionary) -> int: return r["cleared"])
	waves.sort()
	var n := maxi(runs.size(), 1)
	var deaths := {}
	for r in runs:
		if r["end"] == "died":
			deaths[r["cleared"] + 1] = int(deaths.get(r["cleared"] + 1, 0)) + 1
	deaths.sort()
	# Nearest-rank percentile.
	var at := func(p: float) -> int:
		return waves[clampi(ceili(p * waves.size()) - 1, 0, waves.size() - 1)] if waves else 0
	print("SUMMARY runs=%d reached_camp1=%d%% median=%d p10=%d p90=%d in_18_36=%d%% cap=%d stall=%d deaths_by_wave=%s" % [
		runs.size(),
		roundi(100.0 * runs.filter(func(r: Dictionary) -> bool: return r["camped"]).size() / n),
		at.call(0.5), at.call(0.1), at.call(0.9),
		roundi(100.0 * waves.filter(func(w: int) -> bool: return w >= 18 and w <= 36).size() / n),
		runs.filter(func(r: Dictionary) -> bool: return r["end"] == "cap").size(),
		runs.filter(func(r: Dictionary) -> bool: return r["end"] == "stall").size(),
		JSON.stringify(deaths, "", false)])
