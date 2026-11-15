extends RefCounted
## Story 001 self-check: `WorldView.depth_before` is a total order over `y`,
## `rank`, `x` and `id`, and every entry stores its R8 rank as an int.

const STAGE := preload("res://tests/staging/world_renderer_stage.gd")
const WORLD_VIEW_PATH := "res://scripts/ui/world_view.gd"

## The R8 rank table, written out here so the check does not read the table it
## verifies.
const EXPECTED_RANKS := {
	"pickup": 0,
	"node": 1,
	"prop": 2,
	"critter": 3,
	"tent": 4,
	"tower": 5,
	"fire": 6,
	"rowan": 7,
	"enemy": 8,
	"dog": 9,
}


static func run(check: Callable) -> void:
	_ac1_depth_before_is_a_total_order(check)
	_ac1_transitive(check)
	_ac2_y_outranks_rank(check)
	_ac2_one_render_pixel_apart(check)
	_ac4_rank_is_stored(check)
	_ac4_comparator_reads_no_dictionary(check)
	_ac12_phase_guard(check)


## AC-12: the title fixture holds no dog and no Rowan entry. The depth fixture
## holds the dog entry; the staging data has no Rowan entry there, so the
## Rowan half of the day guard is proved through `build_entries` in
## `world_renderer_buffer_test.gd`.
static func _ac12_phase_guard(check: Callable) -> void:
	var title: Array = STAGE.fixture_title()
	var title_ranks := {}
	for entry in title:
		title_ranks[entry.rank] = true
	check.call(not title_ranks.has(WorldView.RANK_BY_KIND["dog"])
		and not title_ranks.has(WorldView.RANK_BY_KIND["rowan"]),
		"title fixture has no dog and no Rowan entry")
	var depth: Array = STAGE.fixture_depth()
	var depth_ranks := {}
	for entry in depth:
		depth_ranks[entry.rank] = true
	check.call(depth_ranks.has(WorldView.RANK_BY_KIND["dog"]),
		"depth fixture holds the dog entry")


## AC-1: `depth_before(a, a)` is false, exactly one direction of every distinct
## pair is true, and every permutation of the fixture sorts the same way.
static func _ac1_depth_before_is_a_total_order(check: Callable) -> void:
	var fixture: Array = STAGE.fixture_tied_y()
	check.call(fixture.size() == 6, "fixture_tied_y has six entries")
	for a in fixture:
		check.call(not WorldView.depth_before(a, a),
			"depth_before(a, a) is false for id %d" % a.id)
	for a in fixture:
		for b in fixture:
			if a == b:
				continue
			check.call(WorldView.depth_before(a, b) != WorldView.depth_before(b, a),
				"exactly one direction is true for ids %d and %d" % [a.id, b.id])
	var reference: Array = fixture.duplicate()
	reference.sort_custom(Callable(WorldView, "depth_before"))
	var expected: Array = []
	for entry in reference:
		expected.append(entry.id)
	for order in _permutations(fixture):
		var sorted_order: Array = order.duplicate()
		sorted_order.sort_custom(Callable(WorldView, "depth_before"))
		var ids: Array = []
		for entry in sorted_order:
			ids.append(entry.id)
		check.call(ids == expected, "order %s sorts as %s" % [ids, expected])


## AC-1: over every triple, `a < b` and `b < c` imply `a < c`.
static func _ac1_transitive(check: Callable) -> void:
	var fixture: Array = STAGE.fixture_tied_y()
	for a in fixture:
		for b in fixture:
			for c in fixture:
				if WorldView.depth_before(a, b) and WorldView.depth_before(b, c):
					check.call(WorldView.depth_before(a, c),
						"transitive over ids %d, %d, %d" % [a.id, b.id, c.id])


## AC-2: `y` outranks `rank`. The dog sits between the spider and the prop, and
## a tall prop above a short pickup draws first.
static func _ac2_y_outranks_rank(check: Callable) -> void:
	var sorted_order: Array = STAGE.fixture_depth()
	sorted_order.sort_custom(Callable(WorldView, "depth_before"))
	check.call(sorted_order.size() == 3, "fixture_depth has three entries")
	check.call(sorted_order[0].id == 0, "spider at y = 190 draws first")
	check.call(sorted_order[1].id == 1, "dog at y = 200 draws second")
	check.call(sorted_order[2].id == 2, "prop at y = 210 draws last")
	var tall_prop := WorldView.DepthEntry.new(100.0, WorldView.RANK_BY_KIND["prop"],
		50.0, 0)
	var short_pickup := WorldView.DepthEntry.new(140.0, WorldView.RANK_BY_KIND["pickup"],
		60.0, 1)
	check.call(WorldView.depth_before(tall_prop, short_pickup),
		"a tall prop above a short pickup draws first")


## AC-2: one render pixel of `y` decides the order, whatever the ranks are.
static func _ac2_one_render_pixel_apart(check: Callable) -> void:
	var step: float = 1.0 / WorldLayout.RENDER_SCALE
	var high := WorldView.DepthEntry.new(100.0, WorldView.RANK_BY_KIND["dog"], 40.0, 0)
	var low := WorldView.DepthEntry.new(100.0 + step, WorldView.RANK_BY_KIND["pickup"],
		40.0, 1)
	check.call(WorldView.depth_before(high, low),
		"the entry one render pixel above draws first")
	check.call(not WorldView.depth_before(low, high),
		"the entry one render pixel below draws second")


## AC-4: one entry per kind, all ten, and each stored rank equals the R8 value.
static func _ac4_rank_is_stored(check: Callable) -> void:
	var id := 0
	for kind in EXPECTED_RANKS:
		var rank := int(WorldView.RANK_BY_KIND.get(kind, -1))
		check.call(rank == EXPECTED_RANKS[kind],
			"%s maps to R8 rank %d" % [kind, EXPECTED_RANKS[kind]])
		var entry := WorldView.DepthEntry.new(100.0, rank, 0.0, id)
		check.call(entry.rank == EXPECTED_RANKS[kind],
			"%s entry stores rank %d" % [kind, EXPECTED_RANKS[kind]])
		id += 1
	check.call(id == 10, "one entry per kind, all ten")


## AC-4: the comparator source reads `y`, `rank`, `x` and `id` only. It holds
## no `[` indexing and no kind string.
static func _ac4_comparator_reads_no_dictionary(check: Callable) -> void:
	var source: String = FileAccess.get_file_as_string(WORLD_VIEW_PATH)
	var begin := source.find("func depth_before")
	# The body ends at the next declaration, which may be `func` or `static func`.
	var end := _next_declaration(source, begin + 1)
	check.call(begin >= 0 and end > begin, "depth_before source is found")
	# Comments are stripped first: a doc comment that names a forbidden token is
	# not a read of it.
	var body := ""
	for line in source.substr(begin, end - begin).split("\n"):
		if not line.strip_edges().begins_with("#"):
			body += line + "\n"
	for token in ["y", "rank", "x", "id"]:
		check.call(body.contains(token), "depth_before reads %s" % token)
	check.call(not body.contains("["), "depth_before has no dictionary indexing")
	check.call(not body.contains("kind"), "depth_before has no kind string")


## Index of the next top-level function declaration after `from`, or -1.
static func _next_declaration(source: String, from: int) -> int:
	var plain := source.find("\nfunc ", from)
	var stat := source.find("\nstatic func ", from)
	if stat < 0:
		return plain
	if plain < 0:
		return stat
	return mini(plain, stat)


## Every ordering of `items`. A fixture of six entries yields 720 orders.
static func _permutations(items: Array) -> Array:
	if items.size() <= 1:
		return [items.duplicate()]
	var out: Array = []
	for i in items.size():
		var rest: Array = items.duplicate()
		rest.remove_at(i)
		for tail in _permutations(rest):
			var order: Array = [items[i]]
			order.append_array(tail)
			out.append(order)
	return out
