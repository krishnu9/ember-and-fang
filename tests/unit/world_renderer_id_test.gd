extends RefCounted
## Story 002 self-check: every kind takes its R9 id and the pair `(rank, id)` is
## unique. No real `Game` is built: the table uses the documented ids, and the
## source is scanned for the wiring.

const STAGE := preload("res://tests/staging/world_renderer_stage.gd")
const WORLD_VIEW_PATH := "res://scripts/ui/world_view.gd"
const GAME_PATH := "res://scripts/core/game.gd"
const DOG_PATH := "res://scripts/core/dog.gd"
const ENEMIES_PATH := "res://scripts/core/enemies.gd"

## One documented id per kind. The registry kinds use index 0, the pickup uses
## its allocated uid, and the four singletons use -1 to -4.
const ID_BY_KIND := {
	"node": 0,
	"tower": 0,
	"critter": 0,
	"prop": 0,
	"pickup": 7,
	"tent": -1,
	"fire": -2,
	"rowan": -3,
	"dog": -4,
}


static func run(check: Callable) -> void:
	_ac5_one_entry_per_kind(check)
	_ac5_singleton_ids(check)
	_ac5_fixture_pairs_are_unique(check)
	_ac5_id_sources_are_wired(check)
	_ac5_pickup_uid_is_wired(check)


## AC-5: one entry per kind plus 50 enemies; every `(rank, id)` pair differs
## even though ids repeat across ranks.
static func _ac5_one_entry_per_kind(check: Callable) -> void:
	var entries: Array = []
	for kind in ID_BY_KIND:
		entries.append(WorldView.DepthEntry.new(100.0,
			WorldView.RANK_BY_KIND[kind], 0.0, int(ID_BY_KIND[kind])))
	for i in 50:
		entries.append(WorldView.DepthEntry.new(200.0,
			WorldView.RANK_BY_KIND["enemy"], 0.0, i + 1))
	check.call(entries.size() == 59, "one entry per kind plus 50 enemies")
	var pairs := {}
	for entry in entries:
		pairs[[entry.rank, entry.id]] = true
	check.call(pairs.size() == entries.size(), "every (rank, id) pair is unique")


## AC-5: the four singletons take -1 to -4, one value each.
static func _ac5_singleton_ids(check: Callable) -> void:
	var expected := {"tent": -1, "fire": -2, "rowan": -3, "dog": -4}
	for kind in expected:
		var entry := WorldView.DepthEntry.new(100.0, WorldView.RANK_BY_KIND[kind],
			0.0, expected[kind])
		check.call(entry.id == expected[kind],
			"%s stores id %d" % [kind, expected[kind]])


## AC-5: every `(rank, id)` pair in `fixture_full_buffer` is unique.
static func _ac5_fixture_pairs_are_unique(check: Callable) -> void:
	var fixture: Array = STAGE.fixture_full_buffer()
	check.call(fixture.size() == 115, "fixture_full_buffer has 115 entries")
	var pairs := {}
	for entry in fixture:
		pairs[[entry.rank, entry.id]] = true
	check.call(pairs.size() == fixture.size(),
		"every fixture (rank, id) pair is unique")


## AC-5: `build_entries` reads each kind's R9 source: the loop index for the
## three registry kinds, `Enemy.uid`, the pickup uid, and -1 to -4.
static func _ac5_id_sources_are_wired(check: Callable) -> void:
	var source: String = FileAccess.get_file_as_string(WORLD_VIEW_PATH)
	var begin := source.find("static func build_entries")
	var end := source.find("\nfunc ", begin + 1)
	check.call(begin >= 0 and end > begin, "build_entries source is found")
	var body := source.substr(begin, end - begin)
	var expected := {
		"node loop": "for i in game.world.nodes.size()",
		"node id": "game.world.nodes[i].x, i)",
		"tower loop": "for i in game.world.pads.size()",
		"tower id": "pad.tower.x, i)",
		"critter loop": "for i in game.world.critters.size()",
		"critter id": "c.x, i)",
		"enemy id": "e.x, e.uid)",
		"pickup id": "p[\"x\"], p[\"uid\"])",
		"tent id": "game.world.tent.x, -1)",
		"fire id": "game.world.campfire.x, -2)",
		"rowan id": "game.rowan.x, -3)",
		"dog id": "game.dog.x, -4)",
	}
	for label in expected:
		check.call(body.contains(expected[label]), "%s is wired" % label)
	check.call(not body.contains("entries.size()"),
		"ids do not use the old append counter")


## AC-5: `Game.alloc_pickup_uid()` is the pickup id source, both spawn sites
## store the key, and every pickup reset clears the counter.
static func _ac5_pickup_uid_is_wired(check: Callable) -> void:
	var game_source: String = FileAccess.get_file_as_string(GAME_PATH)
	check.call(game_source.contains("func alloc_pickup_uid() -> int:"),
		"Game.alloc_pickup_uid exists")
	check.call(game_source.contains("_next_pickup_uid += 1"),
		"alloc_pickup_uid increments the counter")
	check.call(game_source.contains("var _next_pickup_uid: int = 0"),
		"the pickup counter starts at zero")
	check.call(game_source.count("_next_pickup_uid = 0") == 6,
		"all six pickup reset sites clear the counter")
	check.call(game_source.count("_next_pickup_uid = 0")
		== game_source.count("pickups = []"),
		"the counter resets wherever pickups reset")
	var dog_source: String = FileAccess.get_file_as_string(DOG_PATH)
	var enemies_source: String = FileAccess.get_file_as_string(ENEMIES_PATH)
	check.call(dog_source.contains("\"uid\": game.alloc_pickup_uid()"),
		"the dog meat drop stores a pickup uid")
	check.call(enemies_source.contains("\"uid\": game.alloc_pickup_uid()"),
		"enemy loot stores a pickup uid")
