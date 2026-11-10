extends RefCounted
## Story 004: the merchant's marks menu carries each mark's own effect text and
## numbers on the option, and reserves room for the strip that draws them.


static func run(check: Callable) -> void:
	_test_every_mark_has_detail(check)
	_test_no_params_falls_back_to_desc(check)
	_test_menu_options_carry_detail(check)
	_test_layout_reserves_the_strip(check)
	_test_camp_layout_unchanged(check)
	_test_sold_out_keeps_row_and_detail(check)


static func _game() -> Game:
	var game := Game.new()
	game.start_run()
	game.ensure_merchant_offers()
	return game


static func _test_every_mark_has_detail(check: Callable) -> void:
	FangMarks.ensure_loaded()
	var game := _game()
	check.call(FangMarks.order.size() == 12, "detail: the roster still holds 12 marks")
	var missing: Array = []
	var unnumbered: Array = []
	for id in FangMarks.order:
		var mark_id := String(id)
		var def := FangMarks.mark(mark_id)
		var detail := game._mark_detail(def)
		if detail.strip_edges() == "":
			missing.append(mark_id)
		if not detail.contains(String(def.get("desc", ""))):
			missing.append(mark_id)
		var params: Dictionary = def.get("params", {})
		if not params.is_empty():
			# The second line carries the numbers, keyed and upper-cased.
			var key := String(params.keys()[0]).to_upper().replace("_", " ")
			if not detail.contains(key):
				unnumbered.append(mark_id)
	check.call(missing.is_empty(), "detail: every mark renders its own effect text")
	check.call(unnumbered.is_empty(), "detail: every mark with params renders its numbers")


static func _test_no_params_falls_back_to_desc(check: Callable) -> void:
	var game := _game()
	var bare := game._mark_detail({"desc": "A WIDER ARC", "params": {}})
	check.call(bare == "A WIDER ARC", "detail: no params leaves the description alone")
	var absent := game._mark_detail({"desc": "JUST A LINE"})
	check.call(absent == "JUST A LINE", "detail: a missing params key is not a blank strip")
	check.call(not bare.contains("\n"), "detail: a paramless mark stays one line")


static func _test_menu_options_carry_detail(check: Callable) -> void:
	var game := _game()
	var menu := game.build_merchant_marks_menu()
	var marks: int = game.merchant_offers.size()
	check.call(menu["options"].size() == marks + 1, "detail: the marks menu keeps its back row")
	var bad: Array = []
	for i in range(marks):
		var opt: Dictionary = menu["options"][i]
		var mark_id := String(game.merchant_offers[i])
		if String(opt.get("detail", "")) == "":
			bad.append(mark_id)
		if String(opt.get("stock", "")) != "%d/%d" % [
				FangMarks.stacks(game.marks, mark_id), FangMarks.max_stacks(mark_id)]:
			bad.append(mark_id)
	check.call(bad.is_empty(), "detail: each offer carries a detail line and its held/cap")
	var back: Dictionary = menu["options"][marks]
	check.call(not back.has("detail"), "detail: the back row has no detail of its own")


static func _test_layout_reserves_the_strip(check: Callable) -> void:
	var game := _game()
	game.menu = game.build_merchant_marks_menu()
	var layout: Dictionary = game.menu_layout()
	check.call(layout.has("detail"), "detail: the marks layout exposes a strip rect")
	if not layout.has("detail"):
		return
	var strip: Rect2 = layout["detail"]
	var rows: Array = layout["rows"]
	var last: Rect2 = rows[rows.size() - 1]
	check.call(strip.position.y > last.position.y + last.size.y - 1,
		"detail: the strip sits below the last row")
	check.call(strip.position.y + strip.size.y + 10 < layout["y"] + layout["h"] - 7,
		"detail: the strip clears the footer line")
	check.call(layout["y"] >= 0.0 and layout["y"] + layout["h"] <= 270.0,
		"detail: the taller marks panel stays on screen")


static func _test_camp_layout_unchanged(check: Callable) -> void:
	var game := _game()
	game.menu = game.build_camp_menu()
	check.call(not game.menu_layout().has("detail"), "detail: only the marks menu gets a strip")
	# Six rows is the tallest list the panel has to hold, whatever the camp menu
	# happens to offer on a given day.
	var six: Array = []
	for i in range(6):
		six.append({"label": "ROW %d" % i})
	game.menu = {
		"kind": "camp",
		"title": "CAMP UPGRADES",
		"subtitle": "",
		"options": six,
		"index": 0,
	}
	var layout: Dictionary = game.menu_layout()
	check.call(not layout.has("detail"), "detail: a six-row camp list has no strip")
	check.call(layout["rowH"] < 34.0, "detail: a six-row camp list still tightens its rows")
	check.call(layout["y"] >= 0.0 and layout["y"] + layout["h"] <= 270.0,
		"detail: the six-row camp panel still fits the frame")


static func _test_sold_out_keeps_row_and_detail(check: Callable) -> void:
	var game := _game()
	game.merchant_purchased_days.append(game.day)
	var menu := game.build_merchant_marks_menu()
	check.call(String(menu["subtitle"]) == "SOLD OUT TODAY", "detail: the sold-out subtitle stays")
	var opt: Dictionary = menu["options"][0]
	check.call(String(opt["desc"]) == "SOLD TODAY", "detail: a sold-out row still reads SOLD TODAY")
	check.call(String(opt.get("detail", "")) != "", "detail: a sold-out mark keeps its detail")
