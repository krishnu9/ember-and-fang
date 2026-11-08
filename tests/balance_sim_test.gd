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

	sim.free()
	BalanceSim.new().free()


static func _survived_total(nights: Dictionary) -> int:
	var total := 0
	for key in nights.keys():
		total += int(nights[key]["survived"])
	return total
