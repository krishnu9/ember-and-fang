extends Node
## Developer conveniences previously exposed through `window.__game` plus a
## headless/windowed screenshot hook for verification:
##
##   Godot --path . -- --auto-start --capture=user://shot.png --frames=30
##
## The last known Game instance is exposed as `Debug.game`.

var game = null
var capture_path: String = ""
var capture_frames: int = 30
var quit_after_capture: bool = true
var auto_start: bool = false
## `--mode=endless` makes `--auto-start` begin a Long Night.
var mode: String = "campaign"
var start_day: int = 0
var start_cycle: int = 1
var start_phase: String = ""
var open_menu: String = ""
## `--menu-index=1` moves the opened menu's selection, so a capture can show a
## strip that follows the cursor instead of only its first row.
var menu_index: int = -1
var start_paused: bool = false
## `--build=arrow:3,bramble:1` builds each type on the next free pad.
var build_specs: Array = []
var grant_resources: int = 0
## `--upgrades=tent:2,fire:2` sets camp upgrade levels for art capture.
var upgrade_specs: Dictionary = {}
var spawn_types: Array = []
var spawn_at := Vector2.INF
var break_defense: bool = false
var force_enrage: bool = false
var force_tutorial: bool = false
## `--placing` boots straight into placement mode so the ground markers can be
## captured without driving input.
var placing_on_boot: bool = false
## `--salvage` places one tower and salvages it, so the returned slot is visible.
var salvage_on_boot: bool = false
## `--rowan=gather` assigns an order at boot so the work pose can be captured.
var rowan_order_spec: String = ""
## `--buy-mark` buys today's first offer at boot, for the purchase capture.
var buy_mark_on_boot: bool = false
## `--widow-gift` claims the Widow's signature at boot, for the grant capture.
var widow_gift_on_boot: bool = false
## `--hold-gather` stands the dog at the bottom tree with E held, so the chain
## can be captured without driving input.
var hold_gather_on_boot: bool = false
## `--drop-demo` kills crawlers through the real loot table until a wood pickup
## lands, so the drop can be captured without fighting a night.
var drop_demo_on_boot: bool = false
## `--marks=cinder_fang:2,red_tooth:1` seeds held marks at boot.
var mark_specs: Dictionary = {}
## `--eat-berry` wounds the dog and eats a berry at boot, so the split heal's
## floating `+N` can be captured without driving input.
var eat_berry_on_boot: bool = false
## `--intermission` clears the first wave's spawns at boot so the runner opens
## its seven-second intermission, for the quiet-HUD capture.
var intermission_on_boot: bool = false
## `--dog-anim=attack:3` freezes one dog animation frame for a capture.
var dog_anim_state: String = ""
var dog_anim_frame: int = 0


func _ready() -> void:
	for arg in OS.get_cmdline_args():
		_parse(arg)
	for arg in OS.get_cmdline_user_args():
		_parse(arg)
	# Before the main scene boots, so start_run() attaches the tutorial and
	# suppresses the normal first-run toast.
	if force_tutorial:
		SaveGame.tutorial_done = false


func _parse(arg: String) -> void:
	if arg.begins_with("--capture="):
		capture_path = arg.substr(10)
	elif arg.begins_with("--frames="):
		capture_frames = int(arg.substr(9))
	elif arg == "--keep-open":
		quit_after_capture = false
	elif arg == "--auto-start":
		auto_start = true
	elif arg.begins_with("--mode="):
		mode = arg.substr(7)
	elif arg.begins_with("--day="):
		start_day = int(arg.substr(6))
	elif arg.begins_with("--cycle="):
		start_cycle = int(arg.substr(8))
	elif arg.begins_with("--phase="):
		start_phase = arg.substr(8)
	elif arg.begins_with("--open-menu="):
		open_menu = arg.substr(12)
	elif arg.begins_with("--menu-index="):
		menu_index = int(arg.substr(13))
	elif arg == "--paused":
		start_paused = true
	elif arg.begins_with("--build="):
		for spec in arg.substr(8).split(","):
			if spec != "":
				build_specs.append(spec)
	elif arg.begins_with("--resources="):
		grant_resources = int(arg.substr(12))
	elif arg.begins_with("--upgrades="):
		for pair in arg.substr(11).split(","):
			var parts := String(pair).split(":")
			if parts.size() == 2:
				upgrade_specs[parts[0]] = int(parts[1])
	elif arg == "--break-defense":
		break_defense = true
	elif arg == "--enrage":
		force_enrage = true
	elif arg == "--tutorial":
		force_tutorial = true
	elif arg == "--placing":
		placing_on_boot = true
	elif arg == "--salvage":
		salvage_on_boot = true
	elif arg.begins_with("--rowan="):
		rowan_order_spec = arg.substr(8)
	elif arg == "--buy-mark":
		buy_mark_on_boot = true
	elif arg == "--widow-gift":
		widow_gift_on_boot = true
	elif arg == "--hold-gather":
		hold_gather_on_boot = true
	elif arg == "--drop-demo":
		drop_demo_on_boot = true
	elif arg == "--eat-berry":
		eat_berry_on_boot = true
	elif arg == "--intermission":
		intermission_on_boot = true
	elif arg.begins_with("--dog-anim="):
		var parts := arg.substr(11).split(":")
		if parts.size() >= 1 and parts[0] != "":
			dog_anim_state = parts[0]
			if parts.size() > 1:
				dog_anim_frame = int(parts[1])
	elif arg.begins_with("--marks="):
		for pair in arg.substr(8).split(","):
			var parts := String(pair).split(":")
			if parts.size() == 2:
				mark_specs[parts[0]] = int(parts[1])
	elif arg.begins_with("--spawn="):
		for t in arg.substr(8).split(","):
			if t != "":
				spawn_types.append(t)
	elif arg.begins_with("--at="):
		var parts := arg.substr(5).split(",")
		if parts.size() == 2:
			spawn_at = Vector2(float(parts[0]), float(parts[1]))


func prepare(game_ref) -> void:
	game = game_ref
	if start_day > 1:
		game.day = start_day
	if start_cycle > 1:
		game.cycle = start_cycle
		game.capture_checkpoint()
		game.show_banner("CYCLE %d" % start_cycle, "THE FOREST GROWS STRONGER", 4.0)
	if spawn_at.is_finite():
		game.dog.x = spawn_at.x
		game.dog.y = spawn_at.y
	if dog_anim_state != "":
		game.dog.anim_override = dog_anim_state
		game.dog.anim_override_frame = dog_anim_frame
		game.dog.moving = dog_anim_state == "run"
		if dog_anim_state == "ko":
			game.dog.ko = game.dog.koMax
	# Before the phase switch: a dusk transition pays the day's Rowan order out,
	# so `--rowan=scout --phase=dusk` reports before the night it describes.
	if rowan_order_spec != "" and GameData.rowan_orders.has(rowan_order_spec):
		game.assign_rowan_order(rowan_order_spec)
	if start_phase == "night" and game.phase == "day":
		game.begin_dusk()
		game.begin_night()
	elif start_phase == "dusk" and game.phase == "day":
		game.begin_dusk()
	elif start_phase == "camp" and game.mode == "endless" and game.phase == "day":
		game.begin_dusk()
		game.begin_night()
		game.make_camp()
	elif start_phase == "title":
		game.setup_title()
	elif start_phase == "win":
		game.phase = "win"
		game.victoryPending = true
	elif start_phase == "gameover":
		game.phase = "gameover"
	elif start_phase == "dawn":
		game.phase = "dawn"
		game.phaseTime = 2.0

	for key in upgrade_specs.keys():
		game.upgrades[key] = upgrade_specs[key]
	if upgrade_specs.has("tent"):
		var tent_level: int = int(upgrade_specs["tent"])
		game.world.tent.maxHp = WorldLayout.TENT_MAX_HP + 40.0 * tent_level
		game.world.tent.hp = game.world.tent.maxHp

	if grant_resources > 0:
		game.resources = {
			"wood": grant_resources,
			"stone": grant_resources,
			"berries": grant_resources,
			"herbs": grant_resources,
		}
	var pad_index := 0
	if build_specs.size() > game.slots_total:
		# Debug builds bypass the slot budget; keep the HUD honest for captures.
		game.slots_total = build_specs.size()
	for spec in build_specs:
		var spot = _next_free_spot(game)
		if spot == null:
			break
		var parts: PackedStringArray = String(spec).split(":")
		var level := 1
		if parts.size() > 1:
			level = clampi(int(parts[1]), 1, 3)
		if not game.try_place_build(parts[0], spot):
			continue
		var tower: Tower = game.world.pads[game.world.pads.size() - 1].tower
		if tower != null:
			var stats: Dictionary = TowerData.DEFS[tower.type]["levels"][level - 1]
			tower.level = level
			tower.maxHp = stats["hp"]
			tower.hp = stats["hp"]
		pad_index += 1

	for t in spawn_types:
		Enemies.spawn(game, String(t), 0)

	if force_enrage:
		for e in game.enemies:
			if e.type == "boss":
				e.hp = e.maxHp * 0.4
				e.web_cd = 0.0

	if break_defense:
		if game.world.pads.is_empty():
			game.try_place_build("arrow", _next_free_spot(game))
		if not game.world.pads.is_empty():
			var pad = game.world.pads[0]
			pad.tower.broken = true
			pad.tower.hp = 0.0

	if open_menu == "pad" and game.world.pads.size() > 0:
		game.open_pad_menu(game.world.pads[0])
	elif open_menu == "camp":
		game.open_camp_menu()
	elif open_menu == "merchant":
		game.open_merchant_menu()
	elif open_menu == "marks":
		game.open_merchant_marks()
	elif open_menu == "trades":
		game.open_merchant_trades()
	elif open_menu == "rowan":
		game.open_rowan_menu()
	elif open_menu == "gift":
		game.open_gift_menu()
	if menu_index >= 0 and game.menu != null:
		game.menu["index"] = clampi(menu_index, 0, int(game.menu["options"].size()) - 1)
	if salvage_on_boot and not game.world.pads.is_empty():
		# Capture the slot coming back: place, then salvage what was just placed.
		var salvage_pad = game.world.pads[0]
		game.open_pad_menu(salvage_pad)
		if game.menu != null:
			game.execute_menu_option(game.menu["options"].size() - 1)
	elif placing_on_boot and game.begin_placement():
		# Stand on the marked spot so the brighter marker shows in the capture.
		if game.placement_spot != null:
			game.dog.x = game.placement_spot.x
			game.dog.y = game.placement_spot.y
			game.update_placement()
	for key in mark_specs.keys():
		if FangMarks.has(String(key)):
			game.marks[String(key)] = clampi(int(mark_specs[key]), 1,
				maxi(1, FangMarks.max_stacks(String(key))))
	if buy_mark_on_boot:
		game.ensure_merchant_offers()
		if not game.merchant_offers.is_empty():
			game.buy_mark(String(game.merchant_offers[0]))
	if widow_gift_on_boot:
		game.capture_checkpoint()
		game.claim_widow_signature()
	if hold_gather_on_boot:
		for node in game.world.nodes:
			if node.type == "wood" and node.x == 112.0 and node.y == 214.0:
				game.dog.x = node.x
				game.dog.y = node.y + 14.0
				break
		Input.action_press("interact")
	if drop_demo_on_boot:
		# Sixty rolls at the real 12% wood chance; the loop stops at the first.
		var got_wood := false
		for _i in range(60):
			Enemies.kill(game, Enemies.create(game, "crawler", 0, 282.0, 148.0))
			for p in game.pickups:
				if String(p["kind"]) == "wood":
					got_wood = true
					break
			if got_wood:
				break
	if start_paused:
		game.paused = true

	if eat_berry_on_boot:
		# A wounded dog with a berry in hand, so the instant share's `+N` lands
		# on screen instead of being refused at full health.
		game.dog.hp = 50.0
		game.resources["berries"] = maxi(1, int(game.resources["berries"]))
		game.dog.eat_berry(game)

	if intermission_on_boot and game.waveRunner != null:
		# Wave 1 is over before it began: the runner's own update opens the
		# intermission, so the capture shows the real state and not a fake one.
		var wr = game.waveRunner
		wr.start_wave(game)
		wr.queue.clear()
		game.enemies.clear()
		wr.state = "waiting"
		wr.timer = 0.0

	if force_tutorial and game.tutorial == null:
		game.tutorial = Tutorial.new()



## The free build spot nearest the campfire, used by the debug flags so a
## capture frames the placements instead of putting them at the screen edge.
func _next_free_spot(game):
	var best = null
	var best_d := INF
	for spot in game.world.build_spots:
		if not game.spot_is_clear(spot):
			continue
		var d: float = Util.dist(spot.x, spot.y, WorldLayout.CAMPFIRE.x, WorldLayout.CAMPFIRE.y)
		if d < best_d:
			best_d = d
			best = spot
	return best
