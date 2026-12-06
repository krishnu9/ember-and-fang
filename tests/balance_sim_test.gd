extends Node
## Self-check for the balance harness. Run from the main suite.


const BalanceSim = preload("res://tests/balance_sim.gd")


static func run(check: Callable) -> void:
	var sim := BalanceSim.new()
	var a := sim.run_one(4242, "active")
	var b := sim.run_one(4242, "active")
	check.call(a.size() > 0, "balance: an active run produced nights")
	check.call(a == b, "balance: the same seed is deterministic")
	check.call(int(a[0].get("night", 0)) == 1, "balance: the first night is night 1")
	check.call(int(a[0].get("cycle", 0)) == 1, "balance: the run starts in cycle 1")
	check.call(float(a[0].get("time", 0.0)) > 0.0, "balance: a night has a duration")

	var passive := sim.run_one(4242, "passive")
	check.call(passive.size() > 0, "balance: a passive run produced nights")
	check.call(passive.size() < a.size(), "balance: doing nothing loses before the active policy")

	# Story 003: the harness can hold marks back (the no-mark control) and can
	# isolate one mark at its cap. Both must be as deterministic as the default.
	var control := sim.run_one(4242, "active", false)
	var control_again := sim.run_one(4242, "active", false)
	check.call(control.size() > 0, "balance: the no-mark control produced nights")
	check.call(control == control_again, "balance: the no-mark control is deterministic")
	var ablation := sim.run_one(4242, "active", true, "cinder_fang")
	check.call(ablation.size() > 0, "balance: a single-mark ablation produced nights")
	check.call(ablation == sim.run_one(4242, "active", true, "cinder_fang"),
		"balance: a single-mark ablation is deterministic")

	var suite := BalanceSim.new().run_suite(1)
	var active: Dictionary = suite["active"]
	var idle: Dictionary = suite["passive"]
	check.call(int(active[1]["runs"]) == 1, "balance: the suite counts the first night")
	check.call(int(idle[1]["runs"]) == 1, "balance: the suite counts the passive policy")

	var cap := int(GameData.difficulty()["slots"]["max"])
	var row: Dictionary = active[1]
	check.call(int(row["towers"]) <= cap, "balance: the slot budget caps the active build")
	check.call(_survived_total(idle) < _survived_total(active),
		"balance: the active policy survives more nights than idling")

	# Story 009 + v1.7: every active night is played on real, occupied pads, and
	# the merchant cap holds in both directions — one a day for active, none for
	# passive, none at all when marks are switched off.
	var pads_ok := true
	var dailies_ok := true
	var prev_marks := 0
	for night in a:
		pads_ok = pads_ok and int(night.get("pads", 0)) > 0 \
			and int(night.get("pads", 0)) == int(night.get("towers", -1))
		var bought := int(night.get("marks", 0))
		dailies_ok = dailies_ok and bought >= prev_marks and bought - prev_marks <= 1
		prev_marks = bought
	check.call(pads_ok, "balance: every active night has one occupied pad per tower")
	check.call(dailies_ok, "balance: the active policy buys at most one mark a day")
	var idle_buys := 0
	for night in passive:
		idle_buys += int(night.get("marks", 0))
	check.call(idle_buys == 0, "balance: the passive policy buys no marks")
	var control_buys := 0
	for night in control:
		control_buys += int(night.get("marks", 0))
	check.call(control_buys == 0, "balance: marks disabled buys nothing")

	# Story 009: a run that places no pad is reported as a harness bug, not as a
	# balance result.
	var pad_nights := sim._empty_nights(15)
	var no_pad_nights := sim._empty_nights(15)
	for n in range(1, 16):
		pad_nights[n]["runs"] = 2
		pad_nights[n]["pads"] = 14  # two runs' worth: the line averages seven a run
		pad_nights[n]["towers"] = 14
		no_pad_nights[n]["runs"] = 2
	check.call(sim._pad_line(pad_nights).contains("7.0"),
		"balance: the pad line reports pads standing per active night")
	check.call(sim._pad_line(no_pad_nights).contains("HARNESS BUG"),
		"balance: a run that places no pad is a harness bug")
	var padless_nights := sim._empty_nights(15)
	for n in range(1, 16):
		padless_nights[n]["runs"] = 2
		padless_nights[n]["pads"] = 10
		padless_nights[n]["towers"] = 10
	padless_nights[1]["padless"] = 1
	check.call(sim._pad_line(padless_nights).contains("HARNESS BUG"),
		"balance: one padless active run is a harness bug")
	var mismatch_nights := sim._empty_nights(15)
	for n in range(1, 16):
		mismatch_nights[n]["runs"] = 2
		mismatch_nights[n]["pads"] = 10
		mismatch_nights[n]["towers"] = 11
		mismatch_nights[n]["pad_mismatch"] = 1
	check.call(sim._pad_line(mismatch_nights).contains("pads != towers"),
		"balance: pads must equal towers on active nights")

	# v1.7: plan integers are slot ids, not `world.pads` indices. Every slot
	# resolves to one real build spot, and a built slot is found by coordinate.
	var probe := Game.new()
	probe.input_enabled = false
	probe.start_run()
	var resolved := {}
	var slots_ok := true
	for slot in range(WorldLayout.PADS.size()):
		var spot = sim._slot_spot(probe, slot)
		if not (spot is Vector2) or not probe.world.build_spots.has(spot) or resolved.has(spot):
			slots_ok = false
			continue
		resolved[spot] = slot
	check.call(slots_ok, "balance: every plan slot resolves to one real build spot")
	probe.resources = {"wood": 100, "stone": 100, "berries": 10, "herbs": 20}
	var spot_five = sim._slot_spot(probe, 5)
	check.call(spot_five != null and probe.try_place_build("arrow", spot_five),
		"balance: a slot builds through the real placement API")
	var pad_five = sim._find_pad_for_slot(probe, 5)
	check.call(pad_five != null and pad_five.tower != null and pad_five.tower.type == "arrow",
		"balance: a built slot is found by coordinate")
	check.call(sim._find_pad_for_slot(probe, 4) == null,
		"balance: an unbuilt slot has no pad")

	# v1.7: cycle rollovers carry the occupied defenses. Compare the count taken
	# immediately after the rollover with the night that just ended.
	var rollovers := 0
	var carried_ok := true
	for night in a:
		if night.has("carried_ok"):
			rollovers += 1
			carried_ok = carried_ok and bool(night["carried_ok"])
	check.call(rollovers > 0, "balance: an active run reaches a cycle rollover")
	check.call(carried_ok, "balance: a cycle rollover keeps the prior night's tower count")

	# Story 008: the sweep stops an ablation after one cycle.
	var one_cycle := sim.run_one(4242, "active", true, "", 1)
	check.call(one_cycle.size() <= 5, "balance: a one-cycle arm stops at five nights")

	# v1.5 baseline arithmetic: synthetic nights exercise the printed bands
	# without making a one-seed run responsible for the balance verdict.
	var band_active := sim._empty_nights(15)
	var band_passive := sim._empty_nights(15)
	for n in range(1, 16):
		band_active[n]["runs"] = 10
		band_passive[n]["runs"] = 10
		if n <= 9 or n == 11 or n == 12:
			band_active[n]["survived"] = 10
		elif n == 10:
			band_active[n]["survived"] = 5
		elif n == 13:
			band_active[n]["survived"] = 4
		elif n == 14:
			band_active[n]["survived"] = 3
		if n >= 2 and n <= 4:
			band_passive[n]["survived"] = 3
	var all_ninety := band_active.duplicate(true)
	for n in range(1, 16):
		if n <= 9 or n == 11 or n == 12:
			all_ninety[n]["survived"] = 9
	var bands := sim._baseline_bands(all_ninety, band_passive)
	check.call(is_equal_approx(float(bands["active_early"]), 90.0),
		"balance: every early night at 90% reads as 90%")
	check.call(float(bands["active_early"]) >= 90.0,
		"balance: every early night at 90% passes the floor")
	var one_low := band_active.duplicate(true)
	one_low[5]["survived"] = 8
	var low_bands := sim._baseline_bands(one_low, band_passive)
	check.call(is_equal_approx(float(low_bands["active_early"]), 80.0),
		"balance: the early v1.5 band reads the worst night")
	check.call(float(low_bands["active_early"]) < 90.0,
		"balance: one early night below 90% fails the floor")
	check.call(sim._band_over(one_low, [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12]) >= 90.0,
		"balance: the old combined average would have hidden the low night")
	check.call(sim._in_range(float(bands["active_10"]), 48.0, 64.0),
		"balance: night 10's v1.5 band accepts 50%")
	check.call(sim._in_range(float(bands["active_13"]), 36.0, 48.0),
		"balance: night 13's v1.5 band accepts 40%")
	check.call(sim._in_range(float(bands["active_14"]), 24.0, 44.0),
		"balance: night 14's v1.5 band accepts 30%")
	check.call(sim._in_range(float(bands["active_15"]), 0.0, 8.0),
		"balance: night 15's v1.5 band accepts 0%")
	check.call(absf(float(bands["passive_1"])) <= 0.001,
		"balance: passive night 1 has no survivors")
	check.call(float(bands["passive_2_4"]) < 40.0,
		"balance: passive nights 2-4 stay under 40%")

	# Story 008: the per-mark thresholds, on synthetic arms so the check is fast
	# and its arithmetic is visible.
	var base := {"seeds": 10, "cycles": 1, "nights": sim._empty_nights(5), "boss_times": [100.0]}
	for n in range(1, 6):
		base["nights"][n]["runs"] = 10
		base["nights"][n]["survived"] = 8
	var within := base.duplicate(true)
	within["nights"][1]["survived"] = 9
	var within_row := sim._mark_row("cinder_fang", within, base)
	check.call(bool(within_row["passed"]), "balance: a mark within 15 points passes")
	check.call(absf(float(within_row["worst_delta"]) - 10.0) < 0.001,
		"balance: the worst night delta is measured in points")
	var over := base.duplicate(true)
	over["nights"][1]["survived"] = 10
	check.call(not bool(sim._mark_row("cinder_fang", over, base)["passed"]),
		"balance: a mark adding more than 15 points fails")
	var slow := base.duplicate(true)
	slow["boss_times"] = [130.0]
	check.call(not bool(sim._mark_row("cinder_fang", slow, base)["passed"]),
		"balance: a mark that shifts the Widow fight by 30% fails")
	var fast := base.duplicate(true)
	fast["boss_times"] = [80.0]
	check.call(bool(sim._mark_row("cinder_fang", fast, base)["passed"]),
		"balance: a mark that shortens the Widow fight by 20% passes")

	sim.free()
	BalanceSim.new().free()


static func _survived_total(nights: Dictionary) -> int:
	var total := 0
	for key in nights.keys():
		total += int(nights[key]["survived"])
	return total
