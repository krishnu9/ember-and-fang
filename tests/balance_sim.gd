class_name BalanceSim
extends Node
## Headless balance harness.
##
##   ./run.sh --headless res://tests/balance_sim.tscn -- --seeds=200
##
## Two policies drive the real Game / WaveRunner / Enemies / Towers / economy
## code, so the report measures the game a player actually meets:
##
##   ACTIVE   gathers with Sir Pip, takes Rowan's orders, places and upgrades
##            through the real Game APIs, patches the camp, and kites, bites,
##            barks, dashes and eats berries at night.
##   PASSIVE  stands still and builds nothing. Its survival is the floor: if
##            "wait at spawn" clears nights, the game is not asking anything.
##
## A run covers three cycles (15 nights), so per-cycle scaling shows up.

const STEP := 0.05
const NIGHT_TIMEOUT := 240.0
const MAX_CYCLES := 3
## Story 008: how far a single mark may move the game from the no-mark control.
## Survival is measured in percentage points on a night; the Widow's kill time
## as a percentage of the control's.
const SURVIVAL_LIMIT := 15.0
const BOSS_LIMIT := 25.0

## What the active player tries to have standing, by night within a cycle. The
## list repeats each cycle because the boundary carries every occupied pad.
## Slots: 0 east, 1 south-east, 2 south, 3 south-west, 4 west, 5 north, 6
## north-east. A slot is a stable build anchor, not an index into `world.pads`:
## the runtime only keeps pads that hold a tower, and carries those across a
## cycle.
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
## How far a legacy slot anchor may snap to real buildable ground. An anchor
## with no spot inside this radius is a harness bug, not a balance result.
const ANCHOR_REACH := 40.0
## The v1.5 baseline bands the report checks against.
const EARLY_BAND_NIGHTS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12]

var verbose: bool = false
var _slot_cache_game_id: int = 0
var _slot_cache_world_id: int = 0
var _slot_cache: Dictionary = {}


func _ready() -> void:
	var seeds := 25
	var ablation_seeds := 10
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = int(arg.split("=")[1])
		elif arg.begins_with("--ablations="):
			ablation_seeds = int(arg.split("=")[1])
		elif arg == "--verbose":
			verbose = true
	var report := run_suite(seeds)
	report["sweep"] = run_marks_sweep(seeds, ablation_seeds)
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


## Story 008: measure marks against a no-mark control. The control and the
## marks-enabled party both run `seed_count` worlds over the full three cycles;
## each mark then gets an ablation over `ablation_seeds` worlds and one cycle,
## holding that mark at its cap from the start.
func run_marks_sweep(seed_count: int, ablation_seeds: int) -> Dictionary:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = true
	var control := run_arm(seed_count, false)
	var enabled := run_arm(seed_count, true)
	var ablation_control := run_arm(ablation_seeds, false, "", "active", 1)
	var rows: Array = []
	for id in FangMarks.order:
		var arm := run_arm(ablation_seeds, true, String(id), "active", 1)
		rows.append(_mark_row(String(id), arm, ablation_control))
	SaveGame.suspended = was_suspended
	return {
		"seeds": seed_count,
		"ablation_seeds": ablation_seeds,
		"control": control,
		"enabled": enabled,
		"ablation_control": ablation_control,
		"rows": rows,
		# The registered bound is per mark. The whole party arm is a reading, not
		# a gate: fourteen stacks are a different question from one mark at cap.
		"passed": _rows_passed(rows),
	}


## Aggregate one arm's runs per global night. `boss_times` holds one sample per
## run in which the Widow died, so a mark's effect on the boss is not diluted by
## runs that lost before reaching her.
func run_arm(seed_count: int, marks_enabled: bool, only_mark: String = "",
		policy: String = "active", cycles: int = MAX_CYCLES) -> Dictionary:
	var arm := {
		"seeds": seed_count,
		"cycles": cycles,
		"nights": _empty_nights(cycles * 5),
		"boss_times": [],
	}
	for s in range(seed_count):
		for r in run_one(1000 + s, policy, marks_enabled, only_mark, cycles):
			var row: Dictionary = arm["nights"][r["night"]]
			row["runs"] += 1
			if r["survived"]:
				row["survived"] += 1
				row["tent_hp"] += r["tent_hp"]
				row["time"] += r["time"]
			row["wave"] += r["wave"]
			row["towers"] += r["towers"]
			row["resources"] += r["wood"] + r["stone"]
			row["drops"] += r["drops"]
			row["repaired"] += r["repaired"]
			row["marks"] += r["marks"]
			row["pads"] += r["pads"]
			if int(r["pads"]) == 0:
				row["padless"] += 1
			if int(r["pads"]) != int(r["towers"]):
				row["pad_mismatch"] += 1
			if r.has("carried_ok"):
				row["rollovers"] += 1
				if bool(r["carried_ok"]):
					row["carried_matches"] += 1
			if float(r["boss_time"]) >= 0.0:
				(arm["boss_times"] as Array).append(float(r["boss_time"]))
	return arm


## The percent a night can move before a mark counts as out of band, and the
## worst night of the arm. A higher survival rate is the only direction that
## can fail the survival threshold (a mark that hurts is a finding too, but the
## story's bound is on marks that trivialize a night).
func _mark_row(id: String, arm: Dictionary, control: Dictionary) -> Dictionary:
	var worst := -INF
	var worst_night := 0
	for n in range(1, (int(arm["cycles"]) * 5) + 1):
		var row: Dictionary = arm["nights"][n]
		var base: Dictionary = control["nights"][n]
		if int(row["runs"]) == 0 or int(base["runs"]) == 0:
			continue
		var delta := _pct(row) - _pct(base)
		if delta > worst:
			worst = delta
			worst_night = n
	if worst == -INF:
		worst = 0.0
	var boss_shift := 0.0
	var boss_measured := false
	if not (arm["boss_times"] as Array).is_empty() \
			and not (control["boss_times"] as Array).is_empty():
		var base_boss := _mean(control["boss_times"])
		if base_boss > 0.0:
			boss_shift = (_mean(arm["boss_times"]) - base_boss) / base_boss * 100.0
			boss_measured = true
	var passed := worst <= SURVIVAL_LIMIT + 0.001 \
		and (not boss_measured or absf(boss_shift) <= BOSS_LIMIT + 0.001)
	return {
		"id": id,
		"name": String(FangMarks.mark(id).get("name", id)),
		"family": String(FangMarks.mark(id).get("family", "")),
		"worst_delta": worst,
		"worst_night": worst_night,
		"survived": _survived_total_arm(arm),
		"boss_shift": boss_shift,
		"boss_measured": boss_measured,
		"boss_samples": (arm["boss_times"] as Array).size(),
		"passed": passed,
	}


func _rows_passed(rows: Array) -> bool:
	for row in rows:
		if not bool(row["passed"]):
			return false
	return true


func _mean(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for v in values:
		total += float(v)
	return total / float(values.size())


func _survived_total_arm(arm: Dictionary) -> int:
	var total := 0
	for n in arm["nights"].keys():
		total += int(arm["nights"][n]["survived"])
	return total


func _empty_nights(total: int) -> Dictionary:
	var nights := {}
	for n in range(1, total + 1):
		nights[n] = {
			"runs": 0, "survived": 0, "tent_hp": 0.0, "time": 0.0,
			"wave": 0, "towers": 0, "resources": 0,
			"drops": 0, "repaired": 0, "marks": 0, "pads": 0, "spawned": 0,
			"padless": 0, "pad_mismatch": 0, "rollovers": 0, "carried_matches": 0,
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
		row["drops"] += r["drops"]
		row["repaired"] += r["repaired"]
		row["marks"] += r["marks"]
		row["pads"] += r["pads"]
		row["spawned"] += r["spawned"]
		if int(r["pads"]) == 0:
			row["padless"] += 1
		if int(r["pads"]) != int(r["towers"]):
			row["pad_mismatch"] += 1
		if r.has("carried_ok"):
			row["rollovers"] += 1
			if bool(r["carried_ok"]):
				row["carried_matches"] += 1


## One full run under `policy` ("active" or "passive"). Returns one row per
## night reached, stopping at the first night the camp does not survive.
##
## `marks_enabled = false` is the no-mark control every ablation is measured
## against. `only_mark` grants that one mark at its cap from the start and
## leaves the shop alone, so its effect can be isolated. `cycles` lets
## the sweep stop an ablation after one cycle.
func run_one(seed_value: int, policy: String = "active",
		marks_enabled: bool = true, only_mark: String = "",
		cycles: int = MAX_CYCLES) -> Array:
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
	game.marks_enabled = marks_enabled
	if only_mark != "" and FangMarks.has(only_mark):
		game.marks = {only_mark: FangMarks.max_stacks(only_mark)}
	var marks_bought := 0

	var out: Array = []
	while out.size() < cycles * 5:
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
		row["marks"] = marks_bought
		out.append(row)
		if verbose:
			print("seed %d  cycle %d  night %d/%d  %s  towers %d  stock %dw/%ds/%db/%dh  hp %.0f  wave %d  drops %d  patches %d" % [
				seed_value, int(row["cycle"]), night_in_cycle, 5,
				"SURVIVED" if row["survived"] else "LOST",
				int(row["towers"]), int(row["wood"]), int(row["stone"]),
				int(row["berries"]), int(row["herbs"]), float(row["tent_hp"]),
				int(row["wave"]), int(row["drops"]), int(row["repaired"])])
		if not row["survived"]:
			break
		var cycle_before := game.cycle
		game.finish_dawn()
		if game.cycle > cycle_before:
			# The rollover keeps occupied defenses. Capture immediately after it
			# so this number cannot be confused with a later day's build.
			var carried := game.slots_used()
			row["carried_towers"] = carried
			row["carried_expected"] = int(row["towers"])
			row["carried_ok"] = carried == int(row["towers"])
		if policy == "active" and only_mark == "" and _buy_mark(game):
			marks_bought += 1

	Audio.muted = was_muted
	return out


## One documented buy order for the active policy. The merchant's daily lock and
## prices come from the real API, so the sweep measures what a player can get.
const MARK_PRIORITY := [
	"cinder_fang", "red_tooth", "guard", "thorncoat",
	"wide_fang", "regrow", "echo_step", "silk_sever", "scavenge",
]


## Buy the day's mark if one is on the shelf and affordable. The passive policy
## never shops, so the two policies differ only in how much they engage.
func _buy_mark(game: Game) -> bool:
	if game.phase != "day" or not game.mark_purchase_available():
		return false
	game.ensure_merchant_offers()
	var pick := ""
	for wanted in MARK_PRIORITY:
		if game.merchant_offers.has(wanted):
			pick = wanted
			break
	if pick == "" and not game.merchant_offers.is_empty():
		pick = String(game.merchant_offers[0])
	if pick == "":
		return false
	if not TowerData.can_afford(game.resources, game.mark_price(pick)):
		return false
	return game.buy_mark(pick)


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


## Resolve a plan slot to the real ground a player can build on. The runtime
## stores towers by coordinate and only keeps occupied pads, so plan integers
## are slot ids here, never `world.pads` indices.
##
## Every legacy anchor must snap to exactly one build spot. A missing spot or
## two slots resolving to the same spot is a harness bug: log it and return
## null rather than silently measuring a different plan.
func _slot_spot(game: Game, slot: int):
	if game == null or game.world == null:
		push_error("balance harness: slot %d cannot be resolved without a game world" % slot)
		return null
	var game_id := game.get_instance_id()
	var world_id := game.world.get_instance_id()
	if game_id != _slot_cache_game_id or world_id != _slot_cache_world_id:
		_slot_cache_game_id = game_id
		_slot_cache_world_id = world_id
		_slot_cache = _resolve_slots(game)
	if _slot_cache.is_empty():
		return null
	if not _slot_cache.has(slot):
		push_error("balance harness: slot %d is outside the %d legacy anchors" % [
			slot, WorldLayout.PADS.size()])
		return null
	return _slot_cache[slot]


## One stable coordinate per slot, validated as a one-to-one mapping.
func _resolve_slots(game: Game) -> Dictionary:
	var by_slot := {}
	var owners := {}
	for slot in range(WorldLayout.PADS.size()):
		var anchor: Vector2 = WorldLayout.PADS[slot]
		var spot = _nearest_spot(game, anchor)
		if spot == null:
			push_error("balance harness: no buildable ground within %dpx of slot %d anchor %s" % [
				int(ANCHOR_REACH), slot, anchor])
			return {}
		if owners.has(spot):
			push_error("balance harness: slots %d and %d both resolve to %s" % [
				int(owners[spot]), slot, spot])
			return {}
		owners[spot] = slot
		by_slot[slot] = spot
	return by_slot


## The occupied pad standing on a slot's resolved coordinate, or null when the
## slot is still unbuilt. Deliberately coordinate-based: `world.pads` holds only
## active defenses now, so its order is not a slot table.
func _find_pad_for_slot(game: Game, slot: int):
	var spot = _slot_spot(game, slot)
	if spot == null:
		return null
	for pad in game.world.pads:
		if is_equal_approx(pad.x, spot.x) and is_equal_approx(pad.y, spot.y):
			return pad
	return null


## Closest buildable point to `at`, or null when the anchor is nowhere near one.
func _nearest_spot(game: Game, at: Vector2):
	var best = null
	var best_d := ANCHOR_REACH
	for s in game.world.build_spots:
		var d: float = at.distance_to(s)
		if d <= best_d:
			best_d = d
			best = s
	return best


func _tower_summary(game: Game) -> String:
	var parts: Array = []
	for slot in range(WorldLayout.PADS.size()):
		var pad = _find_pad_for_slot(game, slot)
		if pad != null and pad.tower != null:
			parts.append("%d:%s L%d" % [slot, pad.tower.type, pad.tower.level])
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
			var build_pad = _find_pad_for_slot(game, int(action[2]))
			if build_pad != null and build_pad.tower != null:
				continue
			_add_cost(needs, TowerData.DEFS[String(action[1])]["cost"])
		else:
			var upgrade_pad = _find_pad_for_slot(game, int(action[1]))
			if upgrade_pad == null or upgrade_pad.tower == null:
				continue
			var tower = upgrade_pad.tower
			if tower.level >= int(action[2]):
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
		var slot := int(action[2])
		var spot = _slot_spot(game, slot)
		if spot == null:
			continue
		var pad = _find_pad_for_slot(game, slot)
		if pad != null:
			if pad.tower == null:
				game.try_build(String(action[1]), pad)
			continue
		game.try_place_build(String(action[1]), spot)


func _apply_upgrades(game: Game, night_in_cycle: int) -> void:
	for action in _build_plan(game, night_in_cycle):
		if action[0] != "upgrade":
			continue
		var pad = _find_pad_for_slot(game, int(action[1]))
		if pad != null and pad.tower != null and not pad.tower.broken:
			if pad.tower.level < int(action[2]) and Towers.get_upgrade_cost(pad.tower) != null:
				Towers.upgrade(game, pad)


## True when today's defenses are standing, so camp spending cannot steal the
## materials a missing tower still needs. Upgrades queue behind camp work: a
## third camp tier is worth more than one more tower level.
func _plan_done(game: Game, night_in_cycle: int) -> bool:
	for action in _build_plan(game, night_in_cycle):
		if action[0] == "build":
			var pad = _find_pad_for_slot(game, int(action[2]))
			if pad == null or pad.tower == null:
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
	var boss_time := -1.0
	var drops_before := int(game.stats.get("drops", 0))
	var patches_before := int(game.stats.get("repaired", 0))
	var spawned_before := int(game.stats.get("spawned", 0))
	while game.phase == "night" and elapsed < NIGHT_TIMEOUT:
		# Capture before the policy acts: the dog's own bite can kill the Widow,
		# so the claim can happen outside `game.update`.
		var claimed := game.widow_claimed_cycle == game.cycle
		if policy == "active":
			_combat_policy(game)
			repair_cd -= STEP
			if repair_cd <= 0.0:
				repair_cd = 2.0
				_try_repairs(game)
		game.update(STEP)
		elapsed += STEP
		# The Widow's death sets the claim; record when it happened, so a mark
		# that shortens the fight is visible even when the night is survived.
		if boss_time < 0.0 and not claimed and game.widow_claimed_cycle == game.cycle:
			boss_time = elapsed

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
		"boss_time": boss_time,
		"wave": wave,
		"kills": int(game.stats.get("kills", 0)),
		"spawned": int(game.stats.get("spawned", 0)) - spawned_before,
		"drops": int(game.stats.get("drops", 0)) - drops_before,
		"repaired": int(game.stats.get("repaired", 0)) - patches_before,
		"towers": game.slots_used(),
		"pads": game.world.pads.size(),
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
				game.stats["repaired"] += 1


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
	print("night | cycle | active survival | passive survival | active hp | towers | stock | drops | patches | pads | marks | spawned")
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
		print("%5d | %5d | %14.1f%% | %15.1f%% | %9.1f | %6.1f | %5.1f | %5.1f | %7.1f | %4.1f | %5.1f | %7.0f" % [
			n, cycle, asurv, psurv, hp, towers, stock,
			_avg(a, "drops"), _avg(a, "repaired"), _avg(a, "pads"), _avg(a, "marks"),
			_avg(a, "spawned")])
	print("")
	print("acceptance (v1.5 baseline bands)")
	var bands := _baseline_bands(active, passive)
	print("  passive night 1:             %.1f%% (target: 0%%) %s" % [
		float(bands["passive_1"]), _verdict(absf(float(bands["passive_1"])) <= 0.001)])
	print("  passive nights 2-4:          %.1f%% (target: under 40%%) %s" % [
		float(bands["passive_2_4"]), _verdict(float(bands["passive_2_4"]) < 40.0)])
	print("  active min nights 1-9, 11-12: %.1f%% (target: >= 90%%) %s" % [
		float(bands["active_early"]), _verdict(float(bands["active_early"]) >= 90.0)])
	print("  active night 10:             %.1f%% (target: 48-64%%) %s" % [
		float(bands["active_10"]), _verdict(_in_range(float(bands["active_10"]), 48.0, 64.0))])
	print("  active night 13:             %.1f%% (target: 36-48%%) %s" % [
		float(bands["active_13"]), _verdict(_in_range(float(bands["active_13"]), 36.0, 48.0))])
	print("  active night 14:             %.1f%% (target: 24-44%%) %s" % [
		float(bands["active_14"]), _verdict(_in_range(float(bands["active_14"]), 24.0, 44.0))])
	print("  active night 15:             %.1f%% (target: 0-8%%) %s" % [
		float(bands["active_15"]), _verdict(_in_range(float(bands["active_15"]), 0.0, 8.0))])
	print("  cycle 2 night 1 active:      %.1f%%" % _pct(active[6]))
	print("  cycle 1 night 4 active:      %.1f%%" % _pct(active[4]))
	print("  cycle 1 night 5 active:      %.1f%%" % _pct(active[5]))
	print(_pad_line(active))
	print(_rollover_line(active))
	if report.has("sweep"):
		_print_sweep(report["sweep"])


## Story 009: the pad reading, or a loud harness verdict when no pad was placed.
## A plan that stands on no pad builds nothing and would report a clean sweep of
## a game nobody played, so that run says so instead of printing the numbers.
## Active nights must also hold a pad per standing tower; a mismatch means the
## harness is reading an empty pad or a different world than the one it built.
func _pad_line(active: Dictionary) -> String:
	var pad_runs := 0
	var pads := 0
	var padless := 0
	var mismatch := 0
	for n in range(1, MAX_CYCLES * 5 + 1):
		var row: Dictionary = active[n]
		pad_runs += int(row["runs"])
		pads += int(row["pads"])
		padless += int(row.get("padless", 0))
		mismatch += int(row.get("pad_mismatch", 0))
	if pad_runs > 0 and pads == 0:
		return "  HARNESS BUG: no pad was placed in %d runs — the sweep measured nothing" % pad_runs
	if padless > 0:
		return "  HARNESS BUG: %d active night run(s) placed no pad — the sweep measured nothing" % padless
	if mismatch > 0:
		return "  HARNESS BUG: pads != towers on %d active night run(s) — slot reads are unsafe" % mismatch
	return "  pads standing per active night: %.1f" % (float(pads) / float(maxi(pad_runs, 1)))


## The v1.5 baseline readings, kept separate from the print so the self-test can
## feed synthetic nights through the same arithmetic.
func _baseline_bands(active: Dictionary, passive: Dictionary) -> Dictionary:
	return {
		"passive_1": _pct(passive[1]),
		"passive_2_4": _band(passive, 2, 4),
		"active_early": _min_pct_over(active, EARLY_BAND_NIGHTS),
		"active_10": _pct(active[10]),
		"active_13": _pct(active[13]),
		"active_14": _pct(active[14]),
		"active_15": _pct(active[15]),
	}


## Cycle rollovers are the proof that occupied defenses survive the boundary.
func _rollover_line(active: Dictionary) -> String:
	var rollovers := 0
	var matches := 0
	for n in range(1, MAX_CYCLES * 5 + 1):
		rollovers += int(active[n].get("rollovers", 0))
		matches += int(active[n].get("carried_matches", 0))
	if rollovers == 0:
		return "  cycle rollover towers:       0 observed"
	return "  cycle rollover towers:       %d/%d kept (target: all) %s" % [
		matches, rollovers, _verdict(matches == rollovers)]


func _verdict(ok: bool) -> String:
	return "PASS" if ok else "FAIL"


func _in_range(value: float, low: float, high: float) -> bool:
	return value >= low - 0.001 and value <= high + 0.001


## Story 008: the mark sweep — control, marks-enabled, and one ablation row per
## mark, each with its worst night and Widow-kill-time shift against the control.
func _print_sweep(sweep: Dictionary) -> void:
	var control: Dictionary = sweep["control"]
	var enabled: Dictionary = sweep["enabled"]
	print("")
	print("== Fang Marks sweep ==")
	print("control and marks-enabled: %d seeds x %d cycles" % [
		int(sweep["seeds"]), MAX_CYCLES])
	print("ablations: %d seeds x 1 cycle, mark held at cap" % int(sweep["ablation_seeds"]))
	print("")
	print("arm                       | seeds | survival nights | worst night vs control")
	print("control (no marks)        | %5d | %15d | —" % [
		int(control["seeds"]), _survived_total_arm(control)])
	print("marks enabled             | %5d | %15d | %s" % [
		int(enabled["seeds"]), _survived_total_arm(enabled), _arm_delta_text(enabled, control)])
	print("")
	# The party-level gate compares two whole arms, so it is not the per-mark
	# bound. This table is what makes a FAIL readable: which night moved, by how
	# much, and against what control rate.
	print("night | control survival | marks survival | delta")
	for n in range(1, MAX_CYCLES * 5 + 1):
		var c: Dictionary = control["nights"][n]
		var e: Dictionary = enabled["nights"][n]
		if int(c["runs"]) == 0 or int(e["runs"]) == 0:
			continue
		print("%5d | %15.1f%% | %13.1f%% | %+5.1f" % [
			n, _pct(c), _pct(e), _pct(e) - _pct(c)])
	print("")
	print("mark                | family   | survived | worst night | delta    | Widow time | verdict")
	for row in sweep["rows"]:
		var shift := "no kills"
		if bool(row["boss_measured"]):
			shift = "%+.1f%%" % float(row["boss_shift"])
		print("%-19s | %-8s | %8d | %11d | %+7.1f  | %10s | %s" % [
			String(row["name"]), String(row["family"]), int(row["survived"]),
			int(row["worst_night"]), float(row["worst_delta"]), shift,
			"PASS" if bool(row["passed"]) else "FAIL"])
	print("")
	print("thresholds: survival delta <= %.0f points on any night; Widow kill time shift <= %.0f%%" % [
		SURVIVAL_LIMIT, BOSS_LIMIT])
	print("per-mark gate (the registered bound, one mark against no marks): %s" % [
		"PASS" if _rows_passed(sweep["rows"]) else "FAIL"])
	print("party arm (report-only — the whole marks-enabled roster against control): %s" % [
		_arm_delta_text(sweep["enabled"], sweep["control"])])
	print("verdict: %s" % ("PASS" if bool(sweep["passed"]) else "FAIL"))


func _arm_delta_text(arm: Dictionary, control: Dictionary) -> String:
	var worst := -INF
	var worst_night := 0
	for n in range(1, (int(arm["cycles"]) * 5) + 1):
		var row: Dictionary = arm["nights"][n]
		var base: Dictionary = control["nights"][n]
		if int(row["runs"]) == 0 or int(base["runs"]) == 0:
			continue
		var delta := _pct(row) - _pct(base)
		if delta > worst:
			worst = delta
			worst_night = n
	if worst == -INF:
		return "n/a"
	return "night %d: %+.1f points" % [worst_night, worst]


func _pct(row: Dictionary) -> float:
	if int(row["runs"]) == 0:
		return 0.0
	return float(row["survived"]) / float(row["runs"]) * 100.0


## One averaged counter for the night table. `marks` is cumulative per run, so
## dividing by runs reports how many a player holds by that night.
func _avg(row: Dictionary, key: String) -> float:
	if int(row["runs"]) == 0:
		return 0.0
	return float(row.get(key, 0)) / float(row["runs"])


func _band(nights: Dictionary, first: int, last: int) -> float:
	var numbers: Array = []
	for n in range(first, last + 1):
		numbers.append(n)
	return _band_over(nights, numbers)


func _band_over(nights: Dictionary, numbers: Array) -> float:
	var runs := 0
	var survived := 0
	for n in numbers:
		var row: Dictionary = nights[int(n)]
		runs += int(row["runs"])
		survived += int(row["survived"])
	if runs == 0:
		return 0.0
	return float(survived) / float(runs) * 100.0


## Worst single night in `numbers`. A night with no runs reads as 0%, so an arm
## that never reached one of the early nights fails the floor.
func _min_pct_over(nights: Dictionary, numbers: Array) -> float:
	var worst := INF
	for n in numbers:
		worst = minf(worst, _pct(nights[int(n)]))
	if worst == INF:
		return 0.0
	return worst
