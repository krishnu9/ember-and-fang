extends RefCounted
## Story 002: nights 3-5 thicken and open a third gate, while nights 1-2 keep
## their v1.4 curve unless `waves.night_1_2_scale` says otherwise.
##
## The v1.4 totals in the story are 33 / 39 / 43, but this tree computed
## 32 / 39 / 47 before the change. The new data must clear the larger reading on
## every night, so night 5 is held to 47 rather than 43.
const V14_TOTALS := {3: 33, 4: 39, 5: 47}
## Night 1/2 totals measured from the unchanged early groups.
const EARLY_TOTALS := {1: 15, 2: 23}
const INTERVALS := [0.85, 0.75, 0.7]
const SUBTITLES := [
	"SOMETHING STIRS IN THE TREELINE",
	"THE CANOPY CLOSES IN",
	"SHE COMES DOWN FROM THE BRANCHES",
]


static func run(check: Callable) -> void:
	_test_night_3_rise(check)
	_test_late_gates(check)
	_test_night_1_2_parity(check)
	_test_single_widow(check)
	_test_intervals_and_structure(check)


## Every body a wave schedule will spawn on one night.
static func _total(waves: Array) -> int:
	var total := 0
	for wave in waves:
		for g in wave["groups"]:
			total += int(g["count"])
	return total


static func _count_type(waves: Array, type: String) -> int:
	var total := 0
	for wave in waves:
		for g in wave["groups"]:
			if String(g["type"]) == type:
				total += int(g["count"])
	return total


static func _test_night_3_rise(check: Callable) -> void:
	for night in [3, 4, 5]:
		var total := _total(WaveRunner.build_waves(night))
		check.call(total > int(V14_TOTALS[night]),
			"waves: night %d total %d rises above the v1.4 %d" % [
				night, total, int(V14_TOTALS[night])])


static func _test_late_gates(check: Callable) -> void:
	var early := WaveRunner.build_waves(2)
	for i in [0, 1]:
		check.call((early[i]["gates"] as Array).size() == 2,
			"waves: night 2 wave %d keeps its two-gate set" % (i + 1))
	for night in [3, 4, 5]:
		var late := WaveRunner.build_waves(night)
		for i in [0, 1]:
			var gates: Array = late[i]["gates"]
			var base: Array = GameData.waves[i]["gates"]
			var keeps_base := true
			for gate in base:
				if not gates.has(gate):
					keeps_base = false
			check.call(gates.size() >= 3,
				"waves: night %d wave %d draws from three or more gates" % [night, i + 1])
			check.call(keeps_base,
				"waves: night %d wave %d late gates add to the early set" % [night, i + 1])


static func _test_night_1_2_parity(check: Callable) -> void:
	var scale := float(GameData.waves_config().get("night_1_2_scale", -1.0))
	check.call(absf(scale - 1.0) < 0.0001, "waves: night_1_2_scale defaults to 1.0")
	for night in [1, 2]:
		var total := _total(WaveRunner.build_waves(night))
		check.call(total == int(EARLY_TOTALS[night]),
			"waves: night %d keeps %d enemies at scale 1.0" % [
				night, int(EARLY_TOTALS[night])])

	# The scale is live: halving it thins the ordinary groups and is restored
	# before the next case runs.
	var waves_table: Dictionary = GameData.waves_config()
	var saved := float(waves_table["night_1_2_scale"])
	waves_table["night_1_2_scale"] = 0.5
	var scaled := _total(WaveRunner.build_waves(1))
	waves_table["night_1_2_scale"] = saved
	check.call(scaled < int(EARLY_TOTALS[1]),
		"waves: night_1_2_scale thins night 1 below its v1.4 total")
	check.call(absf(float(GameData.waves_config()["night_1_2_scale"]) - 1.0) < 0.0001,
		"waves: night_1_2_scale is restored after the scaling case")


static func _test_single_widow(check: Callable) -> void:
	check.call(_count_type(WaveRunner.build_waves(4), "boss") == 0,
		"waves: the Widow does not appear on night 4")
	check.call(_count_type(WaveRunner.build_waves(5), "boss") == 1,
		"waves: exactly one Widow appears on night 5")


static func _test_intervals_and_structure(check: Callable) -> void:
	for night in [1, 2, 3, 4, 5]:
		var waves := WaveRunner.build_waves(night)
		check.call(waves.size() == 3, "waves: night %d keeps three waves" % night)
		var intervals_match := true
		var subtitles_match := true
		for i in range(waves.size()):
			if absf(float(waves[i]["interval"]) - float(INTERVALS[i])) > 0.0001:
				intervals_match = false
			if String(waves[i]["subtitle"]) != String(SUBTITLES[i]):
				subtitles_match = false
		check.call(intervals_match, "waves: night %d keeps its spawn intervals" % night)
		check.call(subtitles_match, "waves: night %d keeps its atmosphere lines" % night)
