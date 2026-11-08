class_name Dog
extends RefCounted
## Sir Pip. Port of the Dog class in player.js.

var x: float
var y: float
var r: float = 5.5
var maxHp: float = 95.0
var hp: float = 95.0
var speed: float = 84.0
var facing: int = 1
var moving: bool = false
var aim: float = 0.0
var biteCd: float = 0.0
var dashCd: float = 0.0
var dash: float = 0.0
var dashDX: float = 0.0
var dashDY: float = 0.0
var dashHits: Dictionary = {}
var barkCd: float = 0.0
var invuln: float = 0.0
var hurtFlash: float = 0.0
var ko: float = 0.0
var koMax: float = 8.0
var healCd: float = 0.0
var footTimer: float = 0.0
var weaponLevel: int = 0
var armorLevel: int = 0
var bonus_hp: float = 0.0
var biteTimer: float = 0.0
var dashTrail: float = 0.0
var slowTimer: float = 0.0
var slowMul: float = 1.0


func _init(px: float, py: float) -> void:
	x = px
	y = py


var alive: bool:
	get:
		return ko <= 0.0


func effective_max_hp(game) -> float:
	return maxHp + game.upgrades["armor"] * 18.0 + bonus_hp


func aim_angle(game) -> float:
	if game.mouse["inside"]:
		return atan2(game.mouse["y"] - (y - 8.0), game.mouse["x"] - x)
	return 0.0 if facing > 0 else PI


func update(game, dt: float) -> void:
	weaponLevel = game.upgrades["weapon"]
	armorLevel = game.upgrades["armor"]

	biteCd = maxf(0.0, biteCd - dt)
	dashCd = maxf(0.0, dashCd - dt)
	barkCd = maxf(0.0, barkCd - dt)
	invuln = maxf(0.0, invuln - dt)
	hurtFlash = maxf(0.0, hurtFlash - dt)
	healCd = maxf(0.0, healCd - dt)
	dash = maxf(0.0, dash - dt)
	biteTimer = maxf(0.0, biteTimer - dt)
	slowTimer = maxf(0.0, slowTimer - dt)
	if slowTimer == 0.0:
		slowMul = 1.0

	if ko > 0.0:
		ko -= dt
		if ko <= 0.0:
			ko = 0.0
			hp = ceilf(effective_max_hp(game) * 0.55)
			x = game.world.tent.x + 12.0
			y = game.world.tent.y + 18.0
			invuln = 2.4
			game.toast("SIR PIP LIMPS BACK TO THE FIRE!", Palette.C["gold"], 3.0)
			Audio.sfx("upgrade")
			Particles.spawn_ring(game, x, y, Palette.C["gold"], 26, 60, 0.5)
		return

	if game.phase == "day" and hp < effective_max_hp(game):
		hp = minf(effective_max_hp(game), hp + dt * 0.9)

	var menu_open := game.menu != null
	var axis: Vector2 = Vector2.ZERO if menu_open else game.axis()
	aim = aim_angle(game)
	if absf(cos(aim)) > 0.15:
		facing = -1 if cos(aim) < 0.0 else 1

	if dash > 0.0:
		Util.move_circle(self, dashDX * 330.0 * dt, dashDY * 330.0 * dt, game.world.colliders, WorldLayout.BOUNDS)
		moving = true
		dashTrail -= dt
		if dashTrail <= 0.0:
			dashTrail = 0.025
			Particles.spawn_particles(game, x, y - 4.0, 1, {
				"colors": [Palette.C["blue3"], Palette.C["blue4"], Palette.C["cream"]],
				"speed": 8,
				"gravity": 0,
				"life": 0.3,
				"size": 1,
			})
		for e in game.enemies:
			if e.dead or dashHits.has(e.uid):
				continue
			if Util.dist(x, y, e.x, e.y) < 15.0 + (10.0 if e.type == "boss" else 0.0):
				dashHits[e.uid] = true
				Enemies.damage(game, e, 17.0 + weaponLevel * 3.0, {
					"knock": 40,
					"color": Palette.C["blue4"],
					"crit": false,
				})
				Particles.spawn_particles(game, e.x, e.y - 5.0, 5, {
					"colors": [Palette.C["blue4"], Palette.C["cream"], Palette.C["web"]],
					"speed": 50,
					"gravity": 90,
					"life": 0.4,
				})
	else:
		if axis.x != 0.0 or axis.y != 0.0:
			Util.move_circle(self, axis.x * speed * slowMul * dt, axis.y * speed * slowMul * dt,
				game.world.colliders, WorldLayout.BOUNDS)
			moving = true
			footTimer -= dt
			if footTimer <= 0.0:
				footTimer = 0.19
				Particles.spawn_dust(game, x, y, 1, Palette.C["dirt4"])
		else:
			moving = false

	if menu_open:
		moving = false
		return

	# Bite
	if (game.mouse["clicked"] or game.pressed("bite")) and biteCd <= 0.0:
		try_bite(game)

	# Dash
	if game.pressed("dash") and dashCd <= 0.0:
		try_dash(game, axis)

	# Bark
	if game.pressed("bark") and barkCd <= 0.0:
		try_bark(game)

	# Eat a berry
	if game.pressed("eat") and healCd <= 0.0:
		eat_berry(game)


func try_bite(game) -> void:
	biteCd = 0.34
	biteTimer = 0.16
	var angle := aim
	var reach := 24.0
	var hit_any := false
	for e in game.enemies:
		if e.dead:
			continue
		var d := Util.dist(x, y - 6.0, e.x, e.y - 4.0)
		if d > reach + e.r:
			continue
		var to_e := atan2(e.y - 4.0 - (y - 6.0), e.x - x)
		if absf(Util.angle_diff(angle, to_e)) > 1.15:
			continue
		hit_any = true
		var crit := randf() < 0.14
		var dmg: float = (9.0 + weaponLevel * 4.0) * (2.0 if crit else 1.0)
		Enemies.damage(game, e, dmg, {
			"knock": 26,
			"crit": crit,
			"color": Palette.C["gold"] if crit else Palette.C["cream"],
			"angle": angle,
		})
		Particles.spawn_particles(game, e.x, e.y - 6.0, 7 if crit else 4, {
			"colors": [Palette.C["gold"], Palette.C["ember"], Palette.C["cream"]] if crit else [Palette.C["web"], Palette.C["purple4"], Palette.C["cream2"]],
			"speed": 55,
			"gravity": 130,
			"life": 0.35,
			"angle": angle,
			"spread": 1.6,
		})
		if crit:
			Particles.spawn_text(game, "CRIT!", e.x, e.y - 20.0, Palette.C["gold"], {"scale": 1})
			Audio.sfx("crit")

	# Hunt small critters for food.
	for c in game.world.critters:
		if not c.alive:
			continue
		var d := Util.dist(x, y - 6.0, c.x, c.y - 4.0)
		if d > reach + c.r:
			continue
		var to_c := atan2(c.y - 4.0 - (y - 6.0), c.x - x)
		if absf(Util.angle_diff(angle, to_c)) > 1.15:
			continue
		hit_any = true
		c.hp -= 1
		c.hurtFlash = 0.2
		Particles.spawn_particles(game, c.x, c.y - 4.0, 4, {
			"colors": [Palette.C["cream"], Palette.C["cream3"], Palette.C["red"]],
			"speed": 40,
			"gravity": 110,
			"life": 0.35,
		})
		if c.hp <= 0:
			c.alive = false
			c.respawn = 22.0
			game.pickups.append({"kind": "meat", "x": c.x, "y": c.y, "life": 26.0})
			Particles.spawn_text(game, "MEAT!", c.x, c.y - 12.0, Palette.C["cream"], {"scale": 1})
			Audio.sfx("pickup")

	Particles.spawn_slash(game, x, y - 8.0, angle, Palette.C["cream"])
	Audio.sfx("biteHit" if hit_any else "bite")
	if hit_any:
		game.hints["bit"] = true
		game.shake = maxf(game.shake, 1.6)


func try_dash(game, axis: Vector2) -> void:
	dashCd = 3.4
	dash = 0.16
	dashHits.clear()
	invuln = maxf(invuln, 0.38)
	dashTrail = 0.0
	var dx := axis.x
	var dy := axis.y
	if dx == 0.0 and dy == 0.0:
		dx = cos(aim)
		dy = sin(aim)
	var len := sqrt(dx * dx + dy * dy)
	if len == 0.0:
		len = 1.0
	dashDX = dx / len
	dashDY = dy / len
	game.stats["dashes"] += 1
	Particles.spawn_ring(game, x, y, Palette.C["blue4"], 16, 50, 0.3)
	Audio.sfx("dash")
	game.shake = maxf(game.shake, 1.2)


func try_bark(game) -> void:
	barkCd = 10.5
	var radius := 60.0
	var dmg: float = 13.0 + weaponLevel * 3.0
	for e in game.enemies:
		if e.dead:
			continue
		var d := Util.dist(x, y - 6.0, e.x, e.y)
		if d > radius:
			continue
		var angle := atan2(e.y - (y - 6.0), e.x - x)
		Enemies.damage(game, e, dmg, {
			"knock": 95,
			"stun": 0.95,
			"color": Palette.C["gold"],
			"angle": angle,
		})
		Particles.spawn_particles(game, e.x, e.y - 5.0, 5, {
			"colors": [Palette.C["gold"], Palette.C["ember"], Palette.C["cream"]],
			"speed": 70,
			"gravity": 100,
			"life": 0.5,
		})
	Particles.spawn_ring(game, x, y - 6.0, Palette.C["gold"], 62, 170, 0.45)
	Particles.spawn_ring(game, x, y - 6.0, Palette.C["cream"], 40, 120, 0.35)
	Particles.spawn_text(game, "BORK!", x, y - 26.0, Palette.C["gold"], {"scale": 1})
	Particles.spawn_particles(game, x, y - 6.0, 14, {
		"colors": [Palette.C["gold"], Palette.C["ember"], Palette.C["cream"]],
		"speed": 90,
		"gravity": 40,
		"life": 0.5,
		"size": 2,
	})
	game.shake = maxf(game.shake, 5.0)
	Audio.sfx("bark")


func eat_berry(game) -> void:
	if game.resources["berries"] <= 0:
		game.toast("NO BERRIES LEFT", Palette.C["red"], 1.2)
		Audio.sfx("error")
		return
	if hp >= effective_max_hp(game):
		game.toast("ALREADY AT FULL HEALTH", Palette.C["cream3"], 1.2)
		return
	healCd = 0.5
	game.resources["berries"] -= 1
	var heal := 20.0
	hp = minf(effective_max_hp(game), hp + heal)
	Particles.spawn_text(game, "+%d" % int(heal), x, y - 20.0, Palette.C["tealGlow"], {"scale": 1})
	Particles.spawn_particles(game, x, y - 6.0, 8, {
		"colors": [Palette.C["tealGlow"], Palette.C["teal"], Palette.C["green5"]],
		"speed": 35,
		"gravity": -15,
		"life": 0.6,
		"size": 1,
	})
	Audio.sfx("pickup")


## The Widow's web. It bypasses invulnerability on purpose: it is crowd control,
## not damage, and a dodge-roll should not make it meaningless.
func apply_web(mul: float, duration: float) -> void:
	slowMul = clampf(mul, 0.1, 1.0)
	slowTimer = maxf(slowTimer, duration)


func hurt(game, amount: float, source_x: float = NAN, source_y: float = NAN) -> void:
	if invuln > 0.0 or ko > 0.0:
		return
	var reduction := armorLevel * 1.6
	var dmg: float = maxf(1.0, roundf(amount - reduction))
	hp -= dmg
	hurtFlash = 0.55
	invuln = 0.6
	game.shake = maxf(game.shake, 3.0)
	Particles.spawn_text(game, "-%d" % int(dmg), x, y - 22.0, Palette.C["eye"], {"scale": 1})
	Particles.spawn_particles(game, x, y - 6.0, 7, {
		"colors": [Palette.C["red"], Palette.C["red2"], Palette.C["cream"]],
		"speed": 60,
		"gravity": 120,
		"life": 0.4,
	})
	Audio.sfx("hurt")
	if not is_nan(source_x):
		var ang := atan2(y - source_y, x - source_x)
		# Knockback must respect collision, or it can wedge the dog inside a tree.
		Util.move_circle(self, cos(ang) * 4.0, sin(ang) * 4.0, game.world.colliders, WorldLayout.BOUNDS)
	if hp <= 0.0:
		hp = 0.0
		ko = koMax
		game.toast("SIR PIP IS DOWN! THE CAMP IS EXPOSED...", Palette.C["eye"], 3.5)
		game.shake = maxf(game.shake, 8.0)
		Particles.spawn_particles(game, x, y - 6.0, 18, {
			"colors": [Palette.C["red"], Palette.C["red2"], Palette.C["web"]],
			"speed": 80,
			"gravity": 140,
			"life": 0.8,
			"size": 2,
		})
		Audio.sfx("boss")
