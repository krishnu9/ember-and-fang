extends Node
## Self-check for the balance harness. Run from the main suite.

const BalanceSim = preload("res://tests/balance_sim.gd")


static func run(check: Callable) -> void:
	var sim := BalanceSim.new()
	var a := sim.run_one(4242)
	var b := sim.run_one(4242)
	check.call(a.size() > 0, "balance: a run produced nights")
	if a != b:
		print("A: ", a)
		print("B: ", b)
	check.call(a == b, "balance: same seed is deterministic")
	var nights := BalanceSim.new().run_suite(2)
	var rows: Dictionary = nights["nights"]
	check.call(int(rows[1]["runs"]) == 2, "balance: suite counts every night")
	var first: Dictionary = a[0]
	check.call(int(first["night"]) == 1, "balance: first night is night 1")
	check.call(float(first["time"]) > 0.0, "balance: night has a duration")
	sim.free()
	BalanceSim.new().free()
