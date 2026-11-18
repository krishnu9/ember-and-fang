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
## Berry heal still to be paid out, and the rate it drains at. A save taken
## mid-heal drops it: saves only happen at dawn, and the pool is not persisted.
var heal_remaining: float = 0.0
var heal_rate: float = 0.0
var footTimer: float = 0.0
var weaponLevel: int = 0
var armorLevel: int = 0
var bonus_hp: float = 0.0
var biteTimer: float = 0.0
var dashTrail: float = 0.0
var slowTimer: float = 0.0
var slowMul: float = 1.0
## Seconds spent standing still. Guard spends this; any move or dash resets it.
var stillTime: float = 0.0
## The last enemy to land a hit, for marks that answer a blow (thorns, echo).
var hurt_by = null
var hurtAmount: float = 0.0

## Animation. Cosmetic only: these timers never gate gameplay. The renderer
## reads `anim_state()` and `anim_frame()`; the dog owns the clock so it stops
## when the game pauses (ADR-0004).
const ATTACK_TIME := 0.34   # 6 frames; matches the bite cooldown
const HURT_TIME := 0.28     # 4 frames
const BARK_TIME := 0.28     # 4 frames
const EAT_TIME := 0.28      # 4 frames
const KO_FPS := 8.0         # 6-frame collapse, then hold the last frame
const ANIM_FRAMES := {
	"idle": 4, "run": 6, "attack": 6, "hurt": 4,
	"bark": 4, "eat": 4, "ko": 6,
}

var anim_time: float = 0.0
var hurtTimer: float = 0.0
var barkTimer: float = 0.0
var eatTimer: float = 0.0
## Capture-only freeze. `--dog-anim` sets it; saves never persist it.
var anim_override: String = ""
var anim_override_frame: int = 0


func _init(px: float, py: float) -> void:
	x = px
	y = py


var alive: bool:
	get:
		return ko <= 0.0


## The animation tag the renderer draws this frame. Cosmetic; refresh rates:
## idle 4 fps, run 10, attack 18, hurt/bark/eat 14, ko 8.
func anim_state() -> String:
	if anim_override != "" and ANIM_FRAMES.has(anim_override):
		return anim_override
	if ko > 0.0:
		return "ko"
	if hurtTimer > 0.0:
		return "hurt"
	if biteTimer > 0.0:
		return "attack"
	if barkTimer > 0.0:
		return "bark"
	if eatTimer > 0.0:
		return "eat"
	if moving or dash > 0.0:
		return "run"
	return "idle"


## The frame index into the `anim_state()` sequence, always in bounds.
func anim_frame() -> int:
	var state := anim_state()
	var count: int = ANIM_FRAMES.get(state, 4)
	if anim_override != "" and ANIM_FRAMES.has(anim_override):
		return clampi(anim_override_frame, 0, count - 1)
	match state:
		"ko":
			return clampi(int(floor((koMax - ko) * KO_FPS)), 0, count - 1)
		"attack":
			return _anim_at(ATTACK_TIME - biteTimer, 18.0, count)
		"hurt":
			return _anim_at(HURT_TIME - hurtTimer, 14.0, count)
		"bark":
			return _anim_at(BARK_TIME - barkTimer, 14.0, count)
		"eat":
			return _anim_at(EAT_TIME - eatTimer, 14.0, count)
		"run":
			return int(floor(anim_time * 10.0)) % count
		_:
			return int(floor(anim_time * 4.0)) % count


static func _anim_at(elapsed: float, fps: float, count: int) -> int:
	return clampi(int(floor(maxf(elapsed, 0.0) * fps)), 0, count - 1)


## Zeroes the animation clock and every action timer. Called on revive and when
## a run restarts, so a new run never opens on a stale pose.
func reset_animation() -> void:
	anim_time = 0.0
	hurtTimer = 0.0
	barkTimer = 0.0
	eatTimer = 0.0
	biteTimer = 0.0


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
	hurtTimer = maxf(0.0, hurtTimer - dt)
	barkTimer = maxf(0.0, barkTimer - dt)
	eatTimer = maxf(0.0, eatTimer - dt)
	anim_time += dt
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
			reset_animation()
			PlayLog.event("revive", {"hp": roundi(hp)})
			game.toast("SIR PIP LIMPS BACK TO THE FIRE!", Palette.C["gold"], 3.0)
			Audio.sfx("upgrade")
			Particles.spawn_ring(game, x, y, Palette.C["gold"], 26, 60, 0.5)
		return

	# The berry's overtime share. It runs at night too, so the heal a player buys
	# mid-fight is theirs; it stops at the ceiling and never spends more than the
	# pool it was given.
	if heal_remaining > 0.0:
		var ceiling := effective_max_hp(game)
		var tick: float = minf(heal_remaining, heal_rate * dt)
		hp = minf(ceiling, hp + tick)
		heal_remaining = 0.0 if hp >= ceiling else maxf(0.0, heal_remaining - tick)

	if game.phase == "day" and hp < effective_max_hp(game):
		var regrow := FangMarks.stacks(game.marks, "regrow")
		var regen := 0.9 + regrow * float(FangMarks.param("regrow", "regen", 0.35))
		hp = minf(effective_max_hp(game), hp + dt * regen)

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

	# Guard needs to know how long the dog has held its ground. A dash counts as
	# movement even though the axis may be zero.
	stillTime = 0.0 if (dash > 0.0 or axis.x != 0.0 or axis.y != 0.0) else stillTime + dt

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

	# Eat a berry. The cooldown is checked inside `eat_berry` so a refused press
	# still says why.
	if game.pressed("eat"):
		eat_berry(game)


func try_bite(game) -> void:
	biteCd = 0.34
	biteTimer = ATTACK_TIME
	barkTimer = 0.0
	eatTimer = 0.0
	var angle := aim
	var wide := FangMarks.stacks(game.marks, "wide_fang")
	var cinder := FangMarks.stacks(game.marks, "cinder_fang")
	var red := FangMarks.stacks(game.marks, "red_tooth")
	var reach := 24.0 + wide * float(FangMarks.param("wide_fang", "reach", 8.0))
	var arc := 1.15 + wide * float(FangMarks.param("wide_fang", "arc", 0.35))
	var hit_any := false
	var burned := false
	var healed := 0.0
	var bite_hits := 0
	var bite_crits := 0
	for e in game.enemies:
		if e.dead:
			continue
		var d := Util.dist(x, y - 6.0, e.x, e.y - 4.0)
		if d > reach + e.r:
			continue
		var to_e := atan2(e.y - 4.0 - (y - 6.0), e.x - x)
		if absf(Util.angle_diff(angle, to_e)) > arc:
			continue
		hit_any = true
		var crit := randf() < 0.14
		bite_hits += 1
		if crit:
			bite_crits += 1
		var dmg: float = (9.0 + weaponLevel * 4.0) * (2.0 if crit else 1.0)
		var dealt := Enemies.damage(game, e, dmg, {
			"knock": 26,
			"crit": crit,
			"color": Palette.C["gold"] if crit else Palette.C["cream"],
			"angle": angle,
		})
		if cinder > 0:
			_apply_cinder_fang(game, e, cinder)
			burned = true
		if FangMarks.stacks(game.marks, "widows_kiss") > 0:
			_apply_widows_kiss(game, e)
		if red > 0:
			healed += _heal_from_bite(game, dealt, red)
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

	if burned:
		Audio.sfx("fire")
	if healed > 0.0:
		Audio.sfx("pickup")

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
			game.pickups.append({"kind": "meat", "x": c.x, "y": c.y, "life": 26.0,
				"uid": game.alloc_pickup_uid()})
			Particles.spawn_text(game, "MEAT!", c.x, c.y - 12.0, Palette.C["cream"], {"scale": 1})
			Audio.sfx("pickup")

	Particles.spawn_slash(game, x, y - 8.0, angle,
		Palette.C["orange"] if wide > 0 else Palette.C["cream"])
	if wide > 0:
		# A wider arc reads as a sweeping orange curve; the plain bite stays cream.
		Particles.spawn_ring(game, x, y - 8.0, Palette.C["orange"], reach + 4.0, 70, 0.22)
	Audio.sfx("biteHit" if hit_any else "bite")
	PlayLog.event("bite", {"hits": bite_hits, "crits": bite_crits})
	if hit_any:
		game.hints["bit"] = true
		game.shake = maxf(game.shake, 1.6)


## Cinder Fang: the bite sets the enemy burning. A refresh keeps the stronger
## rate and the longer remaining time, so re-biting never weakens the fire.
func _apply_cinder_fang(game, e, stacks: int) -> void:
	var dps := float(FangMarks.param("cinder_fang", "dps", 4.0)) * stacks
	var time := float(FangMarks.param("cinder_fang", "time", 3.0))
	if e.burnTimer > 0.0:
		e.burnDps = maxf(e.burnDps, dps)
		e.burnTimer = maxf(e.burnTimer, time)
	else:
		e.burnDps = dps
		e.burnTimer = time
	Particles.spawn_particles(game, e.x, e.y - 4.0, 4, {
		"colors": [Palette.C["ember"], Palette.C["orange"], Palette.C["red"]],
		"speed": 30,
		"gravity": -55,
		"life": 0.5,
		"size": 1,
	})


## Widow's Kiss: the bite poisons. Venom is its own state, so it stacks with
## Cinder Fang instead of overwriting it.
func _apply_widows_kiss(game, e) -> void:
	var dps := float(FangMarks.param("widows_kiss", "dps", 3.0))
	var time := float(FangMarks.param("widows_kiss", "time", 4.0))
	if e.venomTimer > 0.0:
		e.venomDps = maxf(e.venomDps, dps)
		e.venomTimer = maxf(e.venomTimer, time)
	else:
		e.venomDps = dps
		e.venomTimer = time
	Particles.spawn_particles(game, e.x, e.y - 4.0, 4, {
		"colors": [Palette.C["green5"], Palette.C["purple4"], Palette.C["web"]],
		"speed": 24,
		"gravity": -35,
		"life": 0.55,
		"size": 1,
	})


## Red Tooth: heal a share of what the bite actually dealt, so armour and the
## one-point floor are already accounted for.
func _heal_from_bite(game, dealt: float, stacks: int) -> float:
	var ratio := float(FangMarks.param("red_tooth", "ratio", 0.15)) * stacks
	var heal: float = dealt * ratio
	if heal <= 0.0:
		return 0.0
	var before: float = hp
	hp = minf(effective_max_hp(game), hp + heal)
	var gained: float = hp - before
	if gained > 0.0:
		Particles.spawn_text(game, "+%d" % maxi(1, roundi(gained)), x, y - 24.0,
			Palette.C["tealGlow"], {"scale": 1})
		Particles.spawn_particles(game, x, y - 6.0, 4, {
			"colors": [Palette.C["tealGlow"], Palette.C["teal"], Palette.C["green5"]],
			"speed": 30,
			"gravity": -30,
			"life": 0.5,
			"size": 1,
		})
	return gained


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
	stillTime = 0.0

	# Echo Step: the dash strikes again where it began, once per dash.
	if FangMarks.stacks(game.marks, "echo_step") > 0:
		game.echoes.append({
			"x": x,
			"y": y,
			"delay": float(FangMarks.param("echo_step", "delay", 0.3)),
			"radius": float(FangMarks.param("echo_step", "radius", 24.0)),
			"damage": (17.0 + weaponLevel * 3.0) * float(FangMarks.param("echo_step", "ratio", 0.6)),
		})

	# Silk-Sever: a dash tears an active web away.
	if FangMarks.stacks(game.marks, "silk_sever") > 0 and slowTimer > 0.0:
		slowTimer = 0.0
		slowMul = 1.0
		Particles.spawn_ring(game, x, y - 6.0, Palette.C["web"], 18, 90, 0.3)
		Particles.spawn_text(game, "SEVERED", x, y - 26.0, Palette.C["web"], {"scale": 1})

	# Widow's Veil: the dash leaves a snare where it began.
	if FangMarks.stacks(game.marks, "widows_veil") > 0:
		var veil_radius := float(FangMarks.param("widows_veil", "radius", 26.0))
		var veil_slow := float(FangMarks.param("widows_veil", "slow", 0.55))
		var veil_time := float(FangMarks.param("widows_veil", "time", 3.0))
		Particles.spawn_ring(game, x, y - 6.0, Palette.C["purple3"], veil_radius, 70, 0.4)
		Particles.spawn_particles(game, x, y - 6.0, 8, {
			"colors": [Palette.C["web"], Palette.C["purple3"], Palette.C["purple4"]],
			"speed": 40,
			"gravity": 50,
			"life": 0.5,
		})
		for e in game.enemies:
			if e.dead:
				continue
			if Util.dist(x, y - 6.0, e.x, e.y) <= veil_radius + e.r:
				e.slowMul = minf(e.slowMul, veil_slow)
				e.slowTimer = maxf(e.slowTimer, veil_time)

	game.stats["dashes"] += 1
	Particles.spawn_ring(game, x, y, Palette.C["blue4"], 16, 50, 0.3)
	Audio.sfx("dash")
	game.shake = maxf(game.shake, 1.2)
	PlayLog.event("dash", {"from": Vector2(x, y), "dir": "%d,%d" % [roundi(dashDX), roundi(dashDY)]})


func try_bark(game) -> void:
	barkCd = 10.5
	if biteTimer <= 0.0 and hurtTimer <= 0.0:
		barkTimer = BARK_TIME
		eatTimer = 0.0
	var radius := 60.0
	var dmg: float = 13.0 + weaponLevel * 3.0
	var bark_hits := 0
	for e in game.enemies:
		if e.dead:
			continue
		var d := Util.dist(x, y - 6.0, e.x, e.y)
		if d > radius:
			continue
		var angle := atan2(e.y - (y - 6.0), e.x - x)
		bark_hits += 1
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
	PlayLog.event("bark", {"hits": bark_hits})


## Eat one berry: half its pool lands at once, the rest trickles in over the
## overtime. A refused press costs nothing and always says why.
func eat_berry(game) -> void:
	var heal_cfg := GameData.heal()
	if game.resources["berries"] <= 0:
		PlayLog.event("berry_refused", {"reason": "none_left", "hp": roundi(hp)})
		game.toast("NO BERRIES LEFT", Palette.C["red"], 1.2)
		Audio.sfx("error")
		return
	if healCd > 0.0:
		PlayLog.event("berry_refused", {"reason": "cooldown", "left": snappedf(healCd, 0.1),
			"hp": roundi(hp)})
		game.toast("STILL SWALLOWING", Palette.C["cream3"], 1.2)
		return
	if hp >= effective_max_hp(game):
		PlayLog.event("berry_refused", {"reason": "full", "hp": roundi(hp)})
		game.toast("ALREADY AT FULL HEALTH", Palette.C["cream3"], 1.2)
		return
	healCd = float(heal_cfg["berry_cooldown"])
	if biteTimer <= 0.0 and hurtTimer <= 0.0:
		eatTimer = EAT_TIME
		barkTimer = 0.0
	game.resources["berries"] -= 1
	var regrow := FangMarks.stacks(game.marks, "regrow")
	var pool: float = float(heal_cfg["berry_pool"]) \
		+ regrow * float(FangMarks.param("regrow", "heal", 10.0))
	var instant: float = pool * float(heal_cfg["berry_instant_share"])
	var overtime: float = pool - instant
	var seconds := float(heal_cfg["berry_overtime_seconds"])
	hp = minf(effective_max_hp(game), hp + instant)
	# A berry eaten after the cooldown but before the last one finished adds to
	# the unpaid share rather than throwing it away.
	heal_remaining += overtime
	heal_rate = heal_remaining / seconds
	PlayLog.event("berry_eat", {"hp": roundi(hp), "instant": roundi(instant),
		"over_time": roundi(overtime), "left": int(game.resources["berries"])})
	Particles.spawn_text(game, "+%d" % int(instant), x, y - 20.0, Palette.C["tealGlow"], {"scale": 1})
	Particles.spawn_particles(game, x, y - 6.0, 8, {
		"colors": [Palette.C["tealGlow"], Palette.C["teal"], Palette.C["green5"]],
		"speed": 35,
		"gravity": -15,
		"life": 0.6,
		"size": 1,
	})
	Audio.sfx("pickup")


## The Widow's web. It bypasses invulnerability on purpose: it is crowd control,
## not damage, and a dodge-roll should not make it meaningless. Silk-Sever cuts
## a second off the snare, and can cut it away entirely if little remains.
func apply_web(mul: float, duration: float, game = null) -> void:
	var sever := 0
	if game != null:
		sever = FangMarks.stacks(game.marks, "silk_sever")
	if sever > 0:
		duration = maxf(0.0, duration - float(FangMarks.param("silk_sever", "web_time", 1.0)))
	if duration <= 0.0:
		return
	slowMul = clampf(mul, 0.1, 1.0)
	slowTimer = maxf(slowTimer, duration)
	PlayLog.event("webbed", {"mul": slowMul, "time": duration})


## Take a hit. `attacker` is the enemy responsible when there is one, so a mark
## can answer the blow.
func hurt(game, amount: float, source_x: float = NAN, source_y: float = NAN, attacker = null) -> void:
	if invuln > 0.0 or ko > 0.0:
		return
	var reduction := armorLevel * 1.6
	var incoming: float = amount
	var guard := FangMarks.stacks(game.marks, "guard")
	if guard > 0 and stillTime >= float(FangMarks.param("guard", "still", 0.6)):
		var cut: float = float(FangMarks.param("guard", "reduction", 0.25)) * guard
		incoming *= 1.0 - clampf(cut, 0.0, 0.75)
		Particles.spawn_ring(game, x, y - 6.0, Palette.C["blue3"], 20, 80, 0.3)
	var dmg: float = maxf(1.0, roundf(incoming - reduction))
	hp -= dmg
	hurt_by = attacker
	hurtAmount = dmg
	var by := "none"
	if attacker != null:
		by = String(attacker.type)
	PlayLog.event("hurt", {"raw": roundi(amount), "dmg": roundi(dmg), "hp": roundi(hp), "by": by})
	hurtFlash = 0.55
	hurtTimer = HURT_TIME
	biteTimer = 0.0
	barkTimer = 0.0
	eatTimer = 0.0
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
	# Thorncoat answers the blow through the attacker `hurt` received.
	var thorns := FangMarks.stacks(game.marks, "thorncoat")
	if thorns > 0 and attacker != null and not attacker.dead:
		var back: float = float(FangMarks.param("thorncoat", "damage", 7.0)) * thorns
		Enemies.damage(game, attacker, back, {
			"color": Palette.C["green5"],
			"knock": 18,
			"angle": atan2(attacker.y - y, attacker.x - x),
		})
		Particles.spawn_particles(game, x, y - 6.0, 6, {
			"colors": [Palette.C["green5"], Palette.C["tealGlow"], Palette.C["cream"]],
			"speed": 55,
			"gravity": 90,
			"life": 0.4,
		})
		Particles.spawn_text(game, "THORNS", x, y - 30.0, Palette.C["green5"], {"scale": 1})
	if not is_nan(source_x):
		var ang := atan2(y - source_y, x - source_x)
		# Knockback must respect collision, or it can wedge the dog inside a tree.
		Util.move_circle(self, cos(ang) * 4.0, sin(ang) * 4.0, game.world.colliders, WorldLayout.BOUNDS)
	if hp <= 0.0:
		hp = 0.0
		ko = koMax
		moving = false
		hurtTimer = 0.0
		biteTimer = 0.0
		barkTimer = 0.0
		eatTimer = 0.0
		PlayLog.event("ko", {"at": Vector2(x, y)})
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
