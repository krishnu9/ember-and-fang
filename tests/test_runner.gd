extends Node
## Headless parity smoke tests for the Godot port.
##
##   Godot --headless --path . res://tests/test_runner.tscn
##
## Exits non-zero if any check fails, so it can gate a merge in CI.

var checks: int = 0
var failures: int = 0

var _saved_best: int = 0
var _saved_tutorial: bool = false
var _had_save: bool = false


func _ready() -> void:
	print("== Ember & Fang Godot parity tests ==")
	# No test may write a real run save; the long-run test advances days.
	SaveGame.suspended = true
	# The save test writes a real ConfigFile. Snapshot it first so running the
	# suite never changes the player's best night.
	_saved_best = SaveGame.best
	_saved_tutorial = SaveGame.tutorial_done
	_had_save = FileAccess.file_exists(SaveGame.PATH)
	_test_art()
	_test_dog_animation()
	_test_sprite_library_registry()
	_test_sprite_library_validation()
	_test_sprite_library_seam()
	_test_world_renderer_order()
	_test_world_renderer_id()
	_test_world_renderer_buffer()
	_test_world_renderer_anchor()
	_test_world_renderer_bar()
	_test_world_renderer_pass()
	_test_balance()
	_test_content_save()
	_test_rowan()
	_test_campaign()
	_test_content()
	_test_playthrough()
	_test_feedback_fixes()
	_test_world()
	_test_font_and_rng()
	_test_movement_and_gather()
	_test_interaction_rules()
	_test_hold_gather()
	_test_berry_heal()
	_test_waves()
	_test_lantern()
	_test_quiet_messages()
	_test_merchant_detail()
	_test_battle_drops()
	_test_placement()
	_test_visual_pass()
	_test_tutorial()
	_test_menus()
	_test_combat()
	_test_waves_and_flow()
	_test_difficulty_scaling()
	_test_widow_phases()
	_test_slot_budget()
	_test_economy()
	# Earlier input tests press and release within one frame, which leaves
	# `is_action_just_pressed` true until the next; the camp tests read input.
	# (Twice: the first signal still belongs to the frame the suite started in.)
	await get_tree().process_frame
	await get_tree().process_frame
	_test_cycle_loop()
	_test_save_v3()
	_test_save_v5()
	_test_merchant_flow()
	_test_fang_marks()
	_test_hook_primitives()
	_test_fang_marks_bite()
	_test_fang_marks_dash()
	_test_fang_marks_survival()
	_test_widow_marks()
	_test_abilities_and_status()
	_test_save_and_particles()
	_test_collision()
	_test_visual_helpers()
	await _test_long_run()
	_restore_save()
	SaveGame.suspended = false
	print("")
	print("%d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)


func _restore_save() -> void:
	SaveGame.best = _saved_best
	SaveGame.tutorial_done = _saved_tutorial
	if _had_save:
		var cfg := ConfigFile.new()
		if cfg.load(SaveGame.PATH) == OK:
			cfg.set_value("progress", "best", _saved_best)
			cfg.set_value("progress", "tutorial_done", _saved_tutorial)
			cfg.save(SaveGame.PATH)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.PATH))


func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FAIL: ", label)


func _test_dog_animation() -> void:
	print("- dog animation")
	load("res://tests/unit/dog_animation_test.gd").run(check)


func _test_art() -> void:
	print("- art")
	check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 960,
		"viewport width 960")
	check(int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 540,
		"viewport height 540")
	# Art agents may still be rewriting sprites, so guard every texture before
	# reading its size: a missing/pending import should fail a check, not crash.
	var dog: Texture2D = ArtLibrary.dog_idle
	check(dog != null, "dog idle texture")
	check(dog != null and dog.get_size() == Vector2(40, 48), "dog is 40x48")
	# Every dog sequence is required as a set. The count catches a `_seq` that
	# stopped at a gap; the palette scan catches a stray danger colour.
	for state in ArtLibrary.DOG_FRAME_COUNTS:
		var frames: Array = ArtLibrary.dog_frames(state)
		var count: int = ArtLibrary.DOG_FRAME_COUNTS[state]
		check(frames.size() == count, "dog %s has %d frames" % [state, count])
		var sized := true
		for f in frames:
			if f == null or f.get_size() != Vector2(40, 48):
				sized = false
		check(sized, "dog %s frames are 40x48" % state)
		var bad := _dog_palette_failures(frames)
		check(bad.is_empty(), "dog %s uses only the dog palette%s" % [
			state, "" if bad.is_empty() else ": " + bad[0]])
	check(_dog_last_column_is_ink(ArtLibrary.dog_frames("attack")),
		"dog attack closes its right edge in ink")
	var rabbit: Texture2D = ArtLibrary.rabbit
	check(rabbit != null and rabbit.get_size() == Vector2(18, 16), "rabbit is 18x16")
	check(ArtLibrary.spiders.has("boss"), "boss spider palette")
	var crawler: Texture2D = ArtLibrary.spider("crawler", 0)
	check(crawler != null and crawler.get_size() == Vector2(24, 20), "crawler is 24x20")
	var boss: Texture2D = ArtLibrary.spider("boss", 0)
	check(boss != null and boss.get_size() == Vector2(48, 40), "boss is 48x40")
	var arrow: Array = ArtLibrary.tower_frames("arrow", 1)
	check(arrow.size() == 2, "arrow tower has 2 frames")
	check(arrow.size() > 0 and arrow[0] != null and arrow[0].get_size() == Vector2(128, 192),
		"arrow tower is 128x192")
	var bramble: Array = ArtLibrary.tower_frames("bramble", 1)
	check(bramble.size() > 0 and bramble[0] != null and bramble[0].get_size() == Vector2(128, 128),
		"bramble tower is 128x128")
	var brazier: Array = ArtLibrary.tower_frames("brazier", 1)
	check(brazier.size() > 0 and brazier[0] != null and brazier[0].get_size() == Vector2(128, 176),
		"brazier tower is 128x176")

	# Upgraded towers and tents must change silhouette, not just scale.
	for type in ["arrow", "bramble", "brazier"]:
		var tiers: Array = []
		for level in [1, 2, 3]:
			var frames: Array = ArtLibrary.tower_frames(type, level)
			check(frames.size() > 0, "%s tower level %d has frames" % [type, level])
			tiers.append(frames[0] if frames.size() > 0 else null)
		check(_distinct(tiers), "%s tower levels look different" % type)

	var tents: Array = []
	for level in [0, 1, 2]:
		var baked: Array = ArtLibrary.art.bake_tent_frames(level)
		check(baked.size() == 3, "tent level %d bakes 3 frames" % level)
		tents.append(baked[0] if baked.size() > 0 else null)
	check(_distinct(tents), "tent tiers look different")

	var rowan_idle := ArtLibrary.rowan_frames("idle")
	check(rowan_idle.size() == 2, "rowan has 2 idle frames")
	check(rowan_idle.size() > 0 and rowan_idle[0] != null
		and rowan_idle[0].get_size() == Vector2(48, 56), "rowan is 48x56")
	check(ArtLibrary.rowan_frames("walk").size() == 4, "rowan has 4 walk frames")
	check(ArtLibrary.rowan_frames("work").size() == 2, "rowan has 2 work frames")
	check(ArtLibrary.rowan_frames("asleep").size() == 1, "rowan has an asleep frame")
	check(ArtLibrary.rowan_frames("carry").size() == 2, "rowan has 2 carry frames")
	check(ArtLibrary.ROWAN_ANCHOR == Vector2(24, 52), "rowan ground anchor")

	check(ArtLibrary.icons.size() == 16, "16 icons baked")
	check(ArtLibrary.icons.has("moon"), "moon icon")


func _test_sprite_library_registry() -> void:
	print("- sprite library registry")
	load("res://tests/unit/sprite_library_registry_test.gd").run(check)


func _test_sprite_library_validation() -> void:
	print("- sprite library validation")
	load("res://tests/unit/sprite_library_validation_test.gd").run(check)


func _test_sprite_library_seam() -> void:
	print("- sprite library seam")
	load("res://tests/integration/sprite_library_seam_test.gd").run(check)


func _test_world_renderer_order() -> void:
	print("- world renderer depth order")
	load("res://tests/unit/world_renderer_order_test.gd").run(check)


func _test_world_renderer_id() -> void:
	print("- world renderer ids")
	load("res://tests/unit/world_renderer_id_test.gd").run(check)


func _test_world_renderer_buffer() -> void:
	print("- world renderer buffer")
	load("res://tests/unit/world_renderer_buffer_test.gd").run(check)


func _test_world_renderer_anchor() -> void:
	print("- world renderer anchors")
	load("res://tests/unit/world_renderer_anchor_test.gd").run(check)


func _test_world_renderer_bar() -> void:
	print("- world renderer health bars")
	load("res://tests/unit/world_renderer_bar_test.gd").run(check)


func _test_world_renderer_pass() -> void:
	print("- world renderer three passes")
	load("res://tests/integration/world_renderer_pass_test.gd").run(check)


## True when every texture in the list has different pixels (or is missing).
func _distinct(textures: Array) -> bool:
	var seen: Dictionary = {}
	for tex in textures:
		if tex == null:
			return false
		var key := hash((tex as Texture2D).get_image().get_data())
		if seen.has(key):
			return false
		seen[key] = true
	return true


## The 12 dog hues. Red, eye and the other danger colours are deliberately
## absent: art bible Section 4 forbids red on anything static.
const DOG_COLOURS := [
	"ink", "cream", "cream2", "cream3", "ember", "gold", "gold2",
	"brown1", "brown2", "brown3", "blue1", "blue2",
]


## Returns one failure string per dog frame that uses a colour outside the dog
## palette. Empty means every opaque pixel is legal. Reads the raw RGBA bytes:
## a per-pixel `get_pixel` loop over 34 frames is too slow for the suite.
func _dog_palette_failures(frames: Array) -> Array[String]:
	var allowed: Dictionary = {}
	for colour in DOG_COLOURS:
		var c: Color = Palette.C[colour]
		allowed[(c.r8 << 24) | (c.g8 << 16) | (c.b8 << 8) | 255] = true
	var failures: Array[String] = []
	for i in range(frames.size()):
		var tex: Texture2D = frames[i]
		if tex == null:
			continue
		var img: Image = tex.get_image().duplicate()
		img.convert(Image.FORMAT_RGBA8)
		var data := img.get_data()
		var j := 0
		while j + 3 < data.size():
			if data[j + 3] > 0:
				var key := (data[j] << 24) | (data[j + 1] << 16) | (data[j + 2] << 8) | data[j + 3]
				if not allowed.has(key):
					failures.append("frame %d (%d,%d) #%02x%02x%02x" % [
						i, (j / 4) % img.get_width(), (j / 4) / img.get_width(),
						data[j], data[j + 1], data[j + 2]])
					return failures
			j += 4
	return failures


## True when the last column of every frame holds only ink or nothing. A blade
## that reaches the cell edge must still carry its 1px outline.
func _dog_last_column_is_ink(frames: Array) -> bool:
	var ink: int = Palette.C["ink"].to_rgba32()
	for tex in frames:
		if tex == null:
			return false
		var img: Image = (tex as Texture2D).get_image().duplicate()
		img.convert(Image.FORMAT_RGBA8)
		for y in range(img.get_height()):
			var c := img.get_pixel(img.get_width() - 1, y)
			if c.a > 0.0 and c.to_rgba32() != ink:
				return false
	return true


func _test_balance() -> void:
	print("- balance harness")
	var balance := load("res://tests/balance_sim_test.gd")
	balance.run(check)


func _test_content_save() -> void:
	print("- content data and save")
	load("res://tests/integration/content_save_test.gd").run(check)


func _test_rowan() -> void:
	print("- sir rowan")
	load("res://tests/unit/rowan_orders_test.gd").run(check)


func _test_campaign() -> void:
	print("- campaign arc")
	load("res://tests/unit/campaign_arc_test.gd").run(check)


func _test_content() -> void:
	print("- content expansion")
	load("res://tests/unit/content_schema_test.gd").run(check)


func _test_playthrough() -> void:
	print("- feature playthrough")
	load("res://tests/integration/playthrough_test.gd").run(check)


func _test_feedback_fixes() -> void:
	print("- playtest fixes")
	load("res://tests/unit/feedback_fixes_test.gd").run(check)


func _test_visual_pass() -> void:
	print("- visual pass")
	load("res://tests/unit/visual_pass_test.gd").run(check)


func _test_placement() -> void:
	print("- placement")
	load("res://tests/unit/placement_test.gd").run(check)


func _test_world() -> void:
	print("- world")
	var w := GameWorld.create(11)
	check(w.bg.get_size() == Vector2(960, 540), "world bg 960x540")
	check(w.nodes.size() == 20, "20 resource nodes")
	check(w.pads.is_empty(), "pads start empty")
	check(not w.build_spots.is_empty(), "buildable ground is generated")
	check(_spots_clear_of_camp(w.build_spots, w.nodes), "build spots clear the camp and nodes")
	check(w.critters.size() == 3, "3 critters")
	check(w.colliders.size() == 18, "18 colliders")
	check(w.lanes.size() == 4, "4 lanes")
	check(w.gates.size() == 4, "4 gates")
	check(w.tent.hp == 130.0, "tent hp 130")
	var wood = w.nodes[0]
	check(wood.type == "wood" and wood.charges == 3, "wood node 3 charges")


## Every generated spot must keep the placement rules: 14-42 px from a lane and
## clear of the tent, fire, dog spawn and every resource node.
func _spots_clear_of_camp(spots: Array, nodes: Array) -> bool:
	for p in spots:
		var lane_d: float = WorldLayout._distance_to_lanes(p)
		if lane_d < WorldLayout.BUILD_LANE_MIN or lane_d > WorldLayout.BUILD_LANE_MAX:
			return false
		if p.distance_to(Vector2(WorldLayout.TENT_X, WorldLayout.TENT_Y)) < WorldLayout.BUILD_TENT_CLEAR:
			return false
		if p.distance_to(WorldLayout.CAMPFIRE) < WorldLayout.BUILD_FIRE_CLEAR:
			return false
		if p.distance_to(WorldLayout.SPAWN_DOG) < WorldLayout.BUILD_SPAWN_CLEAR:
			return false
		for node in nodes:
			if p.distance_to(Vector2(node.x, node.y)) < float(node.r) + WorldLayout.BUILD_NODE_CLEAR:
				return false
	return true


func _test_font_and_rng() -> void:
	print("- font and rng")
	check(BitmapFont.text_width("ABC") == 17, "font width ABC")
	check(BitmapFont.text_width("AB\nCD") == 11, "font multiline width")
	check(BitmapFont.normalize("a—b") == "A-B", "font unicode mapping")
	var rng := Rng32.new(11)
	var a := rng.next_float()
	var b := rng.next_float()
	var c := rng.next_float()
	check(absf(a - 0.511587048648) < 1e-9, "mulberry32 value 1")
	check(absf(b - 0.529946408235) < 1e-9, "mulberry32 value 2")
	check(absf(c - 0.608118564123) < 1e-9, "mulberry32 value 3")


func _test_movement_and_gather() -> void:
	print("- movement and gathering")
	var game := Game.new()
	check(game.phase == "title", "starts on title")
	game.start_run()
	check(game.phase == "day" and game.day == 1, "start_run begins day 1")
	check(game.resources["wood"] == 6, "starting wood")
	check(game.world.pads.is_empty(), "run starts with no pads")
	check(not game.world.build_spots.is_empty(), "run has buildable ground")

	var x0: float = game.dog.x
	Input.action_press("move_right")
	for _i in range(30):
		game.update(1.0 / 60.0)
	Input.action_release("move_right")
	check(game.dog.x > x0 + 20.0, "dog moves right")

	var node = game.world.nodes[0]
	game.dog.x = node.x
	game.dog.y = node.y - 4.0
	var wood_before: int = game.resources["wood"]
	Input.action_press("interact")
	for _i in range(80):
		game.update(1.0 / 60.0)
	Input.action_release("interact")
	check(node.charges < node.maxCharges, "wood node consumed a charge")
	check(game.resources["wood"] > wood_before, "harvesting granted wood")
	check(game.stats["gathered"] > 0, "gather stat tracked")


func _test_interaction_rules() -> void:
	print("- day/night interaction rules")
	load("res://tests/unit/interaction_rules_test.gd").run(check)


func _test_hold_gather() -> void:
	print("- hold to gather")
	load("res://tests/unit/hold_gather_test.gd").run(check)


func _test_berry_heal() -> void:
	print("- berry heal")
	load("res://tests/unit/berry_heal_test.gd").run(check)


func _test_waves() -> void:
	print("- waves")
	load("res://tests/unit/waves_test.gd").run(check)


func _test_night_theme() -> void:
	var calm: AudioStreamOggVorbis = load(Audio.THEME_CALM)
	var attack: AudioStreamOggVorbis = load(Audio.THEME_ATTACK)
	check(is_equal_approx(calm.get_length(), attack.get_length()), "night theme layers are the same length")
	check(calm.loop and attack.loop, "night theme layers loop")
	Audio.set_theme(true)
	Audio._update_theme(Audio.THEME_FADE)
	check(Audio._theme.playing and is_equal_approx(Audio._theme_level, 1.0), "night theme plays")
	check(Audio._attack_level == 0.0, "night theme starts calm")
	Audio.set_threat(true)
	Audio._update_theme(Audio.ATTACK_RISE)
	check(is_equal_approx(Audio._attack_level, 1.0), "a threat brings the attack layer in")
	Audio.set_threat(false)
	Audio._update_theme(Audio.ATTACK_HOLD * 0.5)
	check(is_equal_approx(Audio._attack_level, 1.0), "the attack layer holds after a threat")
	Audio._update_theme(Audio.ATTACK_HOLD)
	Audio._update_theme(Audio.ATTACK_FALL)
	check(Audio._attack_level == 0.0, "the attack layer leaves again")
	Audio.set_theme(false)
	Audio._update_theme(Audio.THEME_FADE)
	check(not Audio._theme.playing and not Audio._music.stream_paused, "the pad returns after the night")


func _test_lantern() -> void:
	print("- lantern")
	load("res://tests/unit/lantern_test.gd").run(check)


func _test_quiet_messages() -> void:
	print("- quiet messages")
	load("res://tests/unit/quiet_messages_test.gd").run(check)


func _test_merchant_detail() -> void:
	print("- merchant detail")
	load("res://tests/unit/merchant_detail_test.gd").run(check)


func _test_battle_drops() -> void:
	print("- battle drops")
	load("res://tests/unit/battle_drops_test.gd").run(check)


func _test_tutorial() -> void:
	print("- tutorial")
	SaveGame.tutorial_done = false
	var game := Game.new()
	game.start_run()
	check(game.tutorial != null, "first run starts the tutorial")
	check(game.tutorial.index == 0, "tutorial starts at gather")
	check(game.tutorial.target(game).is_finite(), "gather beat points at a node")
	check(game.tutorial.hint() == "TAP OR HOLD E AT A TREE, ROCK OR BUSH", "gather hint")

	game.hints["gathered"] = true
	game.update(1.0 / 60.0)
	check(game.tutorial.index == 1, "gathering advances the tutorial")

	var build_pad := GameWorld.Pad.new(WorldLayout.PADS[0].x, WorldLayout.PADS[0].y)
	game.world.pads.append(build_pad)
	Towers.create(game, "bramble", build_pad)
	game.update(1.0 / 60.0)
	check(game.tutorial.index == 2, "building advances the tutorial")

	game.begin_dusk()
	game.begin_night()
	game.update(1.0 / 60.0)
	check(game.tutorial.index == 3, "nightfall advances the tutorial")

	game.hints["bit"] = true
	game.update(1.0 / 60.0)
	check(game.tutorial == null, "first bite ends the tutorial")
	check(SaveGame.tutorial_done, "completion is saved")

	var again := Game.new()
	again.start_run()
	check(again.tutorial == null, "tutorial does not repeat")

	SaveGame.tutorial_done = false
	var skip := Game.new()
	skip.start_run()
	skip.paused = true
	Input.action_press("skip_tutorial")
	skip.update(1.0 / 60.0)
	Input.action_release("skip_tutorial")
	check(skip.tutorial == null, "pause menu skips the tutorial")
	check(SaveGame.tutorial_done, "skip is saved")
	SaveGame.tutorial_done = false


func _test_menus() -> void:
	print("- menus and towers")
	var game := Game.new()
	game.start_run()
	game.resources = {"wood": 200, "stone": 200, "berries": 5, "herbs": 200}
	var spot: Vector2 = game.world.build_spots[0]
	game.dog.x = spot.x
	game.dog.y = spot.y
	check(game.begin_placement(), "placement mode starts")
	game.update_placement()
	check(game.placement_spot == spot, "the spot under the dog is selected")
	game.open_placement_menu()
	check(game.menu != null, "placement menu opened")
	check(game.menu["options"].size() == 4, "4 build options")

	game.execute_menu_option(0)
	check(game.world.pads.size() == 1 and game.world.pads[0].tower != null, "arrow tower built")
	var pad = game.world.pads[0]
	check(pad.tower.type == "arrow" and pad.tower.level == 1, "tower starts level 1")
	check(game.stats["towersBuilt"] == 1, "build stat tracked")
	check(game.menu == null and not game.placing, "menu closes and placement ends")

	var wood_after_build: int = game.resources["wood"]
	game.open_pad_menu(pad)
	check(game.menu["options"].size() == 2, "upgrade + salvage options")
	game.execute_menu_option(0)
	check(pad.tower.level == 2, "tower upgraded to level 2")
	check(pad.tower.hp == 105.0, "upgrade fully repairs")
	check(game.resources["wood"] < wood_after_build, "upgrade costs wood")

	game.open_pad_menu(pad)
	var refund_wood: int = game.resources["wood"]
	game.execute_menu_option(1)
	check(pad.tower == null, "tower salvaged")
	check(game.world.pads.is_empty(), "salvage removes the pad")
	check(game.resources["wood"] > refund_wood, "salvage refunds materials")

	# The menu closures must capture the right tower type inside the loop.
	for row in [{"i": 1, "type": "bramble"}, {"i": 2, "type": "brazier"}]:
		game.begin_placement()
		game.update_placement()
		game.open_placement_menu()
		game.execute_menu_option(int(row["i"]))
		var built = game.world.pads[0].tower if not game.world.pads.is_empty() else null
		check(built != null and built.type == String(row["type"]),
			"%s built from option %d" % [row["type"], int(row["i"])])
		game.open_pad_menu(game.world.pads[0])
		game.execute_menu_option(1)
		check(game.world.pads.is_empty(), "%s salvaged" % row["type"])

	game.open_camp_menu()
	check(game.menu != null and game.menu["options"].size() == 5, "camp options")
	game.execute_menu_option(0)
	check(game.upgrades["tent"] == 1, "tent reinforced")
	check(game.world.tent.maxHp == 170.0, "tent max hp +40")

	game.menu = null
	game.open_camp_menu()
	game.execute_menu_option(1)
	check(game.upgrades["weapon"] == 1, "weapon sharpened")
	game.menu = null


func _test_combat() -> void:
	print("- combat")
	var game := Game.new()
	game.start_run()
	game.mouse["inside"] = false
	game.dog.facing = 1
	game.dog.aim = 0.0

	var e := Enemies.create(game, "crawler", 0, game.dog.x + 10.0, game.dog.y)
	game.enemies.append(e)
	var hp0: float = e.hp
	game.dog.try_bite(game)
	check(e.hp < hp0, "bite damages enemy")
	check(e.knockX != 0.0 or e.knockY != 0.0, "bite applies knockback")

	var kills0: int = game.stats["kills"]
	Enemies.damage(game, e, 999.0, {"silent": true})
	check(e.dead, "lethal damage kills")
	check(game.stats["kills"] == kills0 + 1, "kill stat tracked")
	Enemies.update(game, 1.0 / 60.0)
	check(not game.enemies.has(e), "dead enemies are culled")

	# Tower firing.
	var pad = GameWorld.Pad.new(WorldLayout.PADS[2].x, WorldLayout.PADS[2].y)
	game.world.pads.append(pad)
	Towers.create(game, "arrow", pad)
	var target := Enemies.create(game, "crawler", 0, pad.x, pad.y - 10.0)
	game.enemies.append(target)
	var target_hp: float = target.hp
	Towers.update(game, 0.3)
	check(game.projectiles.size() > 0, "arrow tower fired")
	for _i in range(40):
		Towers.update_projectiles(game, 0.02)
		if target.hp < target_hp:
			break
	check(target.hp < target_hp, "projectile hit the target")

	# Bramble slows.
	var pad2 = GameWorld.Pad.new(WorldLayout.PADS[3].x, WorldLayout.PADS[3].y)
	game.world.pads.append(pad2)
	Towers.create(game, "bramble", pad2)
	var slowed := Enemies.create(game, "crawler", 0, pad2.x + 5.0, pad2.y)
	game.enemies.append(slowed)
	Towers.update(game, 0.5)
	check(slowed.slowTimer > 0.0, "bramble applies slow")
	check(slowed.hp < slowed.maxHp, "bramble deals damage")

	# Enemy scaling.
	var day3 := Game.new()
	day3.start_run()
	day3.day = 3
	var scaled := Enemies.create(day3, "crawler", 0, 100, 100)
	check(absf(scaled.hp - 30.0 * pow(1.16, 2.0)) < 0.01, "enemy hp scales with night")


func _test_waves_and_flow() -> void:
	print("- waves and day flow")
	var game := Game.new()
	game.start_run()
	game.phase = "night"
	game.waveRunner = WaveRunner.new(1)
	var wr: WaveRunner = game.waveRunner
	check(wr.total_waves() == 3, "3 waves per night")
	wr.update(game, 4.0)
	check(wr.state == "spawning", "first wave starts")
	check(wr.queue.size() == 4, "night 1 wave 1 has 4 crawlers")
	wr.update(game, 1.0)
	check(game.enemies.size() == 1, "wave spawns enemies")

	game.enemies.clear()
	wr.queue.clear()
	wr.state = "waiting"
	wr.timer = 0.0
	wr.waveIndex = wr.waves.size()
	wr.update(game, 0.1)
	check(wr.done, "wave runner finishes")
	check(game.phase == "dawn", "night cleared moves to dawn")
	check(game.resources["wood"] >= 8 + 2, "sunrise salvage paid")

	game.phaseTime = 0.0
	game.update(1.0 / 60.0)
	check(game.day == 2 and game.phase == "day", "dawn advances to day 2")
	var all_full := true
	for node in game.world.nodes:
		if node.charges != node.maxCharges:
			all_full = false
	check(all_full, "resources regrow each day")

	# Cycle rollover at day 5: the same camp continues, harder.
	game.day = 5
	game.phase = "night"
	game.night_cleared()
	check(game.victoryPending and game.cycle_pending, "day 5 sets the cycle pending")
	game.phaseTime = 0.0
	game.update(1.0 / 60.0)
	check(game.phase == "day", "dawn after day 5 starts a new cycle")
	check(game.cycle == 2 and game.day == 1, "the new cycle resets to day 1")
	check(not game.checkpoint.is_empty(), "the new cycle is checkpointed")
	check(SaveGame.best >= 5, "cycle clear records best night")

	# Defeat before any checkpoint exists is a game over.
	var doomed := Game.new()
	doomed.start_run()
	doomed.phase = "day"
	doomed.damage_tent(999.0)
	check(doomed.phase == "gameover", "tent destruction is game over")

	# Dusk -> night transition.
	var dusk := Game.new()
	dusk.start_run()
	dusk.begin_dusk()
	check(dusk.phase == "dusk", "dusk begins")
	dusk.phaseTime = 0.0
	dusk.update(1.0 / 60.0)
	check(dusk.phase == "night", "dusk turns into night")
	check(dusk.waveRunner != null, "night creates a wave runner")


func _test_difficulty_scaling() -> void:
	print("- difficulty scaling")
	load("res://tests/unit/difficulty_scaling_test.gd").run(check)


func _test_widow_phases() -> void:
	print("- widow phases")
	load("res://tests/unit/widow_phases_test.gd").run(check)


func _test_slot_budget() -> void:
	print("- build slots")
	load("res://tests/unit/slot_budget_test.gd").run(check)


func _test_economy() -> void:
	print("- economy")
	load("res://tests/unit/economy_test.gd").run(check)


func _test_cycle_loop() -> void:
	print("- cycle loop")
	load("res://tests/unit/cycle_loop_test.gd").run(check)
	load("res://tests/unit/endless_save_test.gd").run(check)
	load("res://tests/unit/endless_generator_test.gd").run(check)
	load("res://tests/unit/endless_run_test.gd").run(check)
	load("res://tests/unit/endless_camp_test.gd").run(check)


func _test_save_v3() -> void:
	print("- save v3")
	load("res://tests/unit/save_v3_migration_test.gd").run(check)


func _test_fang_marks() -> void:
	print("- fang marks")
	load("res://tests/unit/fang_marks_test.gd").run(check)


func _test_save_v5() -> void:
	print("- save v5")
	load("res://tests/unit/save_v5_migration_test.gd").run(check)


func _test_merchant_flow() -> void:
	print("- merchant flow")
	load("res://tests/unit/merchant_flow_test.gd").run(check)


func _test_hook_primitives() -> void:
	print("- hook primitives")
	load("res://tests/unit/hook_primitives_test.gd").run(check)


func _test_fang_marks_bite() -> void:
	print("- fang marks: bite")
	load("res://tests/unit/fang_marks_bite_test.gd").run(check)


func _test_fang_marks_dash() -> void:
	print("- fang marks: dash")
	load("res://tests/unit/fang_marks_dash_test.gd").run(check)


func _test_fang_marks_survival() -> void:
	print("- fang marks: survival")
	load("res://tests/unit/fang_marks_survival_test.gd").run(check)


func _test_widow_marks() -> void:
	print("- widow signatures")
	load("res://tests/unit/widow_marks_test.gd").run(check)


func _test_abilities_and_status() -> void:
	print("- abilities and status")
	var game := Game.new()
	game.start_run()
	game.phase = "night"
	game.mouse["inside"] = false
	game.dog.facing = 1

	# Bark stuns and knocks back.
	var e := Enemies.create(game, "crawler", 0, game.dog.x + 20.0, game.dog.y)
	game.enemies.append(e)
	game.dog.try_bark(game)
	check(game.dog.barkCd == 10.5, "bark cooldown")
	check(e.stun > 0.0, "bark stuns")
	check(e.hp < e.maxHp, "bark damages")

	# Berry heal.
	game.dog.hp = 50.0
	game.resources["berries"] = 2
	game.dog.healCd = 0.0
	game.dog.eat_berry(game)
	check(game.resources["berries"] == 1, "berry consumed")
	check(game.dog.hp == 60.0, "berry pays half its pool at once")
	check(absf(game.dog.heal_remaining - 10.0) < 0.001, "berry owes the other half")

	# Dash grants invulnerability and a cooldown.
	game.dog.try_dash(game, Vector2.RIGHT)
	check(game.dog.dashCd == 3.4, "dash cooldown")
	check(game.dog.invuln >= 0.38, "dash grants i-frames")
	check(game.stats["dashes"] == 1, "dash stat tracked")
	game.dog.dashHits.clear()
	var hp_before: float = e.hp
	game.dog.x = e.x - 5.0
	game.dog.y = e.y
	game.dog.update(game, 1.0 / 60.0)
	check(e.hp < hp_before, "dash damages enemies it passes through")

	# Boss summons its brood.
	game.enemies.clear()
	var boss := Enemies.create(game, "boss", 0, game.dog.x + 4.0, game.dog.y)
	boss.spawnGrace = 0.0
	boss.specialCd = 0.0
	boss.attackCd = 999.0
	game.enemies.append(boss)
	var before: int = game.enemies.size()
	Enemies.update(game, 1.0 / 60.0)
	check(game.enemies.size() >= before + 2, "boss summons brood")

	# Knock out and limp back to the fire.
	var g2 := Game.new()
	g2.start_run()
	g2.dog.invuln = 0.0
	g2.dog.hurt(g2, 999.0)
	check(g2.dog.ko > 0.0, "dog is knocked out")
	check(not g2.dog.alive, "knocked out dog is not alive")
	g2.dog.ko = 0.01
	g2.update(1.0 / 60.0)
	check(g2.dog.alive, "dog revives after KO timer")
	check(g2.dog.hp > 0.0, "revived dog has health")
	check(g2.dog.x == g2.world.tent.x + 12.0, "revives beside the tent")


func _test_save_and_particles() -> void:
	print("- save and particles")
	SaveGame.save_best(4)
	check(SaveGame.best >= 4, "best night stored")
	var cfg := ConfigFile.new()
	check(cfg.load(SaveGame.PATH) == OK, "save file readable")
	check(int(cfg.get_value("progress", "best", 0)) >= 4, "best night persisted")

	var game := Game.new()
	game.start_run()
	Particles.spawn_particles(game, 100, 100, 5, {"life": 0.2, "lifeVar": 0.0})
	check(game.particles.size() == 5, "particles spawned")
	Particles.update(game, 0.1)
	check(game.particles.size() == 5, "particles still alive")
	Particles.update(game, 0.2)
	check(game.particles.size() == 0, "particles expire")

	Particles.spawn_text(game, "HI", 100, 100, Palette.C["cream"], {"life": 0.2})
	Particles.update(game, 0.3)
	check(game.floaters.size() == 0, "floaters expire")

	game.resources["berries"] = 0
	game.pickups.append({"kind": "berry", "x": game.dog.x, "y": game.dog.y, "life": 5.0})
	game.update_pickups(1.0 / 60.0)
	check(game.resources["berries"] == 1, "pickup collected")
	check(game.pickups.size() == 0, "pickup removed")


func _test_collision() -> void:
	print("- collision")
	var dog := Dog.new(100, 50)
	var colliders := [{"kind": "rect", "x": 110.0, "y": 40.0, "w": 20.0, "h": 20.0}]
	Util.move_circle(dog, 10.0, 0.0, colliders, WorldLayout.BOUNDS)
	check(dog.x == 100.0, "rect blocks horizontal movement")
	Util.move_circle(dog, 0.0, -20.0, [], WorldLayout.BOUNDS)
	check(dog.y == 31.5, "bounds clamp movement")
	check(Util.circle_rect(105, 50, 5, 110, 40, 20, 20) == false, "circle_rect no overlap")
	check(Util.circle_rect(112, 50, 5, 110, 40, 20, 20) == true, "circle_rect overlaps")


func _test_long_run() -> void:
	print("- long run")
	# Tests share one engine frame; make sure a just-pressed interact from an
	# earlier test cannot pop a menu on the first simulated frame.
	for action in ["interact", "bite", "dash", "bark", "eat", "move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	await get_tree().process_frame
	var game := Game.new()
	game.start_run()
	game.input_enabled = false
	game.resources = {"wood": 9999, "stone": 9999, "berries": 99, "herbs": 9999}
	var types := ["arrow", "bramble", "brazier"]
	# Free placement leaves the world without pads; stand the defenses on the
	# legacy anchors so the long simulation has towers to fight with.
	for p in WorldLayout.PADS:
		game.world.pads.append(GameWorld.Pad.new(p.x, p.y))
	for i in range(game.world.pads.size()):
		Towers.create(game, types[i % 3], game.world.pads[i])
	game.dog.maxHp = 2000.0
	game.dog.hp = 2000.0
	game.world.tent.maxHp = 5000.0
	game.world.tent.hp = 5000.0
	game.phaseTime = 0.5

	var stable := true
	var saw_night := false
	var saw_dawn := false
	for i in range(9000):
		game.update(1.0 / 60.0)
		if game.phase == "night":
			saw_night = true
		if game.phase == "dawn":
			saw_dawn = true
		if i % 600 == 0:
			if not is_finite(game.dog.x) or not is_finite(game.dog.y):
				stable = false
			for e in game.enemies:
				if not is_finite(e.x) or not is_finite(e.y) or not is_finite(e.hp):
					stable = false
			if game.phase == "gameover" or game.phase == "win":
				break
			# Speed up each new day so the test covers multiple cycles.
			if game.phase == "day" and game.phaseTime > 2.0:
				game.phaseTime = 2.0

	check(stable, "simulation state stays finite")
	check(saw_night, "simulation reached night")
	check(saw_dawn, "simulation survived to dawn")
	check(game.day >= 2, "simulation advanced to another day")


func _test_visual_helpers() -> void:
	print("- visual helpers")
	var glow := ArtLibrary.glow()
	check(glow != null and glow.get_size() == Vector2(96, 96), "glow mask baked")
	var vig := ArtLibrary.vignette()
	check(vig != null and vig.get_size() == Vector2(480, 270), "vignette baked")

	var lm := LightMap.new()
	lm.build(0.8, [[240.0, 135.0, 92.0, 0.98]])
	var img: Image = lm._img
	var center: float = img.get_pixel(80, 45).a
	var corner: float = img.get_pixel(2, 2).a
	check(center < corner, "light hole reduces darkness")
	check(absf(corner - 0.8) < 0.02, "mask base darkness")

	var a := ArtLibrary.art.build_world_surface(7)
	var b := ArtLibrary.art.build_world_surface(7)
	check(a.data == b.data, "world bake is deterministic")

	# A scale transform must move and enlarge, not translate (the old helper
	# built Transform2D(rotation, position) and silently shifted the art).
	var ps := PixelSurface.new(8, 8)
	ps.scale(2, 2)
	ps.px(1, 1, 1, 1, Color.WHITE)
	check(ps.data[(2 * 8 + 2) * 4 + 3] > 0, "pixel surface scale moves pixel")
	check(ps.data[(3 * 8 + 3) * 4 + 3] > 0, "pixel surface scale enlarges pixel")
	check(ps.data[(1 * 8 + 1) * 4 + 3] == 0, "pixel surface scale does not translate")

	Audio.sfx("bite")
	Audio.sfx("explode")
	Audio.sfx("cricket")
	check(Audio._sfx_cache.has("bite"), "bite sfx synthesised")
	check(Audio._build_sfx("cricket") != null, "cricket sfx synthesised")
	var bite: AudioStreamWAV = Audio._sfx_cache["bite"]
	var non_silent := false
	for byte in bite.data:
		if byte != 0:
			non_silent = true
			break
	check(non_silent, "sfx buffer is not silent")
	check(Audio._music != null, "ambient music stream built")
	_test_night_theme()
	Audio.set_muted(true)
	check(AudioServer.is_bus_mute(0), "master bus mutes")
	Audio.set_muted(false)
	check(not AudioServer.is_bus_mute(0), "master bus unmutes")
