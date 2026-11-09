extends RefCounted
## The tent merchant: a root menu over camp upgrades, Fang Marks and trades.
## Three seeded mark offers a day, one purchase per day, berries and herbs only.


static func run(check: Callable) -> void:
	_test_root_menu(check)
	_test_marks_menu(check)
	_test_offers_are_seeded(check)
	_test_purchase_lock(check)
	_test_rewind_keeps_the_purchase(check)
	_test_trades(check)
	_test_marks_disabled(check)


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 99, "stone": 99, "berries": 99, "herbs": 99}
	return game


static func _test_root_menu(check: Callable) -> void:
	var game := _game()
	game.open_merchant_menu()
	check.call(game.menu != null, "merchant: the tent opens the merchant")
	check.call(game.menu["kind"] == "merchant", "merchant: the root menu has its own kind")
	var labels: Array = []
	for opt in game.menu["options"]:
		labels.append(String(opt["label"]))
	check.call(labels == ["CAMP UPGRADES", "FANG MARKS", "TRADE", "LEAVE"],
		"merchant: the root offers upgrades, marks, trades and leave")

	game.execute_menu_option(0)
	check.call(game.menu["kind"] == "camp", "merchant: camp upgrades is a section")
	check.call(game.menu["options"].back()["label"] == "BACK",
		"merchant: the camp section has a back row")
	game.execute_menu_option(game.menu["options"].size() - 1)
	check.call(game.menu["kind"] == "merchant", "merchant: back returns to the root")

	game.execute_menu_option(1)
	check.call(game.menu["kind"] == "marks", "merchant: marks is a section")
	check.call(game.menu["options"].back()["label"] == "BACK",
		"merchant: the marks section has a back row")
	game.execute_menu_option(game.menu["options"].size() - 1)
	check.call(game.menu["kind"] == "merchant", "merchant: marks go back to the root")

	game.execute_menu_option(2)
	check.call(game.menu["kind"] == "trades", "merchant: trade is a section")
	check.call(game.menu["options"].back()["label"] == "BACK",
		"merchant: the trade section has a back row")
	game.execute_menu_option(game.menu["options"].size() - 1)

	game.execute_menu_option(3)
	check.call(game.menu == null, "merchant: leave closes the menu")


static func _test_marks_menu(check: Callable) -> void:
	var game := _game()
	game.open_merchant_marks()
	var rows: int = game.menu["options"].size()
	check.call(rows == game.merchant_offers.size() + 1,
		"merchant: the marks section lists today's offers and a back row")
	for id in game.merchant_offers:
		var def: Dictionary = FangMarks.mark(String(id))
		check.call(String(def.get("family", "")) != "widow",
			"merchant: never offers the Widow's signature")
		check.call(not game.mark_price(String(id)).is_empty(),
			"merchant: every offer has a price")


static func _test_offers_are_seeded(check: Callable) -> void:
	var a := _game()
	a.world_seed = 4242
	a.day = 3
	a.cycle = 2
	a.merchant_offers = []
	a.merchant_offers_day = 0
	a.ensure_merchant_offers()
	var b := _game()
	b.world_seed = 4242
	b.day = 3
	b.cycle = 2
	b.merchant_offers = []
	b.merchant_offers_day = 0
	b.ensure_merchant_offers()
	check.call(a.merchant_offers == b.merchant_offers,
		"merchant: the same day seeds the same offers")
	check.call(a.merchant_offers.size() == int(GameData.merchant().get("offer_count", 3)),
		"merchant: the day offers the configured count")
	check.call(a.merchant_offers_day == 3 and a.merchant_offers_cycle == 2,
		"merchant: the offers remember the day they were seeded for")

	var kept: Array = a.merchant_offers.duplicate()
	a.ensure_merchant_offers()
	check.call(a.merchant_offers == kept, "merchant: reopening the shop keeps the row")

	a.day = 4
	a.ensure_merchant_offers()
	check.call(a.merchant_offers_day == 4, "merchant: a new day re-rolls the row")


static func _test_purchase_lock(check: Callable) -> void:
	var game := _game()
	game.ensure_merchant_offers()
	var id := ""
	for offer in game.merchant_offers:
		if FangMarks.stacks(game.marks, String(offer)) == 0:
			id = String(offer)
			break
	check.call(id != "", "merchant: a fresh run has a buyable offer")
	var price := game.mark_price(id)
	var berries_before: int = game.resources["berries"]
	var herbs_before: int = game.resources["herbs"]
	check.call(game.buy_mark(id), "merchant: the first mark of the day is bought")
	check.call(FangMarks.stacks(game.marks, id) == 1, "merchant: the bought mark is owned")
	check.call(game.resources["berries"] == berries_before - int(price.get("berries", 0)),
		"merchant: the berries are paid")
	check.call(game.resources["herbs"] == herbs_before - int(price.get("herbs", 0)),
		"merchant: the herbs are paid")
	check.call(game.merchant_purchased_days.has(game.day),
		"merchant: the purchase marks the day as spent")
	check.call(game.checkpoint.is_empty() or game.checkpoint.get("marks", {}).has(id),
		"merchant: the checkpoint learns the mark")

	var other := ""
	for offer in game.merchant_offers:
		if String(offer) != id:
			other = String(offer)
			break
	check.call(not game.buy_mark(other), "merchant: the second purchase of the day is refused")
	check.call(FangMarks.stacks(game.marks, other) == 0,
		"merchant: the refused purchase grants nothing")

	game.day += 1
	game.ensure_merchant_offers()
	check.call(game.mark_purchase_available(), "merchant: a new day allows a new purchase")


static func _test_rewind_keeps_the_purchase(check: Callable) -> void:
	var game := _game()
	game.capture_checkpoint()
	game.ensure_merchant_offers()
	var id := String(game.merchant_offers[0])
	check.call(game.buy_mark(id), "merchant: a mark is bought before the rewound night")
	check.call(game.restore_checkpoint(), "merchant: the checkpoint rewinds")
	game.resources = {"wood": 99, "stone": 99, "berries": 99, "herbs": 99}
	game.ensure_merchant_offers()
	check.call(not game.buy_mark(String(game.merchant_offers[0])),
		"merchant: the replayed day cannot buy again")


static func _test_trades(check: Callable) -> void:
	var game := _game()
	var trades: Array = GameData.merchant().get("trades", [])
	check.call(not trades.is_empty(), "merchant: the trade table loads")
	game.open_merchant_trades()
	check.call(game.menu["options"].size() == trades.size() + 1,
		"merchant: the trade section lists every trade and a back row")
	var trade: Dictionary = trades[0]
	var cost: Dictionary = trade["cost"]
	var gain: Dictionary = trade["gain"]
	var before := game.resources.duplicate()
	check.call(game.do_trade(trade), "merchant: a trade goes through")
	for resource in cost:
		check.call(game.resources[resource] == int(before[resource]) - int(cost[resource]),
			"merchant: the trade pays %s" % resource)
	for resource in gain:
		check.call(game.resources[resource] == int(before[resource]) + int(gain[resource]),
			"merchant: the trade gains %s" % resource)
	check.call(game.do_trade(trade), "merchant: a trade is repeatable")

	game.resources = {"wood": 0, "stone": 0, "berries": 0, "herbs": 0}
	check.call(not game.do_trade(trade), "merchant: an unaffordable trade is refused")


static func _test_marks_disabled(check: Callable) -> void:
	var game := _game()
	game.marks_enabled = false
	game.open_merchant_marks()
	check.call(game.merchant_offers.is_empty(), "merchant: no offers without marks")
	check.call(game.menu["options"].size() == 1,
		"merchant: no mark rows without marks, only the back row")
	check.call(not game.buy_mark("guard"), "merchant: nothing can be bought without marks")
