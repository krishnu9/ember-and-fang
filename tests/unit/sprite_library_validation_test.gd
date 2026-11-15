extends RefCounted
## Story 002 self-check: the validation rules and the PROP identity.
## The script is preloaded, not reached through the autoload, so the rules are
## exercised without a loaded registry or any file I/O.

const SpriteLibrary := preload("res://scripts/autoload/art_library.gd")

## Expected `prop_index` for each PROP row of the mixed fixture, in table order.
const EXPECTED_PROP_INDICES := {"p1": 0, "p2": 1, "p4": 2}
## The ACTOR rows of the mixed fixture; every one keeps -1.
const EXPECTED_ACTOR_IDS := ["a", "p3"]


static func run(check: Callable) -> void:
	_ac3_odd_width_symmetric_rejected(check)
	_ac3_out_of_range_rejected(check)
	_ac4_prop_indices_distinct(check)
	_ac4_empty_table(check)


## AC-3: a symmetric anchor on an odd width is rejected, and both an `x = w`
## anchor and an even-width symmetric anchor are accepted.
static func _ac3_odd_width_symmetric_rejected(check: Callable) -> void:
	var narrow := _record(Vector2i(4, 16), Vector2i(9, 16))
	var narrow_failures := SpriteLibrary.validate_record(
		"narrow", narrow, Vector2i(9, 16))
	check.call(_names_odd_symmetric(narrow_failures),
		"odd-width symmetric anchor is rejected")

	var edge := _record(Vector2i(18, 16), Vector2i(18, 16))
	var edge_failures := SpriteLibrary.validate_record(
		"edge", edge, Vector2i(18, 16))
	check.call(edge_failures.is_empty(), "x = w anchor is accepted")

	var even := _record(Vector2i(9, 16), Vector2i(18, 16))
	var even_failures := SpriteLibrary.validate_record(
		"even", even, Vector2i(18, 16))
	check.call(even_failures.is_empty(), "even-width symmetric anchor is accepted")


## AC-3: an anchor outside `[0, w] x [0, h]` is rejected on either axis.
static func _ac3_out_of_range_rejected(check: Callable) -> void:
	var size := Vector2i(18, 16)
	var past_right := _record(Vector2i(size.x + 1, size.y), size)
	check.call(_reports_outside(
		SpriteLibrary.validate_record("right", past_right, size)),
		"anchor.x past w is rejected")

	var below_zero := _record(Vector2i(-1, 0), size)
	check.call(_reports_outside(
		SpriteLibrary.validate_record("left", below_zero, size)),
		"anchor.x below 0 is rejected")

	var past_bottom := _record(Vector2i(0, size.y + 1), size)
	check.call(_reports_outside(
		SpriteLibrary.validate_record("bottom", past_bottom, size)),
		"anchor.y past h is rejected")


## AC-4: PROP rows are numbered 0..n-1 in table order and every ACTOR keeps -1.
static func _ac4_prop_indices_distinct(check: Callable) -> void:
	var table := _mixed_table()
	SpriteLibrary.assign_prop_indices(table)

	var prop_count := 0
	var prop_indices: Dictionary = {}
	for sprite_id in table:
		var record: SpriteLibrary.SpriteRecord = table[sprite_id]
		if record.role == SpriteLibrary.SpriteRecord.Role.PROP:
			prop_count += 1
			prop_indices[record.prop_index] = true
	check.call(prop_count == EXPECTED_PROP_INDICES.size(),
		"three PROP rows are numbered")
	check.call(prop_indices.size() == EXPECTED_PROP_INDICES.size(),
		"every PROP has a distinct index")
	for sprite_id in EXPECTED_PROP_INDICES:
		var record: SpriteLibrary.SpriteRecord = table[sprite_id]
		check.call(record.prop_index == EXPECTED_PROP_INDICES[sprite_id],
			"%s has prop_index %d" % [sprite_id, EXPECTED_PROP_INDICES[sprite_id]])
	for sprite_id in EXPECTED_ACTOR_IDS:
		var record: SpriteLibrary.SpriteRecord = table[sprite_id]
		check.call(record.prop_index == -1, "%s keeps -1" % sprite_id)


## AC-4: an empty table is not an error, and an ACTOR-only table stays at -1.
static func _ac4_empty_table(check: Callable) -> void:
	var empty: Dictionary = {}
	SpriteLibrary.assign_prop_indices(empty)
	check.call(empty.is_empty(), "an empty table stays empty")

	var actors := {
		"a": _record(Vector2i(0, 0), Vector2i(4, 4)),
		"b": _record(Vector2i(4, 4), Vector2i(4, 4)),
	}
	SpriteLibrary.assign_prop_indices(actors)
	var all_minus_one := true
	for sprite_id in actors:
		var record: SpriteLibrary.SpriteRecord = actors[sprite_id]
		if record.prop_index != -1:
			all_minus_one = false
	check.call(all_minus_one, "an ACTOR-only table leaves every index at -1")


## A fixture record; the default role is ACTOR.
static func _record(anchor: Vector2i, size: Vector2i,
		role: int = SpriteLibrary.SpriteRecord.Role.ACTOR) -> SpriteLibrary.SpriteRecord:
	return SpriteLibrary.SpriteRecord.new(anchor, size, role)


## A fixture table that mixes both roles and ends on a PROP.
static func _mixed_table() -> Dictionary:
	return {
		"a": _record(Vector2i(0, 0), Vector2i(4, 4)),
		"p1": _record(Vector2i(0, 0), Vector2i(4, 4),
			SpriteLibrary.SpriteRecord.Role.PROP),
		"p2": _record(Vector2i(0, 0), Vector2i(4, 4),
			SpriteLibrary.SpriteRecord.Role.PROP),
		"p3": _record(Vector2i(0, 0), Vector2i(4, 4)),
		"p4": _record(Vector2i(0, 0), Vector2i(4, 4),
			SpriteLibrary.SpriteRecord.Role.PROP),
	}


static func _names_odd_symmetric(failures: Array[String]) -> bool:
	for failure in failures:
		if failure.contains("symmetric") and failure.contains("odd width"):
			return true
	return false


static func _reports_outside(failures: Array[String]) -> bool:
	for failure in failures:
		if failure.contains("outside"):
			return true
	return false
