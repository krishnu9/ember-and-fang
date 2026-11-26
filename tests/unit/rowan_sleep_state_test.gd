extends RefCounted
## Self-check: Sir Rowan's night sleep states — when he sleeps, stirs and rouses.


static func run(check: Callable) -> void:
	_test_boundaries(check)
	_test_data(check)
	_test_anim_state(check)
	_test_night_wiring(check)
	_test_night_end(check)
	_test_save_round_trip(check)


## The ratio thresholds through the production function.
static func _test_boundaries(check: Callable) -> void:
	check.call(Rowan.sleep_state(1.0) == "asleep", "sleep: a full tent leaves him asleep")
	check.call(Rowan.sleep_state(0.51) == "asleep", "sleep: just above the threshold is asleep")
	check.call(Rowan.sleep_state(0.5) == "stirring", "sleep: the threshold itself stirs")
	check.call(Rowan.sleep_state(0.25) == "stirring", "sleep: below the threshold stirs")
	check.call(Rowan.sleep_state(0.0) == "roused", "sleep: an empty tent rouses him")
	check.call(Rowan.sleep_state(0.41, 0.4) == "asleep",
		"sleep: a custom threshold is respected above it")
	check.call(Rowan.sleep_state(0.4, 0.4) == "stirring",
		"sleep: the custom threshold itself stirs")
	check.call(Rowan.sleep_state(0.0, 0.4) == "roused",
		"sleep: zero rouses even under a custom threshold")


## The tuning block sits beside the four orders and is not itself an order.
static func _test_data(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "sleep: data loads")
	check.call(is_equal_approx(float(GameData.rowan_orders["_sleep"]["stir_ratio"]), 0.5),
		"sleep: the stir ratio is tuned at half")
	check.call(_order_keys().size() == 4, "sleep: exactly four non-underscore orders")


## The stirring frame replaces the sleep frame only.
static func _test_anim_state(check: Callable) -> void:
	var game := _game()
	game.rowan.state = "asleep"
	game.rowan.set_stirred(true)
	check.call(game.rowan.anim_state() == "stirring",
		"sleep: a stirring sleeper shows the stir frame")
	game.rowan.set_stirred(false)
	check.call(game.rowan.anim_state() == "asleep",
		"sleep: a calm sleeper shows the sleep frame")
	game.rowan.state = "walking"
	game.rowan.set_stirred(true)
	check.call(game.rowan.anim_state() == "walk",
		"sleep: stirring never replaces a walk")
	game.rowan.state = "idle"
	check.call(game.rowan.anim_state() == "idle",
		"sleep: stirring never replaces an idle")


## A real night: the stir follows the tent's health ratio.
static func _test_night_wiring(check: Callable) -> void:
	var night := Game.new()
	night.start_run()
	night.world.tent.hp = night.world.tent.maxHp
	night.phase = "dusk"
	night.rowan.set_stirred(true)
	night.begin_night()
	check.call(night.rowan.state == "asleep", "sleep: he sleeps when night falls")
	check.call(night.rowan.anim_state() == "asleep",
		"sleep: a full tent clears a stale stir at nightfall")

	# Leave a quarter of the tent: well below the half-way stir threshold.
	night.damage_tent(night.world.tent.maxHp * 0.75)
	check.call(night.world.tent.hp > 0.0, "sleep: the tent still stands")
	check.call(night.rowan.anim_state() == "stirring",
		"sleep: a hurt tent stirs him")

	night.world.tent.hp = night.world.tent.maxHp
	night._update_rowan_sleep_state()
	check.call(night.rowan.anim_state() == "asleep",
		"sleep: a restored tent settles him")

	var hurt := Game.new()
	hurt.start_run()
	hurt.world.tent.hp = hurt.world.tent.maxHp * 0.3
	hurt.phase = "dusk"
	hurt.rowan.set_stirred(false)
	hurt.begin_night()
	check.call(hurt.rowan.state == "asleep", "sleep: he sleeps over a hurt tent")
	check.call(hurt.rowan.anim_state() == "stirring",
		"sleep: a hurt tent sets the stir at nightfall")

	var half := Game.new()
	half.start_run()
	half.world.tent.hp = half.world.tent.maxHp
	half.phase = "dusk"
	half.begin_night()
	half.damage_tent(half.world.tent.maxHp * 0.5)
	check.call(is_equal_approx(half.world.tent.hp, half.world.tent.maxHp * 0.5),
		"sleep: damage lands exactly at half")
	check.call(half.rowan.anim_state() == "stirring",
		"sleep: exactly half stirs him")


## Dawn clears the stir; dusk leaves the flag alone.
static func _test_night_end(check: Callable) -> void:
	var night := Game.new()
	night.start_run()
	night.world.tent.hp = night.world.tent.maxHp
	night.phase = "dusk"
	night.begin_night()
	night.damage_tent(night.world.tent.maxHp * 0.75)
	check.call(night.rowan.anim_state() == "stirring",
		"sleep: the low tent stirs before dawn")
	night.night_cleared()
	check.call(night.phase == "dawn", "sleep: the night ends at dawn")
	check.call(night.rowan.stirred == false, "sleep: dawn clears the stir")
	check.call(night.rowan.anim_state() == "asleep",
		"sleep: dawn leaves him asleep")

	var dusk := _game()
	dusk.rowan.set_stirred(true)
	dusk.phase = "day"
	dusk.begin_dusk()
	check.call(dusk.phase == "dusk", "sleep: dusk begins")
	check.call(dusk.rowan.stirred, "sleep: dusk leaves the stir flag alone")


## The stir flag is transient: it never enters the save, and a fresh load
## recomputes it from the tent ratio.
static func _test_save_round_trip(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	SaveGame.suspended = false
	var had_run := SaveGame.has_run()
	var backup := FileAccess.get_file_as_string(SaveGame.RUN_PATH) if had_run else ""
	var game := _game()
	game.phase = "dawn"
	game.rowan.state = "asleep"
	game.world.tent.hp = game.world.tent.maxHp * 0.3
	check.call(SaveGame.save_run(game), "sleep: the run saves at dawn")

	var data = JSON.parse_string(FileAccess.get_file_as_string(SaveGame.RUN_PATH))
	check.call(typeof(data) == TYPE_DICTIONARY, "sleep: the save is readable")
	var rowan_block: Dictionary = {}
	if typeof(data) == TYPE_DICTIONARY:
		rowan_block = (data as Dictionary).get("rowan", {})
	check.call(not _names_stir_or_sleep(rowan_block),
		"sleep: the save carries no stir or sleep state")
	var expected := ["order", "last_order", "streak", "gain", "state", "x", "y",
		"work_time", "work_ticks", "facing", "target", "target_node"]
	var keys := rowan_block.keys()
	keys.sort()
	expected.sort()
	check.call(keys == expected, "sleep: the rowan block keeps its existing keys")

	var restored := Game.new()
	check.call(restored.try_resume(), "sleep: the run resumes")
	check.call(restored.rowan.stirred == false, "sleep: a load starts unstirred")
	check.call(restored.rowan.state == "asleep", "sleep: the sleeping state round-trips")
	var ratio := restored.world.tent.hp / restored.world.tent.maxHp
	check.call(ratio < 0.5, "sleep: the hurt tent survives the save")
	restored.phase = "dusk"
	restored.begin_night()
	check.call(restored.rowan.anim_state() == "stirring",
		"sleep: the resumed night recomputes the stir")

	if had_run:
		var f := FileAccess.open(SaveGame.RUN_PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		SaveGame.clear_run()
	SaveGame.suspended = was_suspended


## True when a key, or a non-state string value, names the new stir/sleep
## feature. "asleep" is Rowan's existing state and must keep round-tripping.
static func _names_stir_or_sleep(value) -> bool:
	match typeof(value):
		TYPE_STRING:
			var lower := String(value).to_lower()
			if lower == "asleep":
				return false
			return lower.contains("stir") or lower.contains("sleep")
		TYPE_DICTIONARY:
			for key in value:
				if _names_stir_or_sleep(String(key)) or _names_stir_or_sleep(value[key]):
					return true
			return false
		TYPE_ARRAY:
			for item in value:
				if _names_stir_or_sleep(item):
					return true
			return false
		_:
			return false


## Order keys only: keys starting with "_" are settings, never orders.
static func _order_keys() -> Array:
	var keys: Array = []
	for id in GameData.rowan_orders:
		if String(id).begins_with("_"):
			continue
		keys.append(String(id))
	return keys


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 0, "stone": 0, "berries": 0, "herbs": 0}
	return game
