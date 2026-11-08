class_name BalanceSim
extends Node
## Headless balance harness.
##
##   ./run.sh --headless res://tests/balance_sim.tscn -- --seeds=200
##
## Two policies drive the real Game / WaveRunner / Enemies / Towers / economy
## code, so the report measures the game a player actually meets:
##
##   ACTIVE   gathers with Sir Pip, takes Rowan's orders, builds and upgrades
##            through `Game.try_build`, patches the camp, and kites, bites,
##            barks, dashes and eats berries at night.
##   PASSIVE  stands still and builds nothing. Its survival is the floor: if
##            "wait at spawn" clears nights, the game is not asking anything.
##
## A run covers three cycles (15 nights), so per-cycle scaling shows up.

const STEP := 0.05
const NIGHT_TIMEOUT := 240.0
const MAX_CYCLES := 3

## What the active player tries to have standing, by night within a cycle. The
## list repeats each cycle because the boundary salvages every tower.
## Pads: 0 east, 1 south-east, 2 south, 3 south-west, 4 west, 5 north, 6 north-east.
const BUILD_ORDER := {
	1: [["build", "arrow", 5], ["build", "bramble", 4]],
	2: [["upgrade", 5, 2], ["upgrade", 4, 2]],
	3: [["build", "brazier", 2]],
	4: [["upgrade", 2, 2], ["build", "arrow", 0]],
	5: [["build", "brazier", 3], ["upgrade", 5, 3]],
}

## From cycle 2 the player already carries five build slots, so the same plan
## would leave two pads empty against stronger waves. Spend them.
const BUILD_ORDER_LATE := {
	1: [["build", "arrow", 5], ["build", "bramble", 4], ["build", "brazier", 2]],
	2: [["upgrade", 5, 2], ["build", "brazier", 3]],
	3: [["build", "arrow", 0], ["upgrade", 4, 2], ["upgrade", 2, 2]],
	4: [["upgrade", 0, 2], ["upgrade", 5, 3], ["upgrade", 3, 2]],
	5: [["upgrade", 2, 3], ["upgrade", 4, 3], ["upgrade", 0, 3]],
}

const ROWAN_ORDERS := ["gather", "fortify", "scout", "rest", "gather"]

var verbose: bool = false


func _ready() -> void:
	var seeds := 50
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = int(arg.split("=")[1])
		elif arg == "--verbose":
			verbose = true
	var report := run_suite(seeds)
	print_report(report)
	get_tree().quit(0)


## Run both policies over `seed_count` worlds and aggregate per global night.
func run_suite(seed_count: int) -> Dictionary:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = true
	var total := MAX_CYCLES * 5
	var report := {
		"seeds": seed_count,
		"active": _empty_nights(total),
		"passive": _empty_nights(total),
	}
	for s in range(seed_count):
		_collect(report["active"], run_one(1000 + s, "active"))
		_collect(report["passive"], run_one(1000 + s, "passive"))
	SaveGame.suspended = was_suspended
	return report


func _empty_nights(total: int) -> Dictionary:
	var nights := {}
	for n in range(1, total + 1):
		nights[n] = {
			"runs": 0, "survived": 0, "tent_hp": 0.0, "time": 0.0,
			"wave": 0, "towers": 0, "resources": 0,
		}
	return nights


func _collect(nights: Dictionary, rows: Array) -> void:
	for r in rows:
		var row: Dictionary = nights[r["night"]]
		row["runs"] += 1
		if r["survived"]:
			row["survived"] += 1
			row["tent_hp"] += r["tent_hp"]
			row["time"] += r["time"]
		row["wave"] += r["wave"]
		row["towers"] += r["towers"]
		row["resources"] += r["wood"] + r["stone"]


## One full run under `policy` ("active" or "passive"). Returns one row per
## night reached, stopping at the first night the camp does not survive.
func run_one(seed_value: int, policy: String = "active") -> Array:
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
	while out.size() < MAX_CYCLES * 5:
		var night_in_cycle: int = game.day
		if policy == "active":
			_run_day(game, night_in_cycle)
			if game.phase == "dusk":
				game.begin_night()
			elif game.phase != "night":
				break
		else:
			game.phase = "dusk"
			game.begin_night()

		var row := _run_night(game, policy)
		row["night"] = (game.cycle - 1) * 5 + night_in_cycle
		row["cycle"] = game.cycle
		row["night_in_cycle"] = night_in_cycle
		out.append(row)
		if verbose:
			print("seed %d  cycle %d  night %d/%d  %s  towers %d  stock %dw/%ds/%db/%dh  hp %.0f  wave %d" % [
				seed_value, int(row["cycle"]), night_in_cycle, 5,
				"SURVIVED" if row["survived"] else "LOST",
				int(row["towers"]), int(row["wood"]), int(row["stone"]),
				int(row["berries"]), int(row["herbs"]), float(row["tent_hp"]),
				int(row["wave"])])
		if not row["survived"]:
			break
		game.finish_dawn()

	Audio.muted = was_muted
	return out


## Spend the day like an engaged player: gather everything reachable, put the
## planned defenses up as soon as they are affordable, and improve the camp.
func _run_day(game: Game, night_in_cycle: int) -> void:
	_assign_rowan(game, night_in_cycle)
	var target = null
	var hold := 0.0
	var build_cd := 0.0
	var elapsed := 0.0
	var stuck := 0.0
	var side_timer := 0.0
	var last_x := game.dog.x
	var last_y := game.dog.y
	var side := 1.0
	while game.phase == "day" and elapsed < game.dayLength + 2.0:
		if game.menu != null:
			game.close_menu()

		# Walk to a charged node the plan still needs, and tap it.
		target = _nearest_node(game, target, night_in_cycle)
		if target != null:
			var d := Util.dist(game.dog.x, game.dog.y, target.x, target.y - 4.0)
			# Harvest from the edge of the real prompt radius (wood 32, stone 27,
			# berries/herbs 24), so decorative colliders cannot pin the policy.
			var reach := 30.0 if target.type == "wood" else (26.0 if target.type == "stone" else 22.0)
			if d > reach:
				# Straight-line navigation, with a sidestep when a decorative
				# collider wedges the dog: a human walks around the tree.
				if Util.dist(game.dog.x, game.dog.y, last_x, last_y) < 0.4:
					stuck += STEP
				else:
					stuck = 0.0
				last_x = game.dog.x
				last_y = game.dog.y
				var dir := Vector2(target.x - game.dog.x, target.y - 4.0 - game.dog.y).normalized()
				if stuck > 0.35:
					stuck = 0.0
					side = -side
					side_timer = 0.6
				if side_timer > 0.0:
					side_timer -= STEP
					dir = Vector2(-dir.y, dir.x) * side
				Util.move_circle(game.dog, dir.x * game.dog.speed * STEP,
					dir.y * game.dog.speed * STEP, game.world.colliders, WorldLayout.BOUNDS)
				hold = 0.0
			else:
				hold += STEP
				var duration := 0.8 if target.type == "wood" else 0.65
				if hold >= duration:
					game.harvest(target)
					hold = 0.0
					target = null

		# Spending is deliberate rather than instant: a human decides every few
		# seconds, and that is enough for the costs to bind early on.
		build_cd -= STEP
		if build_cd <= 0.0:
			build_cd = 2.0
			# Missing towers first, then levels, then camp work with what is left.
			_apply_builds(game, night_in_cycle)
			_apply_upgrades(game, night_in_cycle)
			if _plan_done(game, night_in_cycle):
				_apply_camp_upgrades(game)

		game.update(STEP)
		elapsed += STEP
	if verbose:
		print("  day %d end  %.1fs  gathered %d  %s  camp %s  pads %s" % [
			game.day, elapsed, int(game.stats.get("gathered", 0)),
			game.resources, game.upgrades, _tower_summary(game)])


func _tower_summary(game: Game) -> String:
	var parts: Array = []
	for i in range(game.world.pads.size()):
		var tower = game.world.pads[i].tower
		if tower != null:
			parts.append("%d:%s L%d" % [i, tower.type, tower.level])
	return ", ".join(parts)


func _assign_rowan(game: Game, night_in_cycle: int) -> void:
	var order := String(ROWAN_ORDERS[(night_in_cycle - 1) % ROWAN_ORDERS.size()])
	game.open_rowan_menu()
	for i in range(game.menu["options"].size()):
		var opt: Dictionary = game.menu["options"][i]
		if opt.has("action") and String(opt["label"]) == order.to_upper():
			game.execute_menu_option(i)
			return
	game.close_menu()


## The materials today's plan still needs. Gathering follows this rather than
## the nearest shiny thing, which is what an engaged player would do.
func _plan_needs(game: Game, night_in_cycle: int) -> Dictionary:
	var needs := {}
	for action in _build_plan(game, night_in_cycle):
		if action[0] == "build":
			if game.world.pads[int(action[2])].tower != null:
				continue
			_add_cost(needs, TowerData.DEFS[String(action[1])]["cost"])
		else:
			var tower = game.world.pads[int(action[1])].tower
			if tower == null or tower.level >= int(action[2]):
				continue
			var cost = Towers.get_upgrade_cost(tower)
			if cost != null:
				_add_cost(needs, cost)
	return needs


func _add_cost(needs: Dictionary, cost: Dictionary) -> void:
	for key in cost.keys():
		needs[key] = int(needs.get(key, 0)) + int(cost[key])


func _nearest_node(game: Game, current, night_in_cycle: int):
	if current != null and current.charges > 0:
		return current
	var needs := _plan_needs(game, night_in_cycle)
	var best = null
	var best_d := INF
	var best_priority := -INF
	for node in game.world.nodes:
		if node.charges <= 0:
			continue
		# A needed type with the largest remaining shortfall wins; once the plan
		# is satisfied every node scores the same and nearest takes over.
		var priority := 0.0
		if needs.has(node.type):
			priority = float(needs[node.type]) - float(game.resources.get(node.type, 0))
		var d := Util.dist(game.dog.x, game.dog.y, node.x, node.y - 4.0)
		if priority > best_priority or (is_equal_approx(priority, best_priority) and d < best_d):
			best_priority = priority
			best_d = d
			best = node
	return best


func _build_plan(game: Game, night_in_cycle: int) -> Array:
	var table: Dictionary = BUILD_ORDER_LATE if game.cycle >= 2 else BUILD_ORDER
	return table.get(night_in_cycle, [])


func _apply_builds(game: Game, night_in_cycle: int) -> void:
	for action in _build_plan(game, night_in_cycle):
		if action[0] != "build":
			continue
		var pad = game.world.pads[int(action[2])]
		if pad.tower == null:
			game.try_build(String(action[1]), pad)


func _apply_upgrades(game: Game, night_in_cycle: int) -> void:
	for action in _build_plan(game, night_in_cycle):
		if action[0] != "upgrade":
			continue
		var pad = game.world.pads[int(action[1])]
		if pad.tower != null and not pad.tower.broken:
			if pad.tower.level < int(action[2]) and Towers.get_upgrade_cost(pad.tower) != null:
				Towers.upgrade(game, pad)


## True when today's defenses are standing, so camp spending cannot steal the
## materials a missing tower still needs. Upgrades queue behind camp work: a
## third camp tier is worth more than one more tower level.
func _plan_done(game: Game, night_in_cycle: int) -> bool:
	for action in _build_plan(game, night_in_cycle):
		if action[0] == "build":
			if game.world.pads[int(action[2])].tower == null:
				return false
	return true


## Camp improvements in survival order: the tent first, then the fire, the bite
## and the armor. Uses the real menu so prices and tier caps apply.
func _apply_camp_upgrades(game: Game) -> void:
	# A damaged tent is patched before anything else is bought.
	if game.world.tent.hp < game.world.tent.maxHp * 0.7:
		if _camp_action(game, "PATCH THE TENT"):
			return
	var wanted := ["REINFORCE TENT", "STOKE THE CAMPFIRE", "SHARPEN THE BLADE", "REINFORCE ARMOR"]
	for label in wanted:
		if _camp_action(game, label):
			break


func _camp_action(game: Game, label: String) -> bool:
	var menu = game.build_camp_menu()
	if menu == null:
		return false
	for i in range(menu["options"].size()):
		var opt: Dictionary = menu["options"][i]
		if String(opt["label"]) != label:
			continue
		if not TowerData.can_afford(game.resources, opt["cost"]):
			return false
		game.menu = menu
		game.execute_menu_option(i)
		game.menu = null
		return true
	return false


func _run_night(game: Game, policy: String) -> Dictionary:
	var elapsed := 0.0
	var repair_cd := 0.0
	while game.phase == "night" and elapsed < NIGHT_TIMEOUT:
		if policy == "active":
			_combat_policy(game)
			repair_cd -= STEP
			if repair_cd <= 0.0:
				repair_cd = 2.0
				_try_repairs(game)
		game.update(STEP)
		elapsed += STEP

	# `night_cleared` moves to dawn. A rewound cycle (tent lost in cycle 2+) or a
	# timeout leaves another phase, and either way the night was not survived.
	var survived := game.phase == "dawn"
	var wave := 0
	if game.waveRunner != null:
		wave = int(game.waveRunner.waveIndex)
	return {
		"survived": survived,
		"tent_hp": game.world.tent.hp,
		"time": elapsed,
		"wave": wave,
		"kills": int(game.stats.get("kills", 0)),
		"towers": game.slots_used(),
		"wood": int(game.resources.get("wood", 0)),
		"stone": int(game.resources.get("stone", 0)),
		"berries": int(game.resources.get("berries", 0)),
		"herbs": int(game.resources.get("herbs", 0)),
	}


## Night repairs are the one build verb the night allows. The policy patches
## broken or half-broken defenses with what the stock can afford.
func _try_repairs(game: Game) -> void:
	for pad in game.world.pads:
		var tower = pad.tower
		if tower == null:
			continue
		if tower.broken:
			var rebuild := Towers.repair_cost(tower)
			if TowerData.can_afford(game.resources, rebuild):
				Towers.repair(game, pad)
		elif tower.hp < tower.maxHp * 0.5:
			var patch := {"wood": 4, "stone": 2}
			if TowerData.can_afford(game.resources, patch):
				TowerData.pay(game.resources, patch)
				tower.hp = minf(tower.maxHp, tower.hp + 45.0)


## A plausible engaged player in combat: stay in bite range of the closest
## spider, bark when it closes, dash out of a cluster, and eat when hurt.
func _combat_policy(game: Game) -> void:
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

	var dir := Vector2(target.x - dog.x, target.y - dog.y)
	if dir.length() > 0.01:
		dir = dir.normalized()
	# Keep bite range without standing inside the swarm.
	if best < 16.0:
		Util.move_circle(dog, -dir.x * dog.speed * STEP, -dir.y * dog.speed * STEP,
			game.world.colliders, WorldLayout.BOUNDS)
	elif best > 22.0:
		Util.move_circle(dog, dir.x * dog.speed * STEP, dir.y * dog.speed * STEP,
			game.world.colliders, WorldLayout.BOUNDS)

	if dog.biteCd <= 0.0 and best <= 26.0:
		dog.try_bite(game)
	if dog.barkCd <= 0.0 and best < 55.0:
		dog.try_bark(game)
	if dog.dashCd <= 0.0 and best < 30.0:
		dog.try_dash(game, Vector2(-dir.x, -dir.y))
	if dog.healCd <= 0.0 and dog.hp < dog.effective_max_hp(game) * 0.45:
		dog.eat_berry(game)


## Kept for the playthrough test: drive the dog with the active combat policy.
func autopilot(game: Game) -> void:
	_combat_policy(game)


func print_report(report: Dictionary) -> void:
	var active: Dictionary = report["active"]
	var passive: Dictionary = report["passive"]
	print("== Ember & Fang balance report ==")
	print("seeds: %d   cycles: %d" % [report["seeds"], MAX_CYCLES])
	print("night | cycle | active survival | passive survival | active hp | towers | stock")
	for n in range(1, MAX_CYCLES * 5 + 1):
		var a: Dictionary = active[n]
		var p: Dictionary = passive[n]
		if a["runs"] == 0 and p["runs"] == 0:
			continue
		var cycle: int = ((n - 1) / 5) + 1
		var asurv := _pct(a)
		var psurv := _pct(p)
		var hp := 0.0
		var towers := 0.0
		var stock := 0.0
		if a["survived"] > 0:
			hp = a["tent_hp"] / a["survived"]
		if a["runs"] > 0:
			towers = float(a["towers"]) / a["runs"]
			stock = float(a["resources"]) / a["runs"]
		print("%5d | %5d | %14.1f%% | %15.1f%% | %9.1f | %6.1f | %5.1f" % [
			n, cycle, asurv, psurv, hp, towers, stock])
	print("")
	print("acceptance")
	var passive_2_4 := _band(passive, 2, 4)
	var active_2_4 := _band(active, 2, 4)
	print("  passive survival nights 2-4: %.1f%% (target: under 40%%)" % passive_2_4)
	print("  active survival nights 2-4:  %.1f%% (target: over 70%%)" % active_2_4)
	print("  cycle 2 night 1 active:      %.1f%%" % _pct(active[6]))
	print("  cycle 1 night 4 active:      %.1f%%" % _pct(active[4]))
	print("  cycle 1 night 5 active:      %.1f%%" % _pct(active[5]))


func _pct(row: Dictionary) -> float:
	if int(row["runs"]) == 0:
		return 0.0
	return float(row["survived"]) / float(row["runs"]) * 100.0


func _band(nights: Dictionary, first: int, last: int) -> float:
	var runs := 0
	var survived := 0
	for n in range(first, last + 1):
		var row: Dictionary = nights[n]
		runs += int(row["runs"])
		survived += int(row["survived"])
	if runs == 0:
		return 0.0
	return float(survived) / float(runs) * 100.0
