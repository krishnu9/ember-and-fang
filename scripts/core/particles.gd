class_name Particles
extends RefCounted
## Particle / floater / ring / slash spawning and simulation (particles.js).


static func spawn_particles(game, x: float, y: float, count: int, opts: Dictionary = {}) -> void:
	var colors: Array = opts.get("colors", [Palette.C["gold"]])
	var speed: float = opts.get("speed", 40.0)
	var speed_var: float = opts.get("speedVar", 30.0)
	var has_angle: bool = opts.has("angle")
	var angle: float = opts.get("angle", 0.0)
	var spread: float = opts.get("spread", Util.TAU)
	var gravity: float = opts.get("gravity", 120.0)
	var drag: float = opts.get("drag", 0.9)
	var life: float = opts.get("life", 0.5)
	var life_var: float = opts.get("lifeVar", 0.3)
	var size: float = opts.get("size", 1.0)
	var type: String = opts.get("type", "spark")
	var additive: bool = opts.get("additive", false)

	for _i in range(count):
		var a: float = randf() * Util.TAU if not has_angle else angle + (randf() - 0.5) * spread
		var sp: float = speed + (randf() - 0.5) * speed_var
		game.particles.append({
			"type": type,
			"x": x,
			"y": y,
			"vx": cos(a) * sp,
			"vy": sin(a) * sp,
			"gravity": gravity,
			"drag": drag,
			"life": life + randf() * life_var,
			"maxLife": life + life_var,
			"color": colors[randi() % colors.size()],
			"size": size,
			"additive": additive,
			"seed": randf() * 10.0,
		})


static func spawn_text(game, text: String, x: float, y: float, color: Color = Palette.C["cream"], opts: Dictionary = {}) -> void:
	game.floaters.append({
		"text": text,
		"x": x,
		"y": y,
		"vy": opts.get("vy", -18.0),
		"life": opts.get("life", 0.8),
		"maxLife": opts.get("life", 0.8),
		"color": color,
		"scale": opts.get("scale", 1),
		"shake": opts.get("shake", 0.0),
	})


static func spawn_ring(game, x: float, y: float, color: Color = Palette.C["gold"], radius: float = 20.0, speed: float = 90.0, life: float = 0.35) -> void:
	game.particles.append({
		"type": "ring",
		"x": x,
		"y": y,
		"vx": 0.0,
		"vy": 0.0,
		"radius": 4.0,
		"maxRadius": radius,
		"ringSpeed": speed,
		"life": life,
		"maxLife": life,
		"color": color,
	})


static func spawn_slash(game, x: float, y: float, angle: float, color: Color = Palette.C["white"]) -> void:
	game.particles.append({
		"type": "slash",
		"x": x,
		"y": y,
		"angle": angle,
		"life": 0.16,
		"maxLife": 0.16,
		"color": color,
	})


static func spawn_dust(game, x: float, y: float, count: int = 3, color: Color = Palette.C["dirt4"]) -> void:
	spawn_particles(game, x, y, count, {
		"colors": [color, Palette.C["cream3"]],
		"speed": 18,
		"gravity": -10,
		"life": 0.35,
		"size": 1,
		"type": "dust",
	})


static func update(game, dt: float) -> void:
	var ps: Array = game.particles
	for i in range(ps.size() - 1, -1, -1):
		var p: Dictionary = ps[i]
		p["life"] -= dt
		if p["life"] <= 0.0:
			ps.remove_at(i)
			continue
		if p["type"] == "ring":
			p["radius"] += p["ringSpeed"] * dt
			continue
		if p["type"] == "slash":
			continue
		p["x"] += p["vx"] * dt
		p["y"] += p["vy"] * dt
		p["vx"] *= p["drag"]
		p["vy"] = p["vy"] * p["drag"] + p["gravity"] * dt

	var fs: Array = game.floaters
	for i in range(fs.size() - 1, -1, -1):
		var f: Dictionary = fs[i]
		f["life"] -= dt
		f["y"] += f["vy"] * dt
		f["vy"] *= 0.94
		if f["life"] <= 0.0:
			fs.remove_at(i)


## Ambient drifting forest motes/fireflies.
static func spawn_ambient(game, dt: float, night: bool) -> void:
	game.ambientTimer -= dt
	if game.ambientTimer > 0.0:
		return
	game.ambientTimer = 0.35 + randf() * 0.7 if night else 1.4 + randf() * 2.0
	var x := 30.0 + randf() * 420.0
	var y := 40.0 + randf() * 210.0
	var firefly := night or randf() < 0.3
	game.particles.append({
		"type": "firefly",
		"x": x,
		"y": y,
		"vx": (randf() - 0.5) * 8.0,
		"vy": (randf() - 0.5) * 8.0 - (2.0 if firefly else 0.0),
		"gravity": 0.0,
		"drag": 0.995,
		"life": 2.5 + randf() * 3.0,
		"maxLife": 5.0,
		"color": Palette.C["tealGlow"] if firefly else Palette.C["cream2"],
		"size": 1.0,
		"seed": randf() * 10.0,
	})
