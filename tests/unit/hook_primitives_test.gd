extends RefCounted
## Story 003: the two primitives the mark effects build on. `Enemies.damage`
## reports what landed; `Dog.hurt` remembers who struck, so a mark can answer.


static func run(check: Callable) -> void:
	_test_damage_reports_what_landed(check)
	_test_hurt_remembers_attacker(check)


static func _test_damage_reports_what_landed(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	var e := Enemies.create(game, "crawler", 0, 200.0, 200.0)
	e.hp = 100.0
	e.armor = 0.0

	var dealt := Enemies.damage(game, e, 12.0, {"silent": true})
	check.call(dealt == 12.0, "hooks: damage returns the amount dealt")
	check.call(e.hp == 88.0, "hooks: damage subtracts the returned amount")

	e.armor = 3.0
	dealt = Enemies.damage(game, e, 10.0, {"silent": true})
	check.call(dealt == 7.0, "hooks: armor is subtracted from the reported damage")

	dealt = Enemies.damage(game, e, 0.2, {"ignoreArmor": true, "silent": true})
	check.call(dealt == 1.0, "hooks: the one-point floor is what a hit reports")

	e.dead = true
	check.call(Enemies.damage(game, e, 12.0, {"silent": true}) == 0.0,
		"hooks: a dead target reports zero damage")


static func _test_hurt_remembers_attacker(check: Callable) -> void:
	var game := Game.new()
	game.start_run()
	var dog = game.dog
	var attacker := Enemies.create(game, "crawler", 0, dog.x + 20.0, dog.y)

	dog.invuln = 0.0
	dog.hp = 50.0
	var before: float = dog.hp
	dog.hurt(game, 9.0, attacker.x, attacker.y, attacker)
	check.call(dog.hurt_by == attacker, "hooks: a blow remembers its attacker")
	check.call(dog.hp < before, "hooks: a blow still costs health")
	check.call(dog.hurtAmount == before - dog.hp,
		"hooks: the damage is reported alongside the attacker")

	# The enemy attack path is the one that must pass it through.
	dog.invuln = 0.0
	dog.hurt_by = null
	attacker.attackCd = 0.0
	Enemies._attack_dog(game, attacker, dog)
	check.call(dog.hurt_by == attacker, "hooks: an enemy attack forwards itself to hurt()")
	check.call(dog.hurtAmount > 0.0, "hooks: an enemy attack reports its damage")

	# A dodge keeps the previous attacker rather than recording a hit that missed.
	var remembered = dog.hurt_by
	dog.invuln = 1.0
	dog.hurt(game, 9.0, attacker.x, attacker.y, attacker)
	check.call(dog.hurt_by == remembered, "hooks: an ignored hit changes nothing")
