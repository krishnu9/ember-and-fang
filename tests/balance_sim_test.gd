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

	# Story 009: every night is played on placed pads, and the merchant cap holds
	# in both directions — one a day for active, none for passive, none at all
	# when marks are switched off.
	var pad_values := {}
	var dailies_ok := true
	var prev_marks := 0
	for night in a:
		pad_values[int(night.get("pads", 0))] = true
		var bought := int(night.get("marks", 0))
		dailies_ok = dailies_ok and bought >= prev_marks and bought - prev_marks <= 1
		prev_marks = bought
	check.call(pad_values.size() == 1 and not pad_values.has(0),
		"balance: every night is played on placed pads")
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
		no_pad_nights[n]["runs"] = 2
	check.call(sim._pad_line(pad_nights).contains("7.0"),
		"balance: the pad line reports the pads each run placed")
	check.call(sim._pad_line(no_pad_nights).contains("HARNESS BUG"),
		"balance: a run that places no pad is a harness bug")

	# Story 008: the sweep stops an ablation after one cycle.
	var one_cycle := sim.run_one(4242, "active", true, "", 1)
	check.call(one_cycle.size() <= 5, "balance: a one-cycle arm stops at five nights")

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
