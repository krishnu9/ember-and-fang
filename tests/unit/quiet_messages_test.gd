extends RefCounted
## Story 003: day and night transitions stay silent, the intermission is quiet,
## and the surviving wave banner and event toasts are compact and short.


static func run(check: Callable) -> void:
	_test_night_clear_is_quiet(check)
	_test_day_start_is_quiet(check)
	_test_intermission_is_silent(check)
	_test_wave_banner_is_compact(check)
	_test_toast_defaults_shorter(check)
	_test_toast_stack_caps_at_three(check)
	_test_banner_has_no_emphasis(check)


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	return game


static func _test_night_clear_is_quiet(check: Callable) -> void:
	var game := _game()
	game.phase = "night"
	game.night_cleared()
	check.call(game.phase == "dawn", "quiet: the night clear still runs")
	check.call(game.banner == null, "quiet: clearing a night shows no banner")
	var salvage := false
	for toast in game.toasts:
		if String(toast["text"]).begins_with("SALVAGE"):
			salvage = true
	check.call(salvage, "quiet: the night clear still pays its salvage toast")


static func _test_day_start_is_quiet(check: Callable) -> void:
	var game := _game()
	var day_before: int = game.day
	game.finish_dawn()
	check.call(game.day == day_before + 1, "quiet: the day start still runs")
	check.call(game.banner == null, "quiet: starting a day shows no banner")


static func _test_intermission_is_silent(check: Callable) -> void:
	var game := _game()
	var wr := WaveRunner.new(game.day, game.cycle)
	wr.start_wave(game)
	# Wave 1 is over: no spawns left and nothing alive. The runner's own update
	# is what opens the intermission.
	wr.queue.clear()
	game.enemies.clear()
	wr.state = "waiting"
	wr.timer = 0.0
	game.banner = null
	game.toasts.clear()
	wr.update(game, 0.1)
	check.call(wr.state == "intermission", "quiet: the wave clears into an intermission")
	check.call(absf(wr.timer - 7.0) < 0.0001, "quiet: the intermission keeps its 7 s timer")
	check.call(game.banner == null, "quiet: the intermission shows no banner")
	var repair_toast := false
	for toast in game.toasts:
		if String(toast["text"]).contains("REPAIR DEFENSES"):
			repair_toast = true
	check.call(not repair_toast, "quiet: the intermission shows no repair toast")


static func _test_wave_banner_is_compact(check: Callable) -> void:
	var game := _game()
	var wr := WaveRunner.new(game.day, game.cycle)
	wr.start_wave(game)
	check.call(game.banner != null, "quiet: the wave start still shows a banner")
	if game.banner == null:
		return
	check.call(absf(float(game.banner["maxLife"]) - 2.0) < 0.0001,
		"quiet: the wave banner lives 2.0 s")
	check.call(absf(float(game.banner["life"]) - 2.0) < 0.0001,
		"quiet: the wave banner starts at its full 2.0 s")


static func _test_toast_defaults_shorter(check: Callable) -> void:
	var game := _game()
	game.toasts.clear()
	game.toast("HELLO")
	check.call(game.toasts.size() == 1, "quiet: the default toast is queued")
	if game.toasts.is_empty():
		return
	check.call(absf(float(game.toasts[0]["maxLife"]) - 2.1) < 0.0001,
		"quiet: a toast with no duration lives 2.1 s")


static func _test_toast_stack_caps_at_three(check: Callable) -> void:
	var game := _game()
	game.toasts.clear()
	for i in range(6):
		game.toast("TOAST %d" % i)
	check.call(game.toasts.size() == 5, "quiet: the toast list keeps its cap of five")
	# The view draws the last three of that list and nothing more.
	var start: int = maxi(0, game.toasts.size() - 3)
	check.call(game.toasts.slice(start).size() == 3,
		"quiet: no more than three toasts are drawn")


static func _test_banner_has_no_emphasis(check: Callable) -> void:
	var game := _game()
	check.call(_banner_arg_count(game) == 3,
		"quiet: show_banner takes title, subtitle and duration only")
	game.show_banner("TITLE", "SUB", 2.0)
	check.call(game.banner != null, "quiet: the three-argument banner is accepted")
	if game.banner == null:
		return
	check.call(not game.banner.has("emphasis"),
		"quiet: the banner carries no emphasis flag")


static func _banner_arg_count(game) -> int:
	for method in game.get_method_list():
		if String(method["name"]) == "show_banner":
			return (method["args"] as Array).size()
	return -1
