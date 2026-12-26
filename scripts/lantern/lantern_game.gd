class_name LanternGame
extends RefCounted
## The rules: towers shoot only what the light touches, and Sir Pip
## carries the light. Pure simulation; `LanternWorld` and `LanternUI` draw it.

## Where a snuffer sits on a post that gives light, by level: across from the foot, and up.
const PERCH := {"lantern": [Vector2(9, 40), Vector2(0, 50), Vector2(0, 62)],
	"brazier": [Vector2(0, 40), Vector2(0, 44), Vector2(0, 46)]}
## Where a shot leaves the tower at each level, from its foot and facing right.
const MUZZLE := {"arrow": [Vector2(24, -56), Vector2(24, -60), Vector2(24, -60)],
	"brazier": [Vector2(0, -52), Vector2(0, -58), Vector2(0, -62)],
	"catapult": [Vector2(24, -58), Vector2(25, -66), Vector2(27, -72)]}


class Foe:
	var type: String
	var lane: int
	var along: float = 0.0
	var side: float = 0.0
	var pos: Vector2
	var hp: float
	var max_hp: float
	var speed: float
	var armor: float
	var stun: float = 0.0
	var slow: float = 1.0
	var slow_time: float = 0.0
	var burn: float = 0.0
	var burn_time: float = 0.0
	var push: float = 0.0
	var flash: float = 0.0
	var attack: float = 0.6
	var web_cd: float = 2.5
	var brood_cd: float = 6.0
	var spit_cd: float = 2.0
	## Seconds left of rearing back before the venom flies; 0 when not aiming.
	var windup: float = 0.0
	## Seconds left of the lunge that follows the shot.
	var lunge: float = 0.0
	## The light a snuffer is after, and whether it has reached the top of it.
	var prey: Post = null
	var clinging: bool = false
	## Off the path: on the way to a light, on it, or on the way back.
	var astray: bool = false
	## Seconds spent smothering. One full meal is all a snuffer takes.
	var meal: float = 0.0
	var snuff_cd: float = 0.0
	## How far above its feet it is drawn, in pixels.
	var perch: float = 0.0
	var lit: bool = false
	## An owl has its eyes on it, so towers may shoot it in the dark.
	var watched: bool = false
	var fighting: bool = false
	var left: bool = false
	var dead: bool = false
	var wounded: bool = false
	var seed: float = 0.0
	## It walks no further along the path than this. The first night's spiders keep
	## out of the camp.
	var stop: float = INF
	## What its bite does to Pip.
	var dmg: float = 0.0

	## Where the spider is seen, which is up the post while it clings to a light.
	func body() -> Vector2:
		return pos - Vector2(0, perch)


class Post:
	var spot: int
	var type: String
	var pos: Vector2
	var level: int = 1
	var spent: int = 0
	var cooldown: float = 0.3
	## Seconds since it last shot, and the side it shot to. Only the picture uses them.
	var since_shot: float = 9.0
	var left: bool = false
	var web: float = 0.0
	## A mirror's beam: whether Pip's light is in it, and the way it points on the ground.
	var beaming: bool = false
	var aim: float = NAN
	var aim_at: Foe = null
	## How much of the light is smothered, from 0 to 1.
	var smother: float = 0.0
	## Eaten: stays dark until Pip comes by, or until dawn.
	var out: bool = false


class Pip:
	var pos: Vector2 = LanternMap.HOME
	var post: Vector2 = LanternMap.HOME
	var hp: float
	var max_hp: float
	var ko: float = 0.0
	var bite_cd: float = 0.0
	var bite_time: float = 0.0
	var bark_cd: float = 0.0
	var bark_time: float = 0.0
	var hurt: float = 0.0
	var moving: bool = false
	var left: bool = false
	var clock: float = 0.0


var data: Dictionary
var state: String = "title"
var night: int = 0
## Which wave of this night, or of this watch in the Long Night. -1 before the first.
var wave: int = -1
## The Long Night: one day, then a night that never ends, in watches of a few
## waves with a camp after each. The score is the number of waves cleared.
var long_night: bool = false
var watch: int = 0
var cleared: int = 0
## Fixes the waves and the gifts of a Long Night, so a reload cannot re-roll them.
var run_seed: int = 0
var gap: float = 0.0
## The next wave waits for the player's word, with no countdown.
var hold: bool = false
## The opening of the first night while it runs, or null.
var lesson: LanternLesson = null
## A replay from the settings: it is never saved and ends at the title.
var practice: bool = false
## A first night that began with the lesson cannot be lost: the wave starts again.
var gentle: bool = false
var retries: int = 0
var time: float = 0.0
## 0 in daylight, 1 at full night. The view and the rules share it.
var dark: float = 0.0
var embers: int = 0
var hearts: int = 10
var pip := Pip.new()
var foes: Array[Foe] = []
var posts: Array[Post] = []
var shots: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var lights: Array[Vector3] = []
## Mirror beams: start, end and half width. Half widths are ground distances.
var beams: Array[Dictionary] = []
var perks: Array[String] = []
var offer: Array[String] = []
var marked: Foe = null
var stats := {"kills": 0, "bites": 0, "fetched": 0, "cold": 0, "leaks": 0, "barks": 0, "tower_dmg": 0.0, "pip_dmg": 0.0}
## Spiders that reached the tent since nightfall or the last camp, by path.
var leaked: Array[int] = [0, 0]
## How much of Rowan's sleep the last dawn gave back.
var healed: int = 0
## Seconds the action still holds its breath after a hard hit.
var freeze: float = 0.0
var shake: float = 0.0
## Shared with `Particles`, which only needs these three fields.
var particles: Array = []
var floaters: Array = []
var ambientTimer: float = 0.0

var _queue: Array[Dictionary] = []
var _wave_clock: float = 0.0
var _heart_flash: float = 0.0
## The first night as it was when the last wave was called.
var _before_wave: Dictionary = {}
var _fire_light: float = 0.0


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/lantern.json"))
	pip.max_hp = data["dog"]["hp"]
	pip.hp = pip.max_hp
	_fire_light = data["fire_light"]
	_update_lights()


func start(p_long := false) -> void:
	state = "day"
	long_night = p_long
	night = 0
	wave = -1
	watch = 0
	cleared = 0
	run_seed = randi() & 0x7fffffff
	embers = int(data["start_embers"])
	hearts = int(data["tent_hearts"])
	pip = Pip.new()
	pip.max_hp = data["dog"]["hp"]
	pip.hp = pip.max_hp
	foes.clear()
	posts.clear()
	beams.clear()
	shots.clear()
	drops.clear()
	perks.clear()
	offer.clear()
	leaked = [0, 0]
	healed = 0
	_queue.clear()
	gap = 0.0
	hold = false
	lesson = null
	practice = false
	gentle = false
	retries = 0
	_before_wave = {}
	_fire_light = data["fire_light"]
	marked = null
	freeze = 0.0
	for key in stats:
		stats[key] = 0
	_update_lights()


## The first night of Five Nights: it opens in the dark with one tower standing.
## That tower and every ember in it add up to what a run by day starts with.
func start_lesson(p_practice := false) -> void:
	start()
	practice = p_practice
	gentle = not practice
	embers = int(data["lesson"]["embers"])
	var p := Post.new()
	p.spot = int(data["lesson"]["bow"])
	p.type = "arrow"
	p.pos = LanternMap.SPOTS[p.spot]
	p.spent = int(data["towers"]["arrow"]["cost"])
	posts.append(p)
	state = "night"
	lesson = LanternLesson.new(self)
	Audio.set_night(true)


## The lesson is over. The first wave comes when it is called.
func end_lesson() -> void:
	if practice:
		to_title()
		return
	lesson = null
	foes.clear()
	shots.clear()
	for e in drops:
		embers += int(e["value"])
		stats["fetched"] += int(e["value"])
	drops.clear()
	pip.hp = pip.max_hp
	pip.ko = 0.0
	pip.bark_cd = 0.0
	wave = -1
	gap = 1.0
	hold = true
	Audio.sfx("wave")


## Past the lesson to the first day, with everything a run starts with.
func skip_lesson() -> void:
	if practice:
		to_title()
		return
	start()
	gentle = true
	Audio.set_night(false)


## While nothing is on its way, building can be undone for free.
func planning() -> bool:
	return state == "day" or hold or lesson != null


## The run as it stands by day or at dawn. `restore` puts it back.
func snapshot() -> Dictionary:
	var built: Array = []
	for p in posts:
		built.append({"spot": p.spot, "type": p.type, "level": p.level, "spent": p.spent})
	var run := {"night": night, "embers": embers, "hearts": hearts, "perks": perks.duplicate(),
		"posts": built, "stats": stats.duplicate()}
	if gentle and night == 0:
		run["gentle"] = true
	if state == "dawn":
		run["dawn"] = {"offer": offer.duplicate(), "leaked": leaked.duplicate(), "healed": healed}
	if long_night:
		run.merge({"long_night": true, "watch": watch, "cleared": cleared, "seed": run_seed, "offer": offer.duplicate()})
	return run


## Back to the title. The run stays as it was last saved.
func to_title() -> void:
	start()
	state = "title"
	Audio.set_night(false)


func restore(run: Dictionary) -> void:
	start(bool(run.get("long_night", false)))
	gentle = bool(run.get("gentle", false))
	night = clampi(int(run.get("night", 0)), 0, data["nights"].size() - 1)
	embers = maxi(0, int(run.get("embers", embers)))
	hearts = clampi(int(run.get("hearts", hearts)), 1, int(data["tent_hearts"]))
	for id in run.get("perks", []):
		if data["perks"].has(id) and not perks.has(id):
			perks.append(id)
	_raise(run)
	for key in stats:
		stats[key] = run.get("stats", {}).get(key, 0)
	var morning = run.get("dawn", null)
	if morning is Dictionary and not long_night:
		for id in morning.get("offer", []):
			if data["perks"].has(id) and not perks.has(id):
				offer.append(id)
		for i in 2:
			leaked[i] = int(morning.get("leaked", [0, 0])[i])
		healed = int(morning.get("healed", 0))
		if not offer.is_empty():
			state = "dawn"
	if long_night:
		watch = maxi(0, int(run.get("watch", 0)))
		cleared = watch * wave_count()
		run_seed = int(run.get("seed", run_seed))
		for id in run.get("offer", []):
			if data["perks"].has(id) or data["long_night"]["gifts"].has(id):
				offer.append(id)
		if watch > 0:
			state = "camp"
	_update_lights()


## Puts up the towers of a saved run.
func _raise(run: Dictionary) -> void:
	for row in run.get("posts", []):
		var spot := int(row.get("spot", -1))
		var type := String(row.get("type", ""))
		if spot < 0 or spot >= LanternMap.SPOTS.size() or not data["towers"].has(type) or post_at(spot) != null:
			continue
		var p := Post.new()
		p.spot = spot
		p.type = type
		p.pos = LanternMap.SPOTS[spot]
		p.level = clampi(int(row.get("level", 1)), 1, 3)
		p.spent = int(row.get("spent", 0))
		posts.append(p)


## The clearing behind the menu: a saved run's towers, Pip walking to `to` and the
## fire at `fire` of its size. True once Pip is there.
func stage(to: Vector2, fire: float, dt: float) -> bool:
	_fire_light = float(data["fire_light"]) * fire
	pip.moving = false
	if pip.pos.distance_to(to) <= 3.0:
		return true
	_walk(to, float(data["dog"]["speed"]) * 2.2 * dt)
	return false


func dress_stage(run: Dictionary) -> void:
	posts.clear()
	_raise(run)
	posts = posts.filter(func(p): return p.spot not in LanternMap.UNDER_MENU)


# --- Orders ---------------------------------------------------------------

func send(to: Vector2) -> void:
	marked = null
	pip.post = to.clamp(LanternMap.WALK.position, LanternMap.WALK.end)


func sic(foe: Foe) -> void:
	marked = foe


func bark() -> bool:
	var d: Dictionary = data["dog"]
	if pip.bark_cd > 0.0 or pip.ko > 0.0 or state != "night":
		return false
	pip.bark_cd = float(d["bark_cd"]) - (4.0 if perks.has("bark") else 0.0)
	pip.bark_time = 0.45
	stats["barks"] += 1
	var radius := bark_radius()
	for f in foes:
		if LanternMap.ground_dist(f.pos, pip.pos) <= radius:
			f.push += float(d["bark_push"]) * (0.3 if f.type == "boss" else 1.0)
			f.stun = maxf(f.stun, float(d["bark_stun"]))
			f.windup = 0.0
			_let_go(f)
	for p in posts:
		if p.web > 0.0 and LanternMap.ground_dist(p.pos, pip.pos) <= radius:
			_free(p)
	shake = maxf(shake, 5.0)
	Particles.spawn_ring(self, pip.pos.x, pip.pos.y - 12, Palette.C["gold"], radius, 340, 0.4)
	Particles.spawn_ring(self, pip.pos.x, pip.pos.y - 12, Palette.C["cream"], radius, 260, 0.35)
	Particles.spawn_text(self, "WOOF!", pip.pos.x, pip.pos.y - 62, Palette.C["gold"], {"scale": 2})
	Audio.sfx("bark")
	return true


func post_at(spot: int) -> Post:
	for p in posts:
		if p.spot == spot:
			return p
	return null


func build(spot: int, type: String) -> bool:
	var cost := int(data["towers"][type]["cost"])
	if post_at(spot) != null or embers < cost or not unlocked(type):
		Audio.sfx("error")
		return false
	embers -= cost
	var p := Post.new()
	p.spot = spot
	p.type = type
	p.pos = LanternMap.SPOTS[spot]
	p.spent = cost
	posts.append(p)
	_burst(p.pos, [Palette.C["dirt5"], Palette.C["gold"]], 14)
	Audio.sfx("build")
	return true


## Nights or watches behind the player. Each one brings the next defense.
func progress() -> int:
	return watch if long_night else night


func unlocked(type: String) -> bool:
	return progress() >= int(data["towers"][type].get("unlock", 0))


## The defense that arrives after `done` nights or watches, or "".
func arrival(done: int) -> String:
	for type in data["towers"]:
		if done > 0 and int(data["towers"][type].get("unlock", 0)) == done:
			return type
	return ""


func upgrade_cost(p: Post) -> int:
	if p.level >= 3:
		return -1
	return int(round(float(data["towers"][p.type]["cost"]) * float(data["upgrade_ratio"][p.level - 1])))


func upgrade(p: Post) -> bool:
	var cost := upgrade_cost(p)
	if cost < 0 or embers < cost:
		Audio.sfx("error")
		return false
	embers -= cost
	p.spent += cost
	p.level += 1
	_burst(p.pos + Vector2(0, -20), [Palette.C["gold"], Palette.C["cream"]], 16)
	Audio.sfx("upgrade")
	return true


func sell(p: Post) -> void:
	embers += sell_value(p)
	posts.erase(p)
	Audio.sfx("build")


## Full refund while planning, so it can be undone; two thirds at night.
func sell_value(p: Post) -> int:
	return p.spent if planning() else int(p.spent * 0.66)


func begin_night() -> void:
	if state not in ["day", "camp"]:
		return
	offer.clear()
	leaked = [0, 0]
	state = "night"
	wave = -1
	gap = 2.5
	Audio.set_night(true)
	Audio.sfx("wave")


func leaks_tonight() -> int:
	return leaked[0] + leaked[1]


func call_wave() -> void:
	if state == "night" and gap > 0.0:
		gap = 0.0
		hold = false


func pick_perk(id: String) -> void:
	if state != "dawn" or not offer.has(id):
		return
	perks.append(id)
	offer.clear()
	night += 1
	wave = -1
	state = "day"
	Audio.sfx("upgrade")


## The one free gift at camp: a trick for Pip, or something for the tent or purse.
func pick_gift(id: String) -> void:
	if state != "camp" or not offer.has(id):
		return
	offer.clear()
	if data["perks"].has(id):
		perks.append(id)
	else:
		var gift: Dictionary = data["long_night"]["gifts"][id]
		embers += int(gift.get("embers", 0))
		hearts = mini(int(data["tent_hearts"]), hearts + int(gift.get("hearts", 0)))
	Audio.sfx("upgrade")


## The number of the wave being fought, or of the next one, counted from 1.
func long_wave() -> int:
	return watch * wave_count() + maxi(0, wave) + 1


## The line that names the mood of the coming wave.
func omen() -> String:
	return String(Endless.pick(data["long_night"], watch * wave_count() + wave + 2, run_seed)["line"])


## Wave `n` of this Long Night, in the form `data["nights"]` uses. Half the waves
## are mirrored, so no path is ever the safe one.
func _compose(n: int) -> Array:
	var cfg: Dictionary = data["long_night"]
	var swap := hash([run_seed, n]) % 2
	var scaled := Endless.count_scale(n, cfg)
	return Endless.pick(cfg, n, run_seed)["groups"].map(func(g: Dictionary) -> Dictionary:
		var out := g.duplicate()
		out["lane"] = int(g["lane"]) ^ swap
		out["count"] = clampi(roundi(float(g["count"]) * scaled), 1, int(g["max_count"]))
		return out)


## The wave that comes next, for the scouting badges. Empty when none is left.
func next_wave() -> Array:
	if long_night:
		return _compose(watch * wave_count() + wave + 2) if wave + 1 < wave_count() else []
	var waves: Array = data["nights"][night]
	return waves[wave + 1] if wave + 1 < waves.size() else []


func wave_count() -> int:
	if long_night:
		return int(data["long_night"]["waves_per_watch"])
	return data["nights"][night].size()


# --- Numbers perks can change --------------------------------------------

func pip_light() -> float:
	var d: Dictionary = data["dog"]
	if pip.ko > 0.0:
		return float(d["ko_light"])
	return float(d["light"]) + (26.0 if perks.has("wick") else 0.0)


func bark_radius() -> float:
	return float(data["dog"]["bark_radius"]) + (35.0 if perks.has("bark") else 0.0)


func post_light(p: Post) -> float:
	var lit = data["towers"][p.type].get("light", null)
	if lit == null:
		return 0.0
	return float(lit[p.level - 1]) * (0.35 if p.web > 0.0 else 1.0) * (1.0 - p.smother)


func is_lit(at: Vector2) -> bool:
	return _in_pool(at) or beams.any(func(b): return _in_beam(at, b))


## Lit by a fire or a lantern, without counting mirrors.
func _in_pool(at: Vector2) -> bool:
	for l in lights:
		if LanternMap.ground_dist(at, Vector2(l.x, l.y)) <= l.z:
			return true
	return false


## night.gdshader draws the same shape: a bar with round ends.
static func _in_beam(at: Vector2, b: Dictionary) -> bool:
	var tilt := Vector2(1.0, LanternMap.SLANT)
	var from: Vector2 = b["from"] * tilt
	var to: Vector2 = b["to"] * tilt
	return Geometry2D.get_closest_point_to_segment(at * tilt, from, to).distance_to(at * tilt) <= float(b["width"])


# --- Update ---------------------------------------------------------------

func update(dt: float) -> void:
	time += dt
	shake = maxf(0.0, shake - dt * 16.0)
	_heart_flash = maxf(0.0, _heart_flash - dt)
	dark = move_toward(dark, 1.0 if state in ["night", "lost", "title", "camp"] else 0.0, dt * 0.7)
	Particles.update(self, dt)
	if freeze > 0.0:
		freeze -= dt
		return
	if state == "title":
		pip.clock += dt
		_update_lights()
		return
	if state in ["won", "lost"]:
		pip.clock += dt
		pip.moving = false
		return
	_update_pip(dt)
	_update_lights()
	_update_mirrors(dt)
	_update_drops(dt)
	if state != "night":
		return
	if lesson != null:
		lesson.update(dt)
		if state != "night":
			return
	elif not hold:
		_update_waves(dt)
	_update_foes(dt)
	_update_posts(dt)
	_update_shots(dt)
	if state == "night" and lesson == null and foes.is_empty() and _queue.is_empty() and gap <= 0.0:
		cleared += 1
		if wave + 1 >= wave_count():
			if long_night:
				_make_camp()
			else:
				_night_won()
		else:
			gap = float(data["wave_gap"])


func _update_lights() -> void:
	lights.clear()
	lights.append(Vector3(LanternMap.FIRE.x, LanternMap.FIRE.y, _fire_light))
	lights.append(Vector3(pip.pos.x, pip.pos.y, pip_light()))
	for p in posts:
		var r := post_light(p)
		if r > 0.0:
			lights.append(Vector3(p.pos.x, p.pos.y, r))


## Mirrors work only with Pip's own lantern, so lamps cannot do his job. The beam
## follows the unlit spider nearest the tent, and rests on the path.
func _update_mirrors(dt: float) -> void:
	beams.clear()
	for p in posts:
		if p.type != "mirror":
			continue
		var d: Dictionary = data["towers"]["mirror"]
		p.beaming = p.web <= 0.0 and LanternMap.ground_dist(p.pos, pip.pos) <= pip_light()
		if not p.beaming:
			p.aim_at = null
			continue
		var reach := float(d["beam"][p.level - 1])
		if p.aim_at != null and not _beam_wants(p, p.aim_at, reach):
			p.aim_at = null
		if p.aim_at == null:
			p.aim_at = _leader(foes.filter(func(f): return _beam_wants(p, f, reach)))
		var tilt := Vector2(1.0, LanternMap.SLANT)
		var want := ((p.aim_at.pos if p.aim_at != null else _nearest_path(p.pos)) - p.pos) * tilt
		p.aim = want.angle() if is_nan(p.aim) else rotate_toward(p.aim, want.angle(), float(d["turn"]) * dt)
		p.left = cos(p.aim) < 0.0
		beams.append({"from": p.pos, "to": p.pos + Vector2.from_angle(p.aim) * reach / tilt, "width": float(d["beam_width"][p.level - 1])})


func _beam_wants(p: Post, f: Foe, reach: float) -> bool:
	return not f.dead and LanternMap.ground_dist(f.pos, p.pos) <= reach and not _in_pool(f.pos)


static func _nearest_path(at: Vector2) -> Vector2:
	var best := LanternMap.curve(0).get_closest_point(at)
	var other := LanternMap.curve(1).get_closest_point(at)
	return other if other.distance_to(at) < best.distance_to(at) else best


## The spider with the least path left to walk.
static func _leader(among: Array) -> Foe:
	var best: Foe = null
	var left := INF
	for f: Foe in among:
		var to_go := LanternMap.curve(f.lane).get_baked_length() - f.along
		if to_go < left:
			left = to_go
			best = f
	return best


func _update_waves(dt: float) -> void:
	if gap > 0.0:
		gap -= dt
		if gap > 0.0:
			return
	if gap <= 0.0 and _queue.is_empty() and foes.is_empty() and wave + 1 < wave_count():
		_keep_wave()
		var groups := next_wave()
		wave += 1
		_wave_clock = 0.0
		for g in groups:
			for i in int(g["count"]):
				_queue.append({"at": float(g.get("delay", 0.0)) + i * float(g["gap"]),
					"type": g["type"], "lane": int(g["lane"])})
		_queue.sort_custom(func(a, b): return a["at"] < b["at"])
		Audio.sfx("wave")
	_wave_clock += dt
	while not _queue.is_empty() and _queue[0]["at"] <= _wave_clock:
		var q: Dictionary = _queue.pop_front()
		spawn(q["type"], q["lane"], 0.0)


func spawn(type: String, lane: int, along: float) -> Foe:
	var d: Dictionary = data["enemies"][type]
	var f := Foe.new()
	f.type = type
	f.lane = lane
	f.along = along
	f.side = 0.0 if type == "boss" else randf_range(-9.0, 9.0)
	f.max_hp = float(d["hp"]) * _hp_scale(type)
	f.hp = f.max_hp
	f.speed = d["speed"]
	f.armor = d["armor"]
	f.dmg = d["dmg"]
	f.seed = randf() * 10.0
	_place(f)
	foes.append(f)
	if type == "boss":
		Audio.sfx("boss")
		shake = 8.0
	return f


func _hp_scale(type: String) -> float:
	if long_night:
		var cfg: Dictionary = data["long_night"]
		return Endless.boss_hp(long_wave(), cfg) if type == "boss" \
			else float(cfg["hp_base"]) * Endless.hp_mul(long_wave(), cfg)
	return 1.0 if type == "boss" else float(data["night_hp"][night])


func _place(f: Foe) -> void:
	var c := LanternMap.curve(f.lane)
	var ahead := c.sample_baked(f.along + 6.0) - c.sample_baked(f.along)
	if absf(ahead.x) > 0.6:
		f.left = ahead.x < 0.0
	f.pos = _path_pos(f)


func _path_pos(f: Foe) -> Vector2:
	var c := LanternMap.curve(f.lane)
	var at := c.sample_baked(f.along)
	return at + (c.sample_baked(f.along + 6.0) - at).orthogonal().normalized() * f.side


func _update_pip(dt: float) -> void:
	var d: Dictionary = data["dog"]
	pip.clock += dt
	pip.bite_cd = maxf(0.0, pip.bite_cd - dt)
	pip.bite_time = maxf(0.0, pip.bite_time - dt)
	pip.bark_cd = maxf(0.0, pip.bark_cd - dt)
	pip.bark_time = maxf(0.0, pip.bark_time - dt)
	pip.hurt = maxf(0.0, pip.hurt - dt)
	pip.moving = false
	if pip.ko > 0.0:
		pip.ko -= dt
		if pip.ko <= 0.0:
			pip.hp = pip.max_hp * 0.6
			Particles.spawn_text(self, "PIP IS UP!", pip.pos.x, pip.pos.y - 50, Palette.C["gold"], {"scale": 2})
		return
	if state == "day":
		pip.hp = pip.max_hp
	elif LanternMap.ground_dist(pip.pos, LanternMap.FIRE) < 90.0:
		pip.hp = minf(pip.max_hp, pip.hp + float(d["rest"]) * dt)
	var speed := float(d["speed"]) * (1.25 if perks.has("paws") else 1.0)
	if marked != null and marked.dead:
		pip.post = pip.pos
		marked = null
	for p in posts:
		if LanternMap.ground_dist(p.pos, pip.pos) < 46.0:
			if p.web > 0.0:
				_free(p)
			if p.out:
				_relight(p)
	var prey := marked
	var travelling := pip.pos.distance_to(pip.post) > float(d["leash"]) and marked == null
	if prey == null and not travelling:
		var best := float(d["leash"])
		for f in foes:
			var far := LanternMap.ground_dist(f.pos, pip.post)
			if far < best:
				best = far
				prey = f
	if prey != null:
		var near := pip.pos.distance_to(prey.pos)
		if near > float(d["reach"]) * 0.8:
			_walk(prey.pos, speed * dt)
		else:
			pip.left = prey.pos.x < pip.pos.x
		if near <= float(d["reach"]) + (26.0 if prey.type == "boss" else 0.0):
			bite(prey)
	elif pip.pos.distance_to(pip.post) > 3.0:
		_walk(pip.post, speed * dt)


func _walk(to: Vector2, step: float) -> void:
	var before := pip.pos
	pip.pos = pip.pos.move_toward(to, step).clamp(LanternMap.WALK.position, LanternMap.WALK.end)
	pip.moving = true
	if absf(pip.pos.x - before.x) > 0.05:
		pip.left = pip.pos.x < before.x


func bite(f: Foe) -> void:
	if pip.bite_cd > 0.0 or pip.ko > 0.0:
		return
	pip.bite_cd = float(data["dog"]["bite_cd"])
	pip.bite_time = 0.26
	pip.left = f.pos.x < pip.pos.x
	stats["bites"] += 1
	_let_go(f)
	freeze = 0.035
	stats["pip_dmg"] += hit(f, float(data["dog"]["bite"]) + (8.0 if perks.has("teeth") else 0.0))
	_burst(f.pos + Vector2(0, -10), [Palette.C["cream"], Palette.C["purple5"]], 5)
	Audio.sfx("biteHit")


func _update_foes(dt: float) -> void:
	var blocked := 0
	for f in foes:
		var d: Dictionary = data["enemies"][f.type]
		f.lit = f.watched or is_lit(f.pos)
		f.flash = maxf(0.0, f.flash - dt)
		f.stun = maxf(0.0, f.stun - dt)
		f.slow_time = maxf(0.0, f.slow_time - dt)
		f.attack = maxf(0.0, f.attack - dt)
		f.lunge = maxf(0.0, f.lunge - dt)
		if f.burn_time > 0.0:
			f.burn_time -= dt
			f.hp -= f.burn * dt
			stats["tower_dmg"] += f.burn * dt
			if randf() < dt * 8.0:
				_burst(f.pos + Vector2(0, -14), [Palette.C["orange"], Palette.C["ember"]], 1)
			if f.hp <= 0.0:
				_kill(f)
				continue
		if f.push > 0.0:
			var step := minf(f.push, 420.0 * dt)
			f.push -= step
			f.along = maxf(0.0, f.along - step)
			if not f.astray:
				_place(f)
		if f.stun > 0.0:
			continue
		if d.has("web_range"):
			_web_attack(f, d, dt)
		if d.has("brood"):
			f.brood_cd -= dt
			if f.brood_cd <= 0.0:
				f.brood_cd = d["brood_cd"]
				for i in int(d["brood"]):
					var baby := spawn("crawler", f.lane, maxf(0.0, f.along + randf_range(-30, 40)))
					baby.hp *= 0.6
				Audio.sfx("boss")
		# Pip can hold two spiders at a time; the rest stream past him.
		f.fighting = pip.ko <= 0.0 and blocked < 2 and not f.clinging and f.pos.distance_to(pip.pos) < (62.0 if f.type == "boss" else 38.0)
		if f.fighting:
			blocked += 1
			if f.attack <= 0.0:
				f.attack = 1.0
				_hurt_pip(f.dmg)
			if f.type != "boss":
				f.windup = 0.0
				continue
		if d.has("snuff_range") and _seek_light(f, d, dt):
			continue
		if d.has("spit_range") and _spit_attack(f, d, dt):
			continue
		if f.along < f.stop:
			f.along = minf(f.stop, f.along + foe_speed(f) * (f.slow if f.slow_time > 0.0 else 1.0) * dt)
		_place(f)
		if f.along >= LanternMap.curve(f.lane).get_baked_length() - 4.0:
			f.dead = true
			hearts = maxi(0, hearts - int(d["hearts"]))
			stats["leaks"] += 1
			leaked[f.lane] += 1
			_heart_flash = 0.5
			shake = 7.0
			Audio.sfx("hurt")
			if hearts == 0 and gentle and night == 0 and not _before_wave.is_empty():
				_try_wave_again()
				return
			if hearts == 0:
				state = "lost"
				Audio.set_night(false)
				Audio.sfx("lose")
				return
	foes = foes.filter(func(f): return not f.dead)


## Remembers the first night just before a wave, to come back to.
func _keep_wave() -> void:
	if gentle and night == 0:
		_before_wave = {"run": snapshot(), "wave": wave, "cleared": cleared, "drops": drops.duplicate(true)}


## The tent fell on a gentle first night. Everything goes back to before the wave,
## with a little help, and the wave waits to be called.
func _try_wave_again() -> void:
	var run: Dictionary = _before_wave["run"]
	foes.clear()
	shots.clear()
	posts.clear()
	_queue.clear()
	drops.assign(_before_wave["drops"])
	_raise(run)
	for key in stats:
		stats[key] = run["stats"][key]
	embers = int(run["embers"]) + int(data["lesson"]["retry_embers"])
	hearts = maxi(int(run["hearts"]), int(data["lesson"]["retry_hearts"]))
	leaked = [0, 0]
	wave = _before_wave["wave"]
	cleared = _before_wave["cleared"]
	gap = 1.0
	hold = true
	retries += 1
	marked = null
	pip.pos = LanternMap.HOME
	pip.post = LanternMap.HOME
	pip.hp = pip.max_hp
	pip.ko = 0.0
	Audio.sfx("wave")


## The Widow really does speed up once she is half dead.
func foe_speed(f: Foe) -> float:
	return f.speed * (float(data["enemies"][f.type].get("wounded_speed", 1.0)) if f.wounded else 1.0)


func _hurt_pip(amount: float) -> void:
	pip.hp -= amount
	pip.hurt = 0.25
	Audio.sfx("hurt")
	if pip.hp <= 0.0:
		pip.hp = 0.0
		pip.ko = data["dog"]["ko_time"]
		pip.post = pip.pos
		marked = null
		shake = 7.0
		Particles.spawn_text(self, "PIP IS DOWN!", pip.pos.x, pip.pos.y - 50, Palette.C["eye"], {"scale": 2, "life": 1.6})


func _web_attack(f: Foe, d: Dictionary, dt: float) -> void:
	f.web_cd -= dt
	if f.web_cd > 0.0:
		return
	var best: Post = null
	var near := float(d["web_range"])
	for p in posts:
		var far := LanternMap.ground_dist(p.pos, f.pos)
		if p.web <= 0.0 and far < near:
			near = far
			best = p
	if best == null:
		return
	f.web_cd = d["web_cd"]
	shots.append({"kind": "web", "pos": f.pos + Vector2(0, -20), "post": best})


## True while the spider stands still to aim or recover. It aims at where Pip is
## when the venom leaves, so moving him is always enough to dodge.
func _spit_attack(f: Foe, d: Dictionary, dt: float) -> bool:
	if f.windup > 0.0:
		f.windup -= dt
		if f.windup <= 0.0:
			f.windup = 0.0
			f.spit_cd = d["spit_cd"]
			f.lunge = 0.3
			var from := f.pos + Vector2(-26 if f.left else 26, -14)
			shots.append({"kind": "venom", "pos": from, "from": from, "to": pip.pos, "t": 0.0,
				"time": float(d["spit_time"]), "dmg": float(d["spit_dmg"]), "splash": float(d["spit_splash"])})
			Audio.sfx("fire")
		return true
	if f.lunge > 0.0:
		return true
	f.spit_cd -= dt
	if f.spit_cd > 0.0 or pip.ko > 0.0 or LanternMap.ground_dist(f.pos, pip.pos) > float(d["spit_range"]):
		return false
	f.windup = d["spit_windup"]
	f.left = pip.pos.x < f.pos.x
	return true


## A snuffer leaves the path for the nearest light on a post, climbs it and
## smothers it. Pip's bite or bark breaks its hold. True while it is off the path.
func _seek_light(f: Foe, d: Dictionary, dt: float) -> bool:
	f.snuff_cd = maxf(0.0, f.snuff_cd - dt)
	var step := float(d["snuff_speed"]) * (f.slow if f.slow_time > 0.0 else 1.0) * dt
	if f.prey == null and f.snuff_cd <= 0.0 and f.meal < float(d["snuff_time"]):
		f.prey = _nearest_light(f, float(d["snuff_range"]))
		f.astray = f.astray or f.prey != null
	if f.prey != null and (not posts.has(f.prey) or f.prey.out):
		_let_go(f)
	if f.clinging:
		f.perch = move_toward(f.perch, perch_of(f.prey).y, 130.0 * dt)
		if f.perch < perch_of(f.prey).y:
			return true
		var before := f.prey.smother
		f.prey.smother = minf(1.0, before + dt / float(d["snuff_fade"]))
		if before < 1.0 and f.prey.smother >= 1.0:
			Particles.spawn_text(self, "SMOTHERED!", f.prey.pos.x, f.prey.pos.y - 96, Palette.C["web"], {"scale": 2, "life": 1.2})
			Audio.sfx("error")
		f.meal += dt
		if f.meal >= float(d["snuff_time"]):
			f.prey.out = true
			_let_go(f)
		return true
	f.perch = move_toward(f.perch, 0.0, 260.0 * dt)
	if not f.astray:
		return false
	# A step in front of the post, so it is drawn over it.
	var goal := f.prey.pos + Vector2(perch_of(f.prey).x, 2) if f.prey != null else _path_pos(f)
	if absf(goal.x - f.pos.x) > 0.6:
		f.left = goal.x < f.pos.x
	f.pos = f.pos.move_toward(goal, step)
	if f.pos.distance_to(goal) < 1.0:
		if f.prey != null:
			f.clinging = true
		else:
			f.astray = false
	return true


## Where a snuffer sits on a post: to the side, and up.
static func perch_of(p: Post) -> Vector2:
	return PERCH[p.type][p.level - 1]


## The nearest burning post in reach that no other snuffer has picked.
func _nearest_light(f: Foe, reach: float) -> Post:
	var best: Post = null
	for p in posts:
		var far := LanternMap.ground_dist(p.pos, f.pos)
		if far < reach and not p.out and post_light(p) > 0.0 and not foes.any(func(o): return o.prey == p):
			reach = far
			best = p
	return best


## Drops a snuffer off its light. It needs a moment before it tries again.
func _let_go(f: Foe) -> void:
	if f.prey == null:
		return
	f.prey = null
	f.clinging = false
	f.snuff_cd = data["enemies"][f.type]["snuff_cd"]


func _relight(p: Post) -> void:
	p.out = false
	Particles.spawn_text(self, "RELIT!", p.pos.x, p.pos.y - 96, Palette.C["gold"], {"scale": 2})
	_burst(p.pos + Vector2(0, -60), [Palette.C["gold"], Palette.C["ember"]], 14)
	Audio.sfx("pickup")


func _free(p: Post) -> void:
	p.web = 0.0
	Particles.spawn_text(self, "FREED!", p.pos.x, p.pos.y - 70, Palette.C["cream"], {"scale": 2})
	_burst(p.pos + Vector2(0, -30), [Palette.C["web"], Palette.C["white"]], 14)
	Audio.sfx("pickup")


## Each owl keeps its eyes on a spider the light does not reach until it dies,
## walks into the light or gets out of range.
func _update_owls() -> void:
	var held := foes.filter(func(f): return f.watched)
	for f in foes:
		f.watched = false
	for p in posts:
		if p.type != "owl" or p.web > 0.0:
			continue
		var d: Dictionary = data["towers"]["owl"]
		for i in int(d["watch"][p.level - 1]):
			var seen := func(f: Foe) -> bool:
				return not f.dead and not f.watched and not is_lit(f.pos) and LanternMap.ground_dist(f.pos, p.pos) <= float(d["range"])
			var f := _leader(held.filter(seen))
			if f == null:
				f = marked if marked != null and seen.call(marked) else _leader(foes.filter(seen))
			if f == null:
				break
			f.watched = true
			if i == 0:
				p.left = f.pos.x < p.pos.x


## One ring frees every webbed neighbour and throws snuffers off their lights.
## True if there was something to shake off.
func _ring_bell(p: Post, reach: float) -> bool:
	var webbed := posts.filter(func(o): return o.web > 0.0 and LanternMap.ground_dist(o.pos, p.pos) <= reach)
	var clingers := foes.filter(func(f): return f.clinging and LanternMap.ground_dist(f.pos, p.pos) <= reach)
	for o in webbed:
		_free(o)
	for f in clingers:
		_let_go(f)
		f.stun = maxf(f.stun, 0.9)
	if webbed.is_empty() and clingers.is_empty():
		return false
	Particles.spawn_ring(self, p.pos.x, p.pos.y, Palette.C["gold"], reach, 340, 0.45)
	Audio.sfx("bark")
	return true


func _update_posts(dt: float) -> void:
	_update_owls()
	for p in posts:
		p.since_shot += dt
		if p.smother > 0.0 and not p.out and not foes.any(func(o): return o.clinging and o.prey == p):
			p.smother = maxf(0.0, p.smother - dt * 2.0)
		if p.web > 0.0:
			p.web -= dt
			continue
		var d: Dictionary = data["towers"][p.type]
		if p.type in ["lantern", "mirror", "owl"]:
			continue
		p.cooldown -= dt * (1.2 if perks.has("strings") else 1.0)
		if p.cooldown > 0.0:
			continue
		var i := p.level - 1
		if p.type == "bramble":
			var hit_any := false
			for f in foes:
				if LanternMap.ground_dist(f.pos, p.pos) <= float(d["range"]):
					f.slow = d["slow"][i]
					f.slow_time = 1.0
					stats["tower_dmg"] += hit(f, d["dmg"][i])
					hit_any = true
			p.cooldown = 1.0 / float(d["rate"][i]) if hit_any else 0.1
			if hit_any:
				p.since_shot = 0.0
			continue
		if p.type == "bell":
			if _ring_bell(p, float(d["range"])):
				p.cooldown = d["every"][i]
				p.since_shot = 0.0
			continue
		var target := _pick_target(p, float(d["range"]))
		if target == null:
			continue
		p.cooldown = 1.0 / float(d["rate"][i])
		p.since_shot = 0.0
		p.left = p.type != "brazier" and target.pos.x < p.pos.x
		var from := p.pos + (MUZZLE[p.type][i] as Vector2) * Vector2(-1.0 if p.left else 1.0, 1.0)
		shots.append({"kind": p.type, "pos": from, "from": from,
			"foe": target, "to": target.pos, "dmg": float(d["dmg"][i]), "t": 0.0,
			"burn": float(d["burn"][i]) if d.has("burn") else 0.0, "crack": int(d["crack"][i]) if d.has("crack") else 0})
		Audio.sfx("arrow" if p.type == "arrow" else "fire")


## The lit spider furthest along its lane; the one Pip was sent after wins.
func _pick_target(p: Post, reach: float) -> Foe:
	var best: Foe = null
	var left := INF
	for f in foes:
		var fair := f.lit or p.type == "catapult" and f == marked
		if not fair or LanternMap.ground_dist(f.pos, p.pos) > reach:
			continue
		if f == marked:
			return f
		var to_go := LanternMap.curve(f.lane).get_baked_length() - f.along
		if to_go < left:
			left = to_go
			best = f
	return best


func _update_shots(dt: float) -> void:
	for s in shots:
		match s["kind"]:
			"web":
				var post: Post = s["post"]
				s["pos"] = (s["pos"] as Vector2).move_toward(post.pos + Vector2(0, -30), 190.0 * dt)
				if (s["pos"] as Vector2).distance_to(post.pos + Vector2(0, -30)) < 3.0:
					post.web = data["web_time"]
					s["done"] = true
					Particles.spawn_text(self, "WEBBED!", post.pos.x, post.pos.y - 70, Palette.C["web"], {"scale": 2, "life": 1.2})
					Audio.sfx("error")
			"arrow":
				var f: Foe = s["foe"]
				var goal := (f.body() if not f.dead else s["to"] as Vector2) + Vector2(0, -10)
				s["to"] = goal
				s["pos"] = (s["pos"] as Vector2).move_toward(goal, 620.0 * dt)
				if (s["pos"] as Vector2).distance_to(goal) < 4.0:
					s["done"] = true
					if not f.dead:
						stats["tower_dmg"] += hit(f, s["dmg"])
			"brazier":
				var f: Foe = s["foe"]
				if not f.dead:
					s["to"] = f.pos
				s["t"] += dt / 0.6
				var t: float = minf(1.0, s["t"])
				s["pos"] = (s["from"] as Vector2).lerp(s["to"], t) + Vector2(0, -sin(t * PI) * 46.0)
				if t >= 1.0:
					s["done"] = true
					_explode(s["to"], s["dmg"], s["burn"])
			"catapult":
				var f: Foe = s["foe"]
				if not f.dead:
					s["to"] = f.pos
				s["t"] += dt / float(data["towers"]["catapult"]["flight"])
				var t: float = minf(1.0, s["t"])
				s["pos"] = (s["from"] as Vector2).lerp(s["to"], t) + Vector2(0, -sin(t * PI) * 90.0)
				if t >= 1.0:
					s["done"] = true
					_crash(s["to"], s["dmg"], s["crack"])
			"venom":
				s["t"] += dt / float(s["time"])
				var t: float = minf(1.0, s["t"])
				s["pos"] = (s["from"] as Vector2).lerp(s["to"], t) + Vector2(0, -sin(t * PI) * 54.0)
				if t >= 1.0:
					s["done"] = true
					_splat(s["to"], s["dmg"], s["splash"])
	shots = shots.filter(func(s): return not s.has("done"))


func _explode(at: Vector2, dmg: float, burn: float) -> void:
	var d: Dictionary = data["towers"]["brazier"]
	for f in foes:
		if LanternMap.ground_dist(f.pos, at) <= float(d["splash"]):
			f.burn = maxf(f.burn, burn)
			f.burn_time = d["burn_time"]
			stats["tower_dmg"] += hit(f, dmg)
	_burst(at + Vector2(0, -6), [Palette.C["orange"], Palette.C["gold"], Palette.C["red"]], 16)
	Particles.spawn_ring(self, at.x, at.y, Palette.C["orange"], d["splash"], 170, 0.28)
	Audio.sfx("explode")


## A stone takes armour off for good before it hurts.
func _crash(at: Vector2, dmg: float, crack: int) -> void:
	for f in foes:
		if LanternMap.ground_dist(f.pos, at) <= float(data["towers"]["catapult"]["splash"]):
			if f.armor > 0.0:
				f.armor = maxf(0.0, f.armor - crack)
				if f.armor == 0.0:
					Particles.spawn_text(self, "CRACKED!", f.pos.x, f.pos.y - 48, Palette.C["cream"], {"scale": 2})
			stats["tower_dmg"] += hit(f, dmg)
	_burst(at + Vector2(0, -4), [Palette.C["stone4"], Palette.C["white"], Palette.C["dirt5"]], 18)
	Particles.spawn_ring(self, at.x, at.y, Palette.C["cream"], data["towers"]["catapult"]["splash"], 200, 0.25)
	shake = maxf(shake, 3.0)
	Audio.sfx("explode")


func _splat(at: Vector2, dmg: float, splash: float) -> void:
	_burst(at + Vector2(0, -4), [Palette.C["tealGlow"], Palette.C["green6"], Palette.C["green5"]], 18)
	Particles.spawn_ring(self, at.x, at.y, Palette.C["tealGlow"], splash, 150, 0.28)
	Audio.sfx("explode")
	if pip.ko <= 0.0 and LanternMap.ground_dist(pip.pos, at) <= splash:
		_hurt_pip(dmg)


## Returns the damage that landed.
func hit(f: Foe, amount: float) -> float:
	if f.dead:
		return 0.0
	var dealt := maxf(1.0, amount - f.armor)
	f.hp -= dealt
	f.flash = 0.1
	if not f.wounded and f.hp > 0.0 and f.hp <= f.max_hp * 0.5 and data["enemies"][f.type].has("wounded_speed"):
		f.wounded = true
		shake = maxf(shake, 7.0)
		Particles.spawn_text(self, "WOUNDED, AND FASTER!", f.pos.x, f.pos.y - 100, Palette.C["eye"], {"scale": 2, "life": 1.8})
		Audio.sfx("boss")
	if f.hp <= 0.0:
		_kill(f)
	return dealt


func _kill(f: Foe) -> void:
	if f.dead:
		return
	f.dead = true
	f.prey = null
	f.clinging = false
	stats["kills"] += 1
	freeze = maxf(freeze, 0.3 if f.type == "boss" else 0.0)
	Audio.sfx("kill")
	_burst(f.pos + Vector2(0, -12), [Palette.C["purple4"], Palette.C["purple5"], Palette.C["web"]],
		40 if f.type == "boss" else 12)
	var worth := int(data["enemies"][f.type]["embers"])
	while worth > 0:
		var value := mini(worth, 10)
		worth -= value
		drops.append({"pos": f.pos + Vector2(randf_range(-12, 12), randf_range(-6, 6)) * (4.0 if f.type == "boss" else 1.0),
			"value": value, "life": 14.0})
	if f.type == "boss":
		shake = 12.0
		for other in foes:
			if not other.dead:
				_kill(other)


func _update_drops(dt: float) -> void:
	var reach := float(data["dog"]["fetch"])
	var pull := 150.0 if perks.has("fetch") else 62.0
	for e in drops:
		# Dawn sweeps up what is left, so the last wave never punishes winning.
		if state == "night" and lesson == null:
			e["life"] -= dt
			if e["life"] <= 0.0:
				stats["cold"] += int(e["value"])
				continue
		if pip.ko > 0.0:
			continue
		var at: Vector2 = e["pos"]
		var far := at.distance_to(pip.pos)
		if state != "night" or far < pull:
			e["pos"] = at.move_toward(pip.pos, (420.0 if state != "night" else 210.0) * dt)
		if (e["pos"] as Vector2).distance_to(pip.pos) < reach * 0.6:
			e["life"] = 0.0
			embers += int(e["value"])
			stats["fetched"] += int(e["value"])
			Particles.spawn_text(self, "+%d" % int(e["value"]), at.x, at.y - 24, Palette.C["ember"], {"scale": 2})
			Audio.sfx("pickup")
	drops = drops.filter(func(e): return e["life"] > 0.0)


func _rest() -> void:
	shots.clear()
	for p in posts:
		p.web = 0.0
		p.smother = 0.0
		p.out = false
	pip.ko = 0.0
	pip.hp = pip.max_hp
	marked = null


## A pause in the dark after each watch. The tent does not mend by itself.
func _make_camp() -> void:
	_rest()
	Audio.sfx("dawn")
	# Everything is picked up at once, because the run is saved right now.
	var found := 0
	for e in drops:
		found += int(e["value"])
	drops.clear()
	stats["fetched"] += found
	watch += 1
	wave = -1
	embers += found + int(data["long_night"]["camp_embers"])
	state = "camp"
	offer.assign(_gifts())


## Two tricks Pip does not know yet, then whatever fills the third card.
func _gifts() -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "gift", watch])
	var tricks: Array[String] = []
	for id in data["perks"]:
		if not perks.has(id):
			tricks.insert(rng.randi_range(0, tricks.size()), id)
	var out: Array[String] = tricks.slice(0, 2)
	if hearts < int(data["tent_hearts"]):
		out.append("mend")
	out.append("supplies")
	return out.slice(0, 3)


func _night_won() -> void:
	_rest()
	Audio.set_night(false)
	Audio.sfx("dawn")
	if night + 1 >= data["nights"].size():
		state = "won"
		return
	embers += int(data["dawn_embers"])
	healed = mini(int(data["dawn_hearts"]), int(data["tent_hearts"]) - hearts)
	hearts += healed
	state = "dawn"
	var pool: Array[String] = []
	for id in data["perks"]:
		if not perks.has(id):
			pool.append(id)
	pool.shuffle()
	offer.assign(pool.slice(0, 3))


func _burst(at: Vector2, colors: Array, count: int) -> void:
	Particles.spawn_particles(self, at.x, at.y, count, {"colors": colors, "speed": 90, "gravity": 190, "life": 0.4, "size": 2})
