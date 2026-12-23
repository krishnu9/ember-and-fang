extends RefCounted
## Story 001 self-check: one sprite registry carries every anchor.

## Hand-written render-pixel anchors, one per registry row (GDD F2 and F3).
const EXPECTED_ANCHORS := {
	"tower_arrow": Vector2i(64, 156),
	"tower_bramble": Vector2i(64, 88),
	"tower_brazier": Vector2i(64, 136),
	"rowan": Vector2i(24, 52),
	"dog": Vector2i(20, 48),
	"crawler": Vector2i(12, 20),
	"runner": Vector2i(12, 20),
	"armored": Vector2i(12, 20),
	"spitter": Vector2i(12, 20),
	"splitter": Vector2i(12, 20),
	"boss": Vector2i(24, 40),
	"rabbit": Vector2i(9, 16),
	"tree": Vector2i(56, 110),
	"bush": Vector2i(28, 38),
	"rock": Vector2i(24, 28),
}


static func run(check: Callable) -> void:
	_ac1_every_record_has_a_vector2i_anchor(check)
	_ac2_full_table_validates_clean(check)
	_ac3_every_enemy_type_has_art(check)


## AC-1: `anchor_of(id)` returns a `Vector2i` for every record, and the table
## holds one row per sprite.
static func _ac1_every_record_has_a_vector2i_anchor(check: Callable) -> void:
	check.call(ArtLibrary.records.size() == EXPECTED_ANCHORS.size(),
		"registry holds one row per sprite")
	for sprite_id in EXPECTED_ANCHORS:
		check.call(ArtLibrary.records.has(sprite_id), "%s has a record" % sprite_id)
		var anchor: Vector2i = ArtLibrary.anchor_of(sprite_id)
		check.call(typeof(anchor) == TYPE_VECTOR2I, "%s anchor is a Vector2i" % sprite_id)
		check.call(anchor == EXPECTED_ANCHORS[sprite_id],
			"%s anchor is %s" % [sprite_id, EXPECTED_ANCHORS[sprite_id]])
	check.call(ArtLibrary.anchor_of("rabbit") != Vector2i(8, 16),
		"rabbit anchor is not the rule's (8, 16)")
	check.call(ArtLibrary.anchor_of("rowan") == Vector2i(ArtLibrary.ROWAN_ANCHOR),
		"rowan anchor is copied, not doubled")


## AC-2: every anchor lies in `[0, w] x [0, h]`, every size equals its texture,
## and `validate_all()` returns an empty failure list over the full table.
static func _ac2_full_table_validates_clean(check: Callable) -> void:
	for sprite_id in ArtLibrary.records:
		var record = ArtLibrary.records[sprite_id]
		check.call(record.anchor.x >= 0 and record.anchor.x <= record.size.x
			and record.anchor.y >= 0 and record.anchor.y <= record.size.y,
			"%s anchor lies in [0, w] x [0, h]" % sprite_id)
	var failures: Array[String] = ArtLibrary.validate_all()
	check.call(failures.is_empty(), "validate_all returns no failures")


## AC-3: every enemy the data files can spawn has a registry row and a loaded
## frame, so no type falls through to `anchor_of()`'s missing-record error.
static func _ac3_every_enemy_type_has_art(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "enemy data loads")
	for enemy_id in GameData.enemies:
		check.call(ArtLibrary.records.has(enemy_id),
			"%s enemy has a sprite record" % enemy_id)
		check.call(ArtLibrary.spiders.has(enemy_id),
			"%s enemy has loaded spider frames" % enemy_id)
