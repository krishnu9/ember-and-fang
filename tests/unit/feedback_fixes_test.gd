extends RefCounted
## Regression checks from the two-night playtest:
## 1. a dog wedged inside a collider can move again;
## 2. no resource node sits behind the ability bar;
## 3. a fallen defense breaks and is repaired for less than a rebuild.


static func run(check: Callable) -> void:
	_test_depenetration(check)
	_test_knockback_trap(check)
	_test_bottom_nodes(check)
	_test_broken_defense(check)


static func _test_depenetration(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	var node = game.world.nodes[0]
	var dog := Dog.new(node.x, node.y)
	var before := Util.dist(dog.x, dog.y, node.x, node.y - 2.0)
	Util.move_circle(dog, 2.0, 0.0, game.world.colliders, WorldLayout.BOUNDS)
	var after := Util.dist(dog.x, dog.y, node.x, node.y - 2.0)
	check.call(after > before or after >= 10.0, "movement: dog escapes a collider it spawned inside")
	check.call(is_finite(dog.x) and is_finite(dog.y), "movement: position stays finite")


## Reproduces the live report: a spider's knockback pushes the dog into a tree,
## after which no direction moves him.
static func _test_knockback_trap(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	var node = game.world.nodes[0]
	var dog := Dog.new(node.x, node.y - 2.0 - 11.0)
	for i in range(5):
		dog.invuln = 0.0
		dog.hp = 1000.0
		dog.hurt(game, 0.1, dog.x, dog.y - 20.0)
	var d := Util.dist(dog.x, dog.y, node.x, node.y - 2.0)
	check.call(d >= dog.r + 5.0 - 0.6, "movement: knockback never wedges the dog inside a tree")
	var before := dog.x
	Util.move_circle(dog, 2.0, 0.0, game.world.colliders, WorldLayout.BOUNDS)
	check.call(absf(dog.x - before) > 0.1, "movement: dog can still move after knockback")


static func _test_bottom_nodes(check: Callable) -> void:
	var game := Game.new()
	var bar := Rect2(6, 242, 196, 22)
	var hidden := 0
	for node in game.world.nodes:
		if bar.has_point(Vector2(node.x, node.y)):
			hidden += 1
	check.call(hidden == 0, "layout: no resource node hidden behind the ability bar")


static func _test_broken_defense(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 999, "stone": 999, "berries": 999, "herbs": 999}
	var pad := GameWorld.Pad.new(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	game.world.pads.append(pad)
	var tower := Towers.create(game, "arrow", pad)
	check.call(tower != null and not tower.broken, "defense: starts intact")

	var spent_wood := int(tower.spent.get("wood", 0))
	var cost := Towers.repair_cost(tower)
	check.call(int(cost.get("wood", 0)) < spent_wood, "defense: repair costs less than a rebuild")

	tower.hp = 1.0
	var e := Enemy.new(game, "crawler", 0)
	Enemies._attack_tower(game, e, tower)
	check.call(pad.tower != null, "defense: broken defense stays on the pad")
	check.call(tower.broken, "defense: broken flag set")
	check.call(tower.hp == 0.0, "defense: broken defense has no structure")

	e.x = tower.x + 10.0
	e.y = tower.y
	check.call(Enemies._nearest_tower(game, e) == null, "defense: enemies ignore a broken defense")

	check.call(Towers.repair(game, pad), "defense: repair succeeds with materials")
	check.call(not tower.broken and tower.hp == tower.maxHp, "defense: repair restores full structure")
