class_name Tutorial
extends RefCounted
## First-run teaching beats. `Game.tutorial` is null once finished or skipped.
##
## Beats advance on the verb the next beat needs, so the player learns by doing.
## v1.1 keeps the top centre clear for the north lane, so the tutorial reuses
## the bottom-right hint slot and marks its target in the world.

const STEPS := [
	{"hint": "TAP OR HOLD E AT A TREE, ROCK OR BUSH", "done": "gathered"},
	{"hint": "STAND ON A RING. BUILD THE BRAMBLE.", "done": "tower"},
	{"hint": "HOLD N TO CALL NIGHTFALL", "done": "night"},
	{"hint": "LMB OR J TO BITE A SPIDER", "done": "bit"},
]

var index: int = 0


func hint() -> String:
	return STEPS[index]["hint"]


func update(game) -> void:
	while index < STEPS.size() and _done(game, STEPS[index]["done"]):
		index += 1
	if index < STEPS.size():
		return
	game.tutorial = null
	SaveGame.save_tutorial_done()
	game.toast("THE FIRE KNOWS THE WAY. SO WILL YOU.", Palette.C["gold"], 4.0)


## Where the in-world marker points, or Vector2.INF for "nowhere".
func target(game) -> Vector2:
	match STEPS[index]["done"]:
		"gathered":
			var node = _nearest(game, game.world.nodes, func(n): return n.charges > 0)
			return Vector2(node.x, node.y - 8.0) if node != null else Vector2.INF
		"tower":
			var pad = _nearest(game, game.world.pads, func(p): return p.tower == null)
			return Vector2(pad.x, pad.y) if pad != null else Vector2.INF
		"bit":
			var enemy = _nearest(game, game.enemies, func(e): return not e.dead)
			return Vector2(enemy.x, enemy.y - 10.0) if enemy != null else Vector2.INF
	return Vector2.INF


func _done(game, id: String) -> bool:
	match id:
		"gathered":
			return game.hints.get("gathered", false)
		"tower":
			for pad in game.world.pads:
				if pad.tower != null:
					return true
			return false
		"night":
			return game.phase == "dusk" or game.phase == "night"
		"bit":
			return game.hints.get("bit", false)
	return false


func _nearest(game, list: Array, keep: Callable):
	var best = null
	var best_d := INF
	for obj in list:
		if not keep.call(obj):
			continue
		var d: float = Util.dist(game.dog.x, game.dog.y, obj.x, obj.y)
		if d < best_d:
			best_d = d
			best = obj
	return best
