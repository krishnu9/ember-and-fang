extends RefCounted
## Story 003 self-check: the system 20 / system 21 seam.
##
## The scans read identifier tokens, not raw text, so a comment or a string that
## names a forbidden symbol is not a violation.


static func run(check: Callable) -> void:
	_ac5_art_builder_has_no_draw(check)
	_ac5_no_cross_imports(check)
	_ac7_surface_is_960x540(check)
	_ac7_no_scale_call_in_world_bake(check)


## AC-5: `art_builder.gd` exposes no `_draw` method, and the token scan cannot
## be tripped by `_draw` inside a comment or a string.
static func _ac5_art_builder_has_no_draw(check: Callable) -> void:
	var script: Script = load("res://scripts/art/art_builder.gd")
	check.call(script != null, "art_builder.gd loads")
	var has_draw := false
	if script != null:
		for method in script.get_script_method_list():
			if String(method["name"]) == "_draw":
				has_draw = true
	check.call(not has_draw, "art_builder.gd has no _draw method")

	# The stripper must ignore comments and strings, or the scan is just a
	# substring search in disguise.
	var sample := "# _draw\nvar label := \"_draw and bake\"\nfunc _ready() -> void:\n\tpass\n"
	var sample_tokens := _identifier_tokens(sample)
	check.call(not sample_tokens.has("_draw"), "stripper ignores _draw in comments and strings")
	check.call(not sample_tokens.has("bake"), "stripper ignores bake in strings")
	check.call(sample_tokens.has("label") and sample_tokens.has("_ready"),
		"stripper keeps real identifiers")


## AC-5: neither system imports the other's internals.
static func _ac5_no_cross_imports(check: Callable) -> void:
	var art_source := FileAccess.get_file_as_string("res://scripts/art/art_builder.gd")
	var view_source := FileAccess.get_file_as_string("res://scripts/ui/world_view.gd")
	check.call(art_source != "", "art_builder source read")
	check.call(view_source != "", "world_view source read")
	check.call(not _identifier_tokens(art_source).has("WorldView"),
		"art_builder.gd does not name WorldView")
	check.call(not _identifier_tokens(view_source).has("bake"),
		"world_view.gd does not name bake")


## AC-7: the background bake composes at 960x540.
static func _ac7_surface_is_960x540(check: Callable) -> void:
	var surface := ArtBuilder.new().build_world_surface(1234)
	check.call(surface != null, "build_world_surface returns a surface")
	check.call(surface != null and surface.width == 960, "world bake width is 960")
	check.call(surface != null and surface.height == 540, "world bake height is 540")


## AC-7: the world bake path composes at native 2x and never scales the surface.
static func _ac7_no_scale_call_in_world_bake(check: Callable) -> void:
	var source := FileAccess.get_file_as_string("res://scripts/art/art_builder.gd")
	var body := _function_body(source, "build_world_surface")
	check.call(body != "", "build_world_surface body found")
	check.call(not _identifier_tokens(body).has("scale"),
		"world bake path has no scale call")


## Returns the source lines of `name` from its `func` line to the next
## top-level `func`.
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
		if lines[i].begins_with("func "):
			break
		body += "\n" + lines[i]
	return body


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
