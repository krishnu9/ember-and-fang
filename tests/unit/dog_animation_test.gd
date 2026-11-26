extends RefCounted
## The dog animation state machine (ADR-0004). The dog owns a dt-driven clock,
## so the tests drive it without a renderer or a frame.


static func run(check: Callable) -> void:
	_fresh_dog_idles(check)
	_locmotion_frames(check)
	_action_frames(check)
	_priority(check)
	_override_freezes(check)
	_triggers_and_cancellation(check)
	_reset(check)


## A fresh dog stands on the first idle frame.
static func _fresh_dog_idles(check: Callable) -> void:
	var dog := Dog.new(0.0, 0.0)
	check.call(dog.anim_state() == "idle", "a fresh dog idles")
	check.call(dog.anim_frame() == 0, "a fresh dog starts on frame 0")


## Idle advances at 4 fps and run at 10 fps; both wrap.
static func _locmotion_frames(check: Callable) -> void:
	var dog := Dog.new(0.0, 0.0)
	dog.anim_time = 0.3
	check.call(dog.anim_frame() == 1, "idle advances at 4 fps")
	dog.moving = true
	check.call(dog.anim_state() == "run", "moving selects run")
	check.call(dog.anim_frame() == 3, "run advances at 10 fps")
	dog.anim_time = 1.0
	check.call(dog.anim_frame() == 4, "run wraps into the 6-frame loop")


## Each action maps its own timer onto its own frame count, and the last frame
## clamps instead of running off the end of the sequence.
static func _action_frames(check: Callable) -> void:
	var dog := Dog.new(0.0, 0.0)
	dog.biteTimer = Dog.ATTACK_TIME
	check.call(dog.anim_state() == "attack", "the bite timer selects attack")
	check.call(dog.anim_frame() == 0, "attack starts on frame 0")
	dog.biteTimer = Dog.ATTACK_TIME - 0.2
	check.call(dog.anim_frame() == 3, "attack maps elapsed time at 18 fps")
	dog.biteTimer = 0.001
	check.call(dog.anim_frame() == 5, "attack clamps on its last frame")

	dog.biteTimer = 0.0
	dog.hurtTimer = Dog.HURT_TIME - 0.25
	check.call(dog.anim_state() == "hurt", "the hurt timer selects hurt")
	check.call(dog.anim_frame() == 3, "hurt maps elapsed time at 14 fps")

	dog.hurtTimer = 0.0
	dog.barkTimer = Dog.BARK_TIME
	check.call(dog.anim_state() == "bark", "the bark timer selects bark")
	dog.barkTimer = 0.0
	dog.eatTimer = Dog.EAT_TIME
	check.call(dog.anim_state() == "eat", "the eat timer selects eat")


## Hurt outranks attack and bark; ko outranks everything.
static func _priority(check: Callable) -> void:
	var dog := Dog.new(0.0, 0.0)
	dog.biteTimer = Dog.ATTACK_TIME
	dog.barkTimer = Dog.BARK_TIME
	check.call(dog.anim_state() == "attack", "attack outranks bark")
	dog.hurtTimer = Dog.HURT_TIME
	check.call(dog.anim_state() == "hurt", "hurt outranks attack")
	dog.ko = Dog.KO_FPS
	check.call(dog.anim_state() == "ko", "ko outranks hurt")


## The capture override freezes both the tag and the frame.
static func _override_freezes(check: Callable) -> void:
	var dog := Dog.new(0.0, 0.0)
	dog.anim_override = "attack"
	dog.anim_override_frame = 4
	check.call(dog.anim_state() == "attack", "the override selects its tag")
	check.call(dog.anim_frame() == 4, "the override holds its frame")
	dog.anim_override_frame = 99
	check.call(dog.anim_frame() == 5, "an out-of-range override clamps")
	dog.anim_override = "nonesuch"
	check.call(dog.anim_state() == "idle", "an unknown override falls through")


## The real triggers set their timers, and a hit cancels every action.
static func _triggers_and_cancellation(check: Callable) -> void:
	var game := _game()
	var dog := game.dog

	dog.try_bite(game)
	check.call(dog.anim_state() == "attack", "try_bite starts the attack")

	dog.biteTimer = 0.0
	dog.try_bark(game)
	check.call(dog.anim_state() == "bark", "try_bark starts the bark")

	dog.barkTimer = 0.0
	game.resources["berries"] = 1
	dog.healCd = 0.0
	dog.hp = 10.0
	dog.eat_berry(game)
	check.call(dog.anim_state() == "eat", "an accepted berry starts the eat")

	dog.invuln = 0.0
	dog.hurt(game, 1.0)
	check.call(dog.anim_state() == "hurt", "a hit starts the hurt")
	check.call(dog.biteTimer == 0.0 and dog.barkTimer == 0.0 and dog.eatTimer == 0.0,
		"a hit cancels every action timer")

	# KO replaces the hurt pose and holds the collapse clock at zero.
	dog.invuln = 0.0
	dog.hp = 1.0
	dog.hurt(game, 99.0)
	check.call(dog.anim_state() == "ko", "a lethal hit starts the ko")
	check.call(dog.anim_frame() == 0, "ko starts collapsed-frame 0 of the clock")


## A reset clears the clock and every action timer.
static func _reset(check: Callable) -> void:
	var dog := Dog.new(0.0, 0.0)
	dog.anim_time = 2.0
	dog.biteTimer = 0.2
	dog.hurtTimer = 0.1
	dog.barkTimer = 0.1
	dog.eatTimer = 0.1
	dog.reset_animation()
	check.call(dog.anim_time == 0.0 and dog.biteTimer == 0.0 and dog.hurtTimer == 0.0
		and dog.barkTimer == 0.0 and dog.eatTimer == 0.0,
		"reset_animation clears the clock")
	check.call(dog.anim_state() == "idle", "a reset dog idles")


## A bare game fixture: no nodes, no critters, nothing that draws.
static func _game() -> Game:
	var game := Game.new()
	game.phase = "day"
	game.world.nodes = []
	game.world.pads = []
	game.world.critters = []
	game.enemies = []
	game.pickups = []
	game.rowan = null
	game.dog.x = 240.0
	game.dog.y = 200.0
	game.dog.invuln = 0.0
	game.dog.hurtFlash = 0.0
	return game
