extends RefCounted
## Story 004 self-check: every anchor is an integer inside its texture, the
## validator rejects bad records without `assert()`, `WorldView` defines one
## blit, and the dog blit matches the F2 and F3 fixtures.

const LIB = preload("res://scripts/autoload/art_library.gd")


## Records the final left and top of every texture the view blits. It never
## calls the super methods, so a null canvas item is safe.
class RecordingBlitter extends "res://scripts/ui/world_view.gd".Blitter:
	var lefts: Array = []
	var tops: Array = []

	func blitted(tex: Texture2D, left: float, top: float, flip: bool,
		alpha: float) -> void:
		lefts.append(left)
		tops.append(top)


static func run(check: Callable) -> void:
	_ac6_anchors_are_in_range(check)
	_ac6_validate_rejects(check)
	_ac6_validate_has_no_assert(check)
	_ac7a_no_old_helpers(check)
	_ac7a_no_fallback(check)
	_ac7a_dog_draw_has_no_rotation(check)
	_ac7b_dog_rect(check)


## AC-6: every record's anchor is a Vector2i inside the loaded texture, and its
## `size` equals that texture.
static func _ac6_anchors_are_in_range(check: Callable) -> void:
	for sprite_id in ArtLibrary.records:
		var record = ArtLibrary.records[sprite_id]
		var tex := ArtLibrary._texture_for(sprite_id)
		check.call(tex != null, "%s has a loaded texture" % sprite_id)
		if tex == null:
			continue
		var tex_size := Vector2i(tex.get_size())
		check.call(record.anchor is Vector2i, "%s anchor is a Vector2i" % sprite_id)
		check.call(record.anchor.x >= 0 and record.anchor.x <= tex_size.x
			and record.anchor.y >= 0 and record.anchor.y <= tex_size.y,
			"%s anchor %s is inside %s" % [sprite_id, record.anchor, tex_size])
		check.call(record.size == tex_size,
			"%s size %s equals texture %s" % [sprite_id, record.size, tex_size])


## AC-6: the validator rejects an anchor past the right edge, a wrong size, and
## a symmetric anchor on an odd width.
static func _ac6_validate_rejects(check: Callable) -> void:
	var role := LIB.SpriteRecord.Role.ACTOR

	var past_edge := ArtLibrary.validate_record("past_edge",
		LIB.SpriteRecord.new(Vector2i(11, 5), Vector2i(10, 10), role),
		Vector2i(10, 10))
	check.call(not past_edge.is_empty(), "an anchor past the right edge is rejected")

	var wrong_size := ArtLibrary.validate_record("wrong_size",
		LIB.SpriteRecord.new(Vector2i(5, 5), Vector2i(10, 10), role),
		Vector2i(12, 10))
	check.call(not wrong_size.is_empty(), "a size that differs from the texture is rejected")

	var odd_width := ArtLibrary.validate_record("odd_width",
		LIB.SpriteRecord.new(Vector2i(5, 5), Vector2i(11, 10), role),
		Vector2i(11, 10))
	check.call(not odd_width.is_empty(), "a symmetric anchor on odd width is rejected")


## AC-6: the release validator reports failures instead of asserting.
static func _ac6_validate_has_no_assert(check: Callable) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/autoload/art_library.gd")
	check.call(source != "", "art_library source read")
	var body := _function_body(source, "validate_all")
	check.call(body != "", "validate_all body found")
	check.call(not _strip_comments(body).contains("assert("),
		"validate_all does not rely on assert()")


## AC-7a: `WorldView` defines neither old helper and does define `_blit_at`.
static func _ac7a_no_old_helpers(check: Callable) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/ui/world_view.gd")
	check.call(source != "", "world_view source read")
	var tokens := _identifier_tokens(source)
	check.call(not tokens.has("_blit"), "world_view.gd has no _blit")
	check.call(not tokens.has("_blit_scaled"), "world_view.gd has no _blit_scaled")
	check.call(tokens.has("_blit_at"), "world_view.gd has _blit_at")


## AC-7a: the tower anchor comes from the registry, so the old fallback and the
## simulation-unit table are gone.
static func _ac7a_no_fallback(check: Callable) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/ui/world_view.gd")
	check.call(not source.contains("Vector2(32, 64)"),
		"world_view.gd has no Vector2(32, 64) fallback")
	check.call(not _identifier_tokens(source).has("TOWER_ANCHORS"),
		"world_view.gd does not read TOWER_ANCHORS")


## AC-7a: the KO dog draws upright `ko_*` art through `_blit_at`, so `_draw_dog`
## carries no transform of its own. `Blitter.blitted` still uses the call.
static func _ac7a_dog_draw_has_no_rotation(check: Callable) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/ui/world_view.gd")
	var body := _function_body(source, "_draw_dog")
	check.call(body != "", "_draw_dog body found")
	check.call(not body.contains("draw_set_transform"),
		"_draw_dog has no rotated draw")
	check.call(body.contains("dog_frame(\"ko\""), "_draw_dog blits the ko sequence")


## AC-7b: the F2 and F3 fixtures agree, flipped and unflipped.
static func _ac7b_dog_rect(check: Callable) -> void:
	var view := WorldView.new()
	var blitter := RecordingBlitter.new(null)
	view._blitter = blitter
	var tex := ImageTexture.create_from_image(
		Image.create_empty(40, 48, false, Image.FORMAT_RGBA8))
	var anchor := Vector2i(20, 48)

	view._blit_at(tex, 240.0, 200.0, anchor, false, 1.0)
	check.call(blitter.lefts[0] == 460.0 and blitter.tops[0] == 352.0,
		"unflipped dog blits at left 460, top 352")
	view._blit_at(tex, 240.0, 200.0, anchor, true, 1.0)
	check.call(blitter.lefts[1] == 460.0 and blitter.tops[1] == 352.0,
		"flipped dog blits at left 460, top 352")

	var f3_left := 2.0 * 240.0 - 20.0
	var f3_top := 2.0 * 200.0 - 48.0
	check.call(blitter.lefts[1] == f3_left and blitter.tops[1] == f3_top,
		"the F3 rect equals the dog blit")
	view.free()


## Returns the source lines of `name` from its `func` line to the next
## top-level `func`, including a `static func` line as a boundary.
static func _function_body(source: String, name: String) -> String:
	var lines := source.split("\n")
	var start := -1
	for i in range(lines.size()):
		if lines[i].begins_with("func " + name):
			start = i
			break
	if start < 0:
		return ""
	var body := lines[start]
	for i in range(start + 1, lines.size()):
		if lines[i].begins_with("func ") or lines[i].begins_with("static func "):
			break
		body += "\n" + lines[i]
	return body


## Drops every `#` comment line from `source`.
static func _strip_comments(source: String) -> String:
	var out := PackedStringArray()
	for line in source.split("\n"):
		if not line.strip_edges().begins_with("#"):
			out.append(line)
	return "\n".join(out)


## Returns the identifier tokens of `source` with `#` comments and quoted
## strings removed, so only parsed symbols remain.
static func _identifier_tokens(source: String) -> PackedStringArray:
	var out := PackedStringArray()
	var buf := ""
	var i := 0
	var n := source.length()
	while i < n:
		var c := source[i]
		if c == "#":
			if buf != "":
				out.append(buf)
				buf = ""
			while i < n and source[i] != "\n":
				i += 1
			continue
		if c == "\"" or c == "'":
			if buf != "":
				out.append(buf)
				buf = ""
			var quote := c
			i += 1
			while i < n and source[i] != quote:
				if source[i] == "\\":
					i += 1
				i += 1
			i += 1
			continue
		if _is_identifier_char(c):
			buf += c
		elif buf != "":
			out.append(buf)
			buf = ""
		i += 1
	if buf != "":
		out.append(buf)
	return out


static func _is_identifier_char(c: String) -> bool:
	return (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") \
		or (c >= "0" and c <= "9") or c == "_"
