extends Node
## Plays lantern Long Nights with a simple bot, to tune `long_night` in
## `data/lantern.json`. It never writes a save.
##
##   Godot --headless --path . res://tests/lantern_long_sim.tscn -- <runs> [first seed] [style] [key=value ...]
##
## Styles: careful (pulls Pip back when hurt), plain (the same, without the defenses
## that unlock), camp (Pip stays home), idle (builds nothing). A key is a path inside
## `long_night`, such as `curve.tail_rate=0.2`.

const FRONT := [4, 6, 5, 7, 9, 10, 3, 1, 2, 0, 8]
const MIX := ["arrow", "lantern", "brazier", "arrow", "bramble"]
const STEP := 0.05


func _ready() -> void:
	Audio.set_muted(true)
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 10
	var first := int(args[1]) if args.size() > 1 else 1
	var style := String(args[2]) if args.size() > 2 else "careful"
	var scores: Array[int] = []
	var minutes := 0.0
	for i in runs:
		var g := _play(first + i, style, args.slice(3))
		scores.append(g.cleared)
		minutes += g.get_meta("minutes")
	scores.sort()
	var share := func(test: Callable) -> int: return roundi(100.0 * scores.filter(test).size() / runs)
	print("%s x%d  middle %d  first camp %d%%  fell to first Widow %d%%  ended 18-36 %d%%  longest %d  minutes %.0f  %s" % [
		style, runs, scores[runs / 2], share.call(func(n): return n >= 5),
		share.call(func(n): return n == 9), share.call(func(n): return n >= 18 and n <= 36),
		scores[-1], minutes / runs, scores])
	get_tree().quit()


func _play(seed_value: int, style: String, changes: Array) -> LanternGame:
	seed(seed_value)
	var g := LanternGame.new()
	for change in changes:
		var pair: PackedStringArray = change.split("=")
		var keys := pair[0].split(".")
		var at: Dictionary = g.data["long_night"]
		for i in keys.size() - 1:
			at = at[keys[i]]
		at[keys[-1]] = JSON.parse_string(pair[1])
	g.start(true)
	g.run_seed = seed_value
	var time := 0.0
	var think := 0.0
	while g.state != "lost" and g.cleared < 100 and time < 9000.0:
		g.update(STEP)
		time += STEP
		g.particles.clear()
		g.floaters.clear()
		g.freeze = 0.0
		think -= STEP
		if think > 0.0:
			continue
		think = 0.5
		if g.state == "camp" and not g.offer.is_empty():
			g.pick_gift("mend" if g.hearts <= 5 and g.offer.has("mend") else g.offer[0])
		if style != "idle":
			if style != "plain":
				_try_new(g)
			_spend(g)
		if g.state in ["day", "camp"]:
			g.begin_night()
		elif style in ["careful", "plain"]:
			_lead(g)
		elif style == "camp":
			g.send(Vector2(800, 270))
	g.set_meta("minutes", time / 60.0)
	return g


## One of each new defense as it arrives, in place of a lamp or a weak tower if
## the stumps are full.
func _try_new(g: LanternGame) -> void:
	if g.posts.size() < 6:
		return
	for type in g.data["towers"]:
		var d: Dictionary = g.data["towers"][type]
		if not d.has("unlock") or not g.unlocked(type) or g.posts.any(func(p): return p.type == type):
			continue
		var full := FRONT.all(func(s): return g.post_at(s) != null)
		if g.embers < int(d["cost"]):
			return
		if full:
			var weak: LanternGame.Post = null
			for p in g.posts:
				if not g.data["towers"][p.type].has("unlock") and (weak == null or p.spent < weak.spent):
					weak = p
			g.sell(weak)
			g.build(weak.spot, type)
		else:
			g.build(FRONT.filter(func(s): return g.post_at(s) == null)[0], type)


func _spend(g: LanternGame) -> void:
	for guard in 30:
		var up: LanternGame.Post = null
		for p in g.posts:
			if p.type not in ["lantern", "mirror", "owl", "bell"] and g.upgrade_cost(p) > 0 and (up == null or g.upgrade_cost(p) < g.upgrade_cost(up)):
				up = p
		var spot := -1
		for s in FRONT:
			if g.post_at(s) == null:
				spot = s
				break
		if up != null and (g.posts.size() >= 3 or spot < 0):
			if not g.upgrade(up):
				return
		elif spot < 0 or not g.build(spot, MIX[g.posts.size() % MIX.size()]):
			return


func _lead(g: LanternGame) -> void:
	var pip := g.pip
	if pip.hp < 28.0 or (pip.hp < 65.0 and LanternMap.ground_dist(pip.pos, LanternMap.FIRE) < 85.0):
		g.bark()
		g.send(LanternMap.FIRE + Vector2(-20, 10))
		return
	var near := 0
	var closest: LanternGame.Foe = null
	var left := INF
	for f in g.foes:
		if LanternMap.ground_dist(f.pos, pip.pos) < g.bark_radius():
			near += 1
		var to_go := LanternMap.curve(f.lane).get_baked_length() - f.along
		if to_go < left:
			left = to_go
			closest = f
	if near >= 3:
		g.bark()
	for p in g.posts:
		if p.web > 0.0 or p.smother > 0.5 or p.out:
			g.send(p.pos + Vector2(0, 10))
			return
	if closest != null and (left < 420.0 or g.drops.is_empty()):
		g.send(closest.pos)
	elif not g.drops.is_empty():
		var best: Vector2 = g.drops[0]["pos"]
		for e in g.drops:
			if (e["pos"] as Vector2).distance_to(pip.pos) < best.distance_to(pip.pos):
				best = e["pos"]
		g.send(best)
	else:
		g.send(Vector2(620, 240))
