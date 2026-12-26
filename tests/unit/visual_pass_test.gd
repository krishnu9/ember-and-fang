extends RefCounted
## Self-checks for the visual pass: phase grading, night outlines, the Widow's
## entrance and the native-density world art.


static func run(check: Callable) -> void:
	_phases_are_graded_apart(check)
	_shadows_follow_the_sun(check)
	_widow_entrance_opens_and_closes(check)
	_night_outline_is_edge_and_eyes_only(check)
	_node_sprites_match_the_registry(check)
	_ground_is_worn_where_the_lanes_run(check)
	_camp_is_warmest_never_red_shifted(check)


static func _phases_are_graded_apart(check: Callable) -> void:
	var noon := AtmosphereView.world_tint("day", AtmosphereView.golden("day", 55.0))
	check.call(noon == Color.WHITE, "grade: midday is untinted")
	var golden := AtmosphereView.world_tint("day", AtmosphereView.golden("day", 0.0))
	var dusk := AtmosphereView.world_tint("dusk", 1.0)
	var dawn := AtmosphereView.world_tint("dawn", 0.0)
	check.call(golden.r > golden.b, "grade: the golden hour is warm")
	check.call(dusk.b > dusk.r and dusk.r > dusk.g, "grade: late dusk is purple")
	check.call(dawn.b > dawn.r, "grade: dawn opens cold")
	check.call(AtmosphereView.golden("night", 0.0) == 0.0, "grade: no golden hour at night")


static func _shadows_follow_the_sun(check: Callable) -> void:
	check.call(AtmosphereView.shadow_reach("dusk", 0.5) > 0.0, "shadows: dusk runs east")
	check.call(AtmosphereView.shadow_reach("dawn", 0.5) < 0.0, "shadows: dawn runs west")
	check.call(AtmosphereView.shadow_reach("night", 0.5) == 0.0, "shadows: none at night")


static func _widow_entrance_opens_and_closes(check: Callable) -> void:
	check.call(LightView.widow_entrance(0.0) == 0.0, "widow entrance: starts dark")
	check.call(LightView.widow_entrance(1.5) == 1.0, "widow entrance: fully revealed")
	check.call(LightView.widow_entrance(3.4) == 0.0, "widow entrance: closes")
	check.call(LightView.widow_entrance(60.0) == 0.0, "widow entrance: plays once")


static func _night_outline_is_edge_and_eyes_only(check: Callable) -> void:
	for type in ArtLibrary.spiders:
		var body := ArtLibrary.spider(type, 0).get_image()
		var rim := ArtLibrary.spider_rim(type, 0).get_image()
		check.call(rim.get_size() == body.get_size(), "%s outline shares the sprite's size" % type)
		var body_px := 0
		var rim_px := 0
		var stray := 0
		for y in range(rim.get_height()):
			for x in range(rim.get_width()):
				if body.get_pixel(x, y).a > 0.0:
					body_px += 1
				if rim.get_pixel(x, y).a > 0.0:
					rim_px += 1
					if body.get_pixel(x, y).a <= 0.0:
						stray += 1
		check.call(stray == 0, "%s outline stays on the body" % type)
		check.call(rim_px > 0 and rim_px < body_px, "%s outline is not a filled body" % type)


static func _node_sprites_match_the_registry(check: Callable) -> void:
	for type in ArtLibrary.NODE_PROPS:
		var record = ArtLibrary.records[ArtLibrary.NODE_PROPS[type]]
		for variant in range(WorldArt.SPECIES):
			var tex := ArtLibrary.node_sprite(type, variant, 3)
			check.call(tex != null and Vector2i(tex.get_size()) == record.size,
				"%s variant %d matches its record" % [type, variant])
	check.call(ArtLibrary.node_sprite("wood", 1, 0) == null, "a felled tree has no tree sprite")
	check.call(ArtLibrary.node_sprite("berries", 1, 0) != ArtLibrary.node_sprite("berries", 1, 3),
		"a picked bush loses its berries")
	check.call(ArtLibrary.node_sprite("herbs", 1, 3) == null, "herbs stay animated")


static func _ground_is_worn_where_the_lanes_run(check: Callable) -> void:
	for lane in WorldLayout.LANES:
		for point in lane:
			check.call(WorldArt.is_dirt(int(point.x * 2.0), int(point.y * 2.0)),
				"lane point %s is on worn earth" % point)
	check.call(not WorldArt.is_dirt(120, 160), "open field is grass")


## Red belongs to threats, so no grade may push earth toward it.
static func _camp_is_warmest_never_red_shifted(check: Callable) -> void:
	for phase in ["day", "dusk", "night", "dawn"]:
		for step in range(5):
			var tint := AtmosphereView.world_tint(phase, step / 4.0)
			var earth: Color = Palette.C["dirt2"] * tint
			check.call(earth.r < earth.g * 1.7, "%s earth never reads red" % phase)
