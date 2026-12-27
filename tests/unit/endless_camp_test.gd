extends RefCounted
## The Long Night's camp: salvage, the free pick, the shop, building and saving
## (endless-run-rules.md R4-R20, F1; acceptance criteria 3, 4, 5, 8, 9, 13).


static func run(check: Callable) -> void:
	var was_suspended := SaveGame.suspended
	var best_wave := SaveGame.best_wave
	var last_mode := SaveGame.last_mode
	var backups := {}
	for path in [SaveGame.PATH, SaveGame.RUN_PATH, SaveGame.ENDLESS_RUN_PATH]:
		if FileAccess.file_exists(path):
			backups[path] = FileAccess.get_file_as_string(path)
	SaveGame.suspended = false
	SaveGame.clear_run("endless")

	_test_idle_and_work(check)
	_test_cards(check)
	# Last: its E presses stay "just pressed" for the rest of this frame.
	_test_entry_and_reload(check)

	for path in [SaveGame.PATH, SaveGame.RUN_PATH, SaveGame.ENDLESS_RUN_PATH]:
		if backups.has(path):
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string(backups[path])
			f.close()
		elif FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	SaveGame.best_wave = best_wave
	SaveGame.last_mode = last_mode
	SaveGame.suspended = was_suspended


static func _per_watch() -> int:
	return int(GameData.endless()["waves_per_watch"])


static func _is_bundle(bundle: Dictionary, wood: int, stone: int) -> bool:
	return bundle == {"wood": wood, "stone": stone, "berries": 3, "herbs": 3}


## Stand the dog on `at` and run one frame, pressing E if asked.
static func _stand(game: Game, at: Vector2, press: bool = false) -> String:
	game.dog.x = at.x
	game.dog.y = at.y
	if press:
		Input.action_press("interact")
	game.update(0.016)
	Input.action_release("interact")
	return "" if game.prompt == null else String(game.prompt["text"])


## A run standing at its first camp.
static func _camp() -> Game:
	var game := Game.new()
	game.start_run("endless")
	game.tutorial = null
	game.begin_dusk()
	game.begin_night()
	game.make_camp()
	return game


static func _labels(menu: Dictionary) -> Array:
	return (menu["options"] as Array).map(func(o): return String(o["label"]))


static func _test_entry_and_reload(check: Callable) -> void:
	var game := Game.new()
	game.start_run("endless")
	game.tutorial = null
	game.ensure_merchant_offers()
	game.merchant_purchased_days.append(game.day)
	var first_day: int = game.merchant_offers_day
	var wood := int(game.resources["wood"])
	var stone := int(game.resources["stone"])
	var berries := int(game.resources["berries"])
	var herbs := int(game.resources["herbs"])
	game.begin_dusk()
	game.begin_night()
	game.make_camp()
	check.call(int(game.resources["wood"]) == wood + 17 and int(game.resources["stone"]) == stone + 12
		and int(game.resources["berries"]) == berries + 3 and int(game.resources["herbs"]) == herbs + 3,
		"endless camp: watch 1 pays 17 wood, 12 stone, 3 berries, 3 herbs")
	check.call(game.toasts.any(func(t): return String(t["text"]).contains("+3 BERRIES")),
		"endless camp: the salvage toast shows berries")
	check.call(game.merchant_offers_day != first_day and game.mark_purchase_available(),
		"endless camp: the first camp has a fresh shelf and purchase")
	check.call(game.menu == null and game.gift_available(),
		"endless camp: no menu opens on entry, the gift waits")
	check.call(game.banner["title"] == "MAKE CAMP" and game.next_wave_preview != ""
		and game.next_wave_preview == String(Endless.compose(_per_watch() + 1, game.world_seed)["subtitle"]),
		"endless camp: the next wave's line is shown")

	var cards := _labels(game.build_gift_menu())
	var shelf := game.merchant_offers.duplicate()
	var mark_id := String(game.camp_state["mark"])
	check.call(mark_id != "" and not shelf.has(mark_id)
		and String(FangMarks.mark(mark_id)["family"]) != "widow",
		"endless camp: the mark card is neither on the shelf nor the Widow's")
	var loaded := Game.new()
	for i in range(3):
		loaded = Game.new()
		check.call(loaded.try_resume("endless"), "endless camp: reload %d" % i)
		SaveGame.save_run(loaded)
	check.call(int(loaded.resources["wood"]) == int(game.resources["wood"])
		and int(loaded.resources["stone"]) == int(game.resources["stone"]), "endless camp: reloading never pays again")
	check.call(_labels(loaded.build_gift_menu()) == cards and loaded.merchant_offers == shelf,
		"endless camp: the same cards and shelf after reload")
	check.call(loaded.next_wave_preview == game.next_wave_preview,
		"endless camp: the preview line survives reload")

	var fire: Vector2 = loaded.world.campfire
	loaded.open_merchant_menu()
	check.call(not _labels(loaded.menu).has("TAKE ONE GIFT"), "endless camp: the trading post has no gift row")
	loaded.menu = null
	check.call(_stand(loaded, fire) == "E — TAKE YOUR GIFT" and loaded.menu == null,
		"endless camp: the fire offers the gift")
	_stand(loaded, fire, true)
	check.call(loaded.menu != null and loaded.menu["kind"] == "gift", "endless camp: E at the fire opens the gift")
	loaded.execute_menu_option(_labels(loaded.menu).find("BACK"))
	check.call(loaded.menu == null and loaded.gift_available(), "endless camp: BACK only closes the gift menu")
	_stand(loaded, fire, true)
	loaded.execute_menu_option(_labels(loaded.menu).find("SUPPLIES"))
	check.call(not loaded.gift_available(), "endless camp: one pick only")
	loaded.menu = null
	_stand(loaded, fire, true)
	check.call(loaded.menu != null and loaded.menu["kind"] == "merchant",
		"endless camp: a taken gift leaves the trading post at the fire")
	var again := Game.new()
	again.try_resume("endless")
	check.call(not again.gift_available() and int(again.resources["wood"]) == int(game.resources["wood"]) + 17,
		"endless camp: the pick and its supplies are saved")

	# R14: one mark a camp.
	again.resources = {"wood": 0, "stone": 0, "berries": 99, "herbs": 99}
	check.call(again.buy_mark(String(again.merchant_offers[0])), "endless camp: a mark can be bought")
	check.call(not again.buy_mark(String(again.merchant_offers[1])), "endless camp: only one a camp")

	again.menu = null
	again.wave_offset = _per_watch() * 4
	again.make_camp()
	check.call(_is_bundle(again._salvage_bundle(), 30, 18), "endless camp: watch 5 pays 30, 18, 3, 3")
	again.wave_offset = _per_watch() * 10
	check.call(_is_bundle(again._salvage_bundle(), 30, 18), "endless camp: salvage stops growing")


static func _test_idle_and_work(check: Callable) -> void:
	var game := _camp()
	game.world.critters[0].alive = false
	SaveGame.save_run(game)
	var reloaded := Game.new()
	reloaded.try_resume("endless")
	check.call(not reloaded.world.critters[0].alive and reloaded.world.critters[1].alive,
		"endless camp: only the dead critters stay dead")
	game.menu = null
	game.dog.hp = 50.0
	game.world.tent.hp = 60.0
	var stock := JSON.stringify(game.resources)
	for i in range(3000):
		game.update(0.1)
	check.call(game.phase == "camp" and is_equal_approx(game.dog.hp, 50.0)
		and is_equal_approx(game.world.tent.hp, 60.0) and JSON.stringify(game.resources) == stock,
		"endless camp: five minutes change no HP or resource")

	var node = game.world.nodes[0]
	game.dog.x = node.x
	game.dog.y = node.y - 4.0
	game.update(0.1)
	check.call(game.prompt == null or not String(game.prompt["text"]).contains("GATHER"),
		"endless camp: nothing can be gathered")
	check.call(_stand(game, Vector2(game.world.tent.x, game.world.tent.y + 2.0)) == "E — THE TRADING POST",
		"endless camp: the tent stays the trading post while a gift waits")
	_stand(game, game.world.campfire)
	Input.action_press("call_night")
	game.update(0.1)
	Input.action_release("call_night")
	check.call(game.prompt != null and game.prompt["text"] == "ENDING CAMP — YOUR GIFT WILL BE LOST",
		"endless camp: holding N by the fire warns about the gift")
	game.update(0.1)

	game.resources = {"wood": 99, "stone": 99, "berries": 9, "herbs": 9}
	check.call(game.begin_placement(), "endless camp: placement is allowed")
	game.cancel_placement()
	check.call(game.try_place_build("arrow", game.world.build_spots[0]), "endless camp: a tower is built")
	var loaded := Game.new()
	loaded.try_resume("endless")
	check.call(loaded.slots_used() == 1, "endless camp: the build is saved")
	game.open_pad_menu(game.world.pads[0])
	check.call(_labels(game.menu)[0].begins_with("UPGRADE"), "endless camp: the full tower menu")
	game.execute_menu_option(0)
	loaded = Game.new()
	loaded.try_resume("endless")
	check.call((loaded.world.pads[0].tower as Tower).level == 2, "endless camp: the upgrade is saved")


static func _test_cards(check: Callable) -> void:
	var game := _camp()
	var id := String(game.camp_state["mark"])
	var held := FangMarks.stacks(game.marks, id)
	check.call(game.take_gift("mark") and FangMarks.stacks(game.marks, id) == held + 1,
		"endless camp: the mark card gives one stack")
	check.call(not game.take_gift("supplies"), "endless camp: the others are lost")

	game = _camp()
	var slots := game.slots_total
	check.call(game.take_gift("camp") and game.slots_total == slots + 1,
		"endless camp: the camp card adds a slot")

	game = _camp()
	game.slots_total = 5
	game.world.tent.hp = 10.0
	check.call(_labels(game.build_gift_menu()).has("TENT RESTORED TO FULL"),
		"endless camp: at five slots the card restores the tent")
	check.call(game.take_gift("camp") and game.slots_total == 5
		and is_equal_approx(game.world.tent.hp, game.world.tent.maxHp),
		"endless camp: the tent is restored")

	game = _camp()
	for mark in FangMarks.order:
		game.marks[mark] = FangMarks.max_stacks(String(mark))
	game.make_camp()
	check.call(String(game.camp_state["mark"]) == "" and game.build_gift_menu()["options"].size() == 3,
		"endless camp: with every mark owned the card is left out")

	var widow := false
	for seed in range(200):
		var mark := FangMarks.gift_mark(seed, 1, {}, [])
		widow = widow or String(FangMarks.mark(mark)["family"]) == "widow"
	check.call(not widow, "endless camp: no gift is ever a Widow mark")

	for i in range(3):
		game.claim_widow_signature()
	check.call(game.camp_tier_cap() == 4, "endless camp: the third Widow keeps the cap at 4")
