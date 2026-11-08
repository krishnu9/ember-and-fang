extends RefCounted
## Story 003 self-check: Sir Rowan's four day orders and their rules.


static func run(check: Callable) -> void:
	check.call(GameData.ensure_loaded(), "rowan: orders load")
	check.call(GameData.rowan_orders.size() == 4, "rowan: four orders")

	var game := Game.new()
	game.start_run()
	check.call(game.rowan != null, "rowan: exists at run start")

	# Gather, full value then diminishing returns.
	game.rowan_order = "gather"
	game.rowan_last_order = ""
	game.rowan_streak = 0
	var wood := int(game.resources["wood"])
	game._apply_rowan_order()
	check.call(int(game.resources["wood"]) > wood, "rowan: gather adds wood")
	check.call(int(game.rowan_gain["wood"]) == 2, "rowan: full value on first use")
	game._apply_rowan_order()
	check.call(int(game.rowan_gain["wood"]) == 1, "rowan: repeat declines")
	game._apply_rowan_order()
	game._apply_rowan_order()
	check.call(int(game.rowan_gain["wood"]) == 0, "rowan: fourth repeat gives nothing")

	# Fortify repairs the tent.
	game.rowan_last_order = ""
	game.rowan_streak = 0
	game.world.tent.hp = 10.0
	game.rowan_order = "fortify"
	game._apply_rowan_order()
	check.call(game.world.tent.hp > 10.0, "rowan: fortify repairs the tent")
	check.call(game.world.tent.hp <= game.world.tent.maxHp, "rowan: repair caps at max")

	# Rest raises the dog's effective max HP.
	game.rowan_last_order = ""
	game.rowan_streak = 0
	game.rowan_order = "rest"
	game._apply_rowan_order()
	var base: float = game.dog.maxHp + game.upgrades["armor"] * 18.0
	check.call(game.dog.effective_max_hp(game) > base, "rowan: rest raises max hp")

	# Scout reveals the next night's first wave.
	game.rowan_last_order = ""
	game.rowan_streak = 0
	game.rowan_order = "scout"
	game._apply_rowan_order()
	check.call(game.next_wave_preview != "", "rowan: scout reveals a wave")

	# One order per day: the menu is open before a choice and read-only after.
	game.rowan_order = ""
	game.open_rowan_menu()
	check.call(game.menu != null and game.menu["options"].size() == 4, "rowan: menu has four orders")
	game.menu = null
	game.rowan_order = "gather"
	game.open_rowan_menu()
	check.call(not game.menu["options"][1].has("action"), "rowan: menu is read-only after choosing")
	game.menu = null

	# Walking to the job.
	game.rowan.assign("gather", Vector2(120, 120))
	check.call(game.rowan.state == "walking", "rowan: walks to the job")

	# Gather is delivered in visible instalments while he works.
	var g2 := Game.new()
	g2.start_run()
	g2.rowan_order = "gather"
	g2.rowan_last_order = ""
	g2.rowan_streak = 0
	g2.rowan_gain = {}
	g2.resources["wood"] = 0
	g2.resources["stone"] = 0
	g2.rowan.assign("gather", Vector2(120, 120))
	g2.rowan.state = "working"
	g2.rowan.work_time = 99.0
	g2.rowan.work_ticks = 0
	g2._update_rowan_work(1.0 / 60.0)
	check.call(g2.resources["wood"] == 2, "rowan: wood arrives while he works")
	check.call(g2.resources["stone"] == 1, "rowan: stone arrives while he works")
	check.call(int(g2.rowan_gain.get("wood", 0)) == 2, "rowan: visible gain tracks instalments")
	var wood_at_dusk: int = g2.resources["wood"]
	g2._apply_rowan_order()
	check.call(g2.resources["wood"] == wood_at_dusk, "rowan: dusk does not pay gathered wood twice")

	# A day cut short still pays the remainder at dusk.
	var g3 := Game.new()
	g3.start_run()
	g3.rowan_order = "gather"
	g3.rowan_last_order = ""
	g3.rowan_streak = 0
	g3.rowan_gain = {"wood": 0, "stone": 0}
	g3.resources["wood"] = 0
	g3.resources["stone"] = 0
	g3.rowan.state = "walking"
	g3._apply_rowan_order()
	check.call(g3.resources["wood"] == 2 and g3.resources["stone"] == 1,
		"rowan: dusk pays what he did not deliver")
