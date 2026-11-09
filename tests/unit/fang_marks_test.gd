extends RefCounted
## Story 001: the mark roster, its validator and the acquisition rules.


static func run(check: Callable) -> void:
	check.call(FangMarks.ensure_loaded(), "marks: the roster loads")
	check.call(FangMarks.defs.size() == 12, "marks: twelve marks")
	var family_count := 0
	var widow_count := 0
	for id in FangMarks.defs:
		var def: Dictionary = FangMarks.defs[id]
		check.call(FangMarks.EFFECTS.has(String(def["effect"])),
			"marks: %s has a handler" % id)
		check.call(FangMarks.FAMILIES.has(String(def["family"])),
			"marks: %s has a known family" % id)
		if String(def["family"]) == "widow":
			widow_count += 1
		else:
			family_count += 1
	check.call(family_count == 9, "marks: nine family marks")
	check.call(widow_count == 3, "marks: three Widow signatures")

	_test_validator(check)
	_test_merchant_pool(check)
	_test_signature_grant(check)
	_test_apply(check)


static func _test_validator(check: Callable) -> void:
	var good := _entry("good", "bite", "burn", "unique", 1)
	check.call(FangMarks.validate_entries([good]) == "", "marks: a valid entry passes")

	var duplicate := [good.duplicate(true), good.duplicate(true)]
	check.call(FangMarks.validate_entries(duplicate).contains("duplicate"),
		"marks: duplicate ids are refused")

	var bad_family := _entry("bad_family", "howl", "burn", "unique", 1)
	check.call(FangMarks.validate_entries([bad_family]).contains("unknown family"),
		"marks: an unknown family is refused")

	var bad_effect := _entry("bad_effect", "bite", "explode", "unique", 1)
	check.call(FangMarks.validate_entries([bad_effect]).contains("no handler"),
		"marks: an effect without a handler is refused")

	var bad_stack := _entry("bad_stack", "bite", "burn", "unique", 2)
	check.call(FangMarks.validate_entries([bad_stack]).contains("must have max 1"),
		"marks: a unique with two stacks is refused")

	var missing := _entry("missing", "bite", "burn", "unique", 1)
	missing.erase("verb")
	check.call(FangMarks.validate_entries([missing]).contains("missing 'verb'"),
		"marks: a missing field is refused")


static func _test_merchant_pool(check: Callable) -> void:
	var a := FangMarks.merchant_offers(4242, 1, 3, {})
	var b := FangMarks.merchant_offers(4242, 1, 3, {})
	check.call(a == b, "marks: the same day shelves the same row")
	check.call(a.size() == 3, "marks: the shelf holds three marks")
	var distinct := {}
	for id in a:
		distinct[id] = true
	check.call(distinct.size() == 3, "marks: the shelf offers distinct marks")
	check.call(a != FangMarks.merchant_offers(4242, 1, 4, {}),
		"marks: a new day reshuffles the shelf")

	var unique_owned := {"echo_step": 1}
	check.call(not FangMarks.merchant_offers(7, 1, 2, unique_owned).has("echo_step"),
		"marks: a taken unique leaves the pool")
	# Stack caps are judged on a shelf with nothing else left to fill it.
	var others_maxed := {}
	for id in FangMarks.defs:
		if String((FangMarks.defs[id] as Dictionary)["family"]) != "widow" and id != "cinder_fang":
			others_maxed[id] = FangMarks.max_stacks(String(id))
	others_maxed["cinder_fang"] = 2
	check.call(FangMarks.merchant_offers(7, 1, 2, others_maxed).has("cinder_fang"),
		"marks: a stackable below its cap stays in the pool")
	others_maxed["cinder_fang"] = 3
	check.call(not FangMarks.merchant_offers(7, 1, 2, others_maxed).has("cinder_fang"),
		"marks: a stackable at its cap leaves the pool")

	var maxed := {}
	for id in FangMarks.defs:
		if String((FangMarks.defs[id] as Dictionary)["family"]) != "widow":
			maxed[id] = FangMarks.max_stacks(String(id))
	check.call(FangMarks.merchant_offers(7, 1, 2, maxed).is_empty(),
		"marks: an exhausted pool shelves nothing")


static func _test_signature_grant(check: Callable) -> void:
	check.call(FangMarks.signature_to_grant({}, 4242, 1) != "",
		"marks: an empty collection has a signature to grant")
	var granted := FangMarks.signature_to_grant({}, 4242, 1)
	check.call(String(FangMarks.mark(granted)["family"]) == "widow",
		"marks: the grant is one of the Widow's signatures")
	check.call(granted == FangMarks.signature_to_grant({}, 4242, 1),
		"marks: the same seed grants the same signature")
	check.call(FangMarks.signature_to_grant({"widows_kiss": 1}, 4242, 1) != "widows_kiss",
		"marks: an owned signature is not granted again")

	var all_owned := {"widows_kiss": 1, "widows_veil": 1, "widows_brood": 1}
	check.call(FangMarks.signature_to_grant(all_owned, 4242, 1) == "",
		"marks: a full set has nothing left to grant")


static func _test_apply(check: Callable) -> void:
	var once := FangMarks.apply({}, "cinder_fang")
	check.call(int(once.get("cinder_fang", 0)) == 1, "marks: apply adds one stack")
	var capped := FangMarks.apply({"cinder_fang": 3}, "cinder_fang")
	check.call(int(capped.get("cinder_fang", 0)) == 3, "marks: apply respects the cap")
	var unchanged := FangMarks.apply({}, "")
	check.call(unchanged.is_empty(), "marks: an empty id grants nothing")
	var original := {}
	FangMarks.apply(original, "guard")
	check.call(original.is_empty(), "marks: apply does not mutate its input")


static func _entry(id: String, family: String, effect: String, kind: String, cap: int) -> Dictionary:
	return {
		"id": id,
		"name": id.to_upper(),
		"family": family,
		"verb": "TEST",
		"effect": effect,
		"stack": {"kind": kind, "max": cap},
		"params": {},
	}
