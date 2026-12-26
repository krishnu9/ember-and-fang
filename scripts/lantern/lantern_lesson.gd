class_name LanternLesson
extends RefCounted
## The opening of the first night: light, build, lamp and bark, one small problem
## each. It only sends spiders and says what to point at; `LanternGame` keeps the
## rules. Nothing here waits for one right answer, and no step can get stuck.
## The reasons are in design/ux/main-menu-and-first-night.md.

const STEPS := ["light", "build", "lamp", "bark"]

var game: LanternGame
var step := ""
## The defenses the build panel offers now.
var cards: Array = ["arrow"]
## The bark button is drawn from the last step on.
var shows_bark := false

var _d: Dictionary
## Seconds since this step's spiders were sent, and since the last useful order.
var _clock := 0.0
var _idle := 0.0
## Seconds since the step's spiders were gone. The next step waits a moment.
var _quiet := 0.0
var _sent: Array = []


func _init(p_game: LanternGame) -> void:
	game = p_game
	_d = game.data["lesson"]
	_enter("light")


func _enter(next: String) -> void:
	step = next
	_clock = 0.0
	_idle = 0.0
	_quiet = 0.0
	_sent.clear()
	if step == "lamp":
		cards = ["arrow", "lantern"]
	shows_bark = shows_bark or step == "bark"
	for g in _d["steps"][step]["foes"]:
		var lane := int(g["lane"])
		var stop := float(g.get("stop", 0.0))
		if step == "bark":
			# They run for Pip, wherever he is.
			lane = _lane_by_pip()
			stop = _by_pip(lane)
		var f := game.spawn(g["type"], lane, maxf(0.0, stop - float(g["run_up"])))
		f.stop = stop
		f.dmg = float(_d["dmg"])
		if g.has("hp"):
			f.max_hp = float(g["hp"])
			f.hp = f.max_hp
		_sent.append(f)


func update(dt: float) -> void:
	_clock += dt
	_idle += dt
	if step == "bark":
		for f in _sent:
			f.stop = maxf(f.stop, _by_pip(f.lane))
		if game.stats["barks"] > 0:
			# Shaken, they are easy prey: the bark is what wins this one.
			for f in _sent:
				f.hp = minf(f.hp, float(_d["shaken_hp"]))
	if _on_it():
		_idle = 0.0
	if _sent.any(func(f): return not f.dead):
		return
	_quiet += dt
	if _quiet >= (float(_d["pause"]) if _learned() else float(_d["patience"])):
		var i := STEPS.find(step)
		if i + 1 < STEPS.size():
			_enter(STEPS[i + 1])
		else:
			game.end_lesson()


## The step did its work, whichever way it was solved.
func _learned() -> bool:
	match step:
		"light":
			return game.stats["fetched"] > 0
		"build":
			return game.posts.size() >= 2
		"lamp":
			return game.posts.size() >= 3 or game.posts.any(func(p): return p.type == "lantern")
	return true


## The player is already doing what this step is about, so say nothing.
func _on_it() -> bool:
	match step:
		"light":
			return _seeing() if _alive() else _learned()
		"build", "lamp":
			return _learned() and _seeing()
	return not _alive() or game.stats["barks"] > 0


## Every spider is lit, or Pip is on his way to one that is not.
func _seeing() -> bool:
	return _dark() == null or game.marked != null \
		or _sent.any(func(f): return not f.dead and not f.lit and LanternMap.ground_dist(game.pip.post, f.pos) <= game.pip_light())


func _dark() -> LanternGame.Foe:
	for f in _sent:
		if not f.dead and not f.lit:
			return f
	return null


func _alive() -> bool:
	return _sent.any(func(f): return not f.dead)


## At most five words, and only after the ring or the stump has not been enough.
func hint() -> String:
	var wait := float(_d["steps"][step].get("hint_after", _d["hint_after"]))
	var shown := float(_d["hint_time"])
	# Twice at most, then the picture has to do.
	var second := wait + shown + float(_d["hint_gap"])
	if _idle < wait or _idle > second + shown or _idle > wait + shown and _idle < second:
		return ""
	if step == "light" and not _alive():
		return "FETCH THE EMBER"
	# Built, and still nobody has brought the light.
	if step in ["build", "lamp"] and _learned():
		return _d["steps"]["light"]["hint"]
	return _d["steps"][step]["hint"]


## Where on the ground Pip should go, or INF.
func ground_cue() -> Vector2:
	var f := _dark()
	if step == "bark" or f == null or _clock < 1.0 or _idle < 1.0 or step != "light" and not _learned():
		return Vector2.INF
	return LanternMap.curve(f.lane).sample_baked(f.along + 46.0)


## The stump to point at, or -1.
func stump_cue() -> int:
	if step not in ["build", "lamp"] or _learned():
		return -1
	for spot in _d["steps"][step]["spots"]:
		if game.post_at(int(spot)) == null:
			return int(spot)
	return -1


## A tower with a spider in reach that it cannot see.
func blind(p: LanternGame.Post) -> bool:
	var reach := float(game.data["towers"][p.type]["range"])
	if p.type != "arrow":
		return false
	var near := game.foes.filter(func(f): return not f.dead and LanternMap.ground_dist(f.pos, p.pos) <= reach)
	return not near.is_empty() and not near.any(func(f): return f.lit)


func _by_pip(lane: int) -> float:
	var c := LanternMap.curve(lane)
	return minf(c.get_closest_offset(game.pip.pos), c.get_baked_length() - 60.0)


func _lane_by_pip() -> int:
	var at := game.pip.pos
	var far := [0, 1].map(func(i): return LanternMap.curve(i).get_closest_point(at).distance_to(at))
	return 0 if far[0] <= far[1] else 1
