extends RefCounted
## Story 002 self-check: the 128-slot scratch buffer keeps every entry and
## grows to the next power of two above the bound.

const CAPACITY := 128


static func run(check: Callable) -> void:
	_ac11_fits_without_truncation(check)
	_ac11_grows_above_capacity(check)
	_ac11_a_second_build_starts_clean(check)
	_ac12_phase_guard(check)


## A title-phase game whose only sortables are `count` pickups. Tent and fire
## always add two entries, so the entry total is `count + 2`.
static func _game_with_pickups(count: int) -> Game:
	var game := Game.new()
	game.world.nodes = []
	game.world.pads = []
	game.world.critters = []
	game.enemies = []
	game.pickups = []
	for i in count:
		game.pickups.append({"kind": "meat", "x": float(i), "y": float(i),
			"uid": game.alloc_pickup_uid()})
	return game


## The set of ranks a game builds, used by the AC-12 guard probe.
static func _built_ranks(game: Game) -> Dictionary:
	var scratch: Array[WorldView.DepthEntry] = []
	WorldView.build_entries(game, scratch)
	var ranks := {}
	for entry in scratch:
		ranks[entry.rank] = true
	return ranks


## AC-11: 115, 116 and 128 entries all fit and none is truncated.
static func _ac11_fits_without_truncation(check: Callable) -> void:
	for total in [115, 116, 128]:
		var scratch: Array[WorldView.DepthEntry] = []
		WorldView.build_entries(_game_with_pickups(total - 2), scratch)
		check.call(scratch.size() == total,
			"%d entries are kept, none truncated" % total)


## AC-11: 129 entries grow the buffer to 256 and record the overflow.
static func _ac11_grows_above_capacity(check: Callable) -> void:
	WorldView.buffer_capacity = CAPACITY
	WorldView.buffer_overflows = 0
	var scratch: Array[WorldView.DepthEntry] = []
	WorldView.build_entries(_game_with_pickups(127), scratch)
	check.call(scratch.size() == 129, "129 entries are kept, none truncated")
	check.call(WorldView.buffer_capacity == 256,
		"129 entries grow the buffer to 256")
	check.call(WorldView.buffer_overflows == 129,
		"the 129-entry overflow is recorded")


## AC-11: a second build clears the scratch list; it does not append a second
## copy of the first frame's entries.
static func _ac11_a_second_build_starts_clean(check: Callable) -> void:
	var scratch: Array[WorldView.DepthEntry] = []
	var game := _game_with_pickups(113)
	WorldView.build_entries(game, scratch)
	var first := scratch.size()
	WorldView.build_entries(game, scratch)
	check.call(scratch.size() == first, "the second build does not repeat the first")
	check.call(scratch.size() == 115, "the second build keeps all 115 entries")


## AC-12: the title phase builds no dog and no Rowan entry; the day phase
## builds both. The live `_draw` path calls `build_entries`, so this probe
## covers the guard that `_draw` relies on.
static func _ac12_phase_guard(check: Callable) -> void:
	var title_ranks := _built_ranks(_game_with_pickups(0))
	check.call(not title_ranks.has(WorldView.RANK_BY_KIND["dog"])
		and not title_ranks.has(WorldView.RANK_BY_KIND["rowan"]),
		"title builds no dog and no Rowan entry")
	var day := _game_with_pickups(0)
	day.phase = "day"
	var day_ranks := _built_ranks(day)
	check.call(day_ranks.has(WorldView.RANK_BY_KIND["dog"])
		and day_ranks.has(WorldView.RANK_BY_KIND["rowan"]),
		"day builds a dog and a Rowan entry")
