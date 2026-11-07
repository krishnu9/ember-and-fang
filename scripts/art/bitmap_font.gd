class_name BitmapFont
extends RefCounted
## The original 5x7 bitmap font, ported glyph-for-glyph.
##
## Glyphs are baked once into small white textures and drawn with `modulate`, so
## text is one textured quad per character (crisp, cheap, and usable from any
## CanvasItem — Controls and world-space floaters alike).

const CHAR_W := 5
const CHAR_H := 7
const ADVANCE := 6
const LINE_GAP := 2

const RAW := {
	"A": ".###./#...#/#...#/#####/#...#/#...#/#...#",
	"B": "####./#...#/#...#/####./#...#/#...#/####.",
	"C": ".###./#...#/#..../#..../#..../#...#/.###.",
	"D": "####./#...#/#...#/#...#/#...#/#...#/####.",
	"E": "#####/#..../#..../####./#..../#..../#####",
	"F": "#####/#..../#..../####./#..../#..../#....",
	"G": ".###./#...#/#..../#.###/#...#/#...#/.###.",
	"H": "#...#/#...#/#...#/#####/#...#/#...#/#...#",
	"I": "#####/..#../..#../..#../..#../..#../#####",
	"J": "..###/...#./...#./...#./...#./#..#./.##..",
	"K": "#...#/#..#./#.#../##.../#.#../#..#./#...#",
	"L": "#..../#..../#..../#..../#..../#..../#####",
	"M": "#...#/##.##/#.#.#/#...#/#...#/#...#/#...#",
	"N": "#...#/##..#/#.#.#/#..##/#...#/#...#/#...#",
	"O": ".###./#...#/#...#/#...#/#...#/#...#/.###.",
	"P": "####./#...#/#...#/####./#..../#..../#....",
	"Q": ".###./#...#/#...#/#...#/#.#.#/#..#./.##.#",
	"R": "####./#...#/#...#/####./#.#../#..#./#...#",
	"S": ".####/#..../#..../.###./....#/....#/####.",
	"T": "#####/..#../..#../..#../..#../..#../..#..",
	"U": "#...#/#...#/#...#/#...#/#...#/#...#/.###.",
	"V": "#...#/#...#/#...#/#...#/#...#/.#.#./..#..",
	"W": "#...#/#...#/#...#/#...#/#.#.#/##.##/#...#",
	"X": "#...#/#...#/.#.#./..#../.#.#./#...#/#...#",
	"Y": "#...#/#...#/.#.#./..#../..#../..#../..#..",
	"Z": "#####/....#/...#./..#../.#.../#..../#####",
	"0": ".###./#...#/#..##/#.#.#/##..#/#...#/.###.",
	"1": "..#../.##../..#../..#../..#../..#../.###.",
	"2": ".###./#...#/....#/...#./..#../.#.../#####",
	"3": "####./....#/....#/.###./....#/....#/####.",
	"4": "...#./..##./.#.#./#..#./#####/...#./...#.",
	"5": "#####/#..../####./....#/....#/#...#/.###.",
	"6": ".###./#..../#..../####./#...#/#...#/.###.",
	"7": "#####/....#/...#./..#../.#.../.#.../.#...",
	"8": ".###./#...#/#...#/.###./#...#/#...#/.###.",
	"9": ".###./#...#/#...#/.####/....#/....#/.###.",
	" ": "...../...../...../...../...../...../.....",
	".": "...../...../...../...../...../.##../.##..",
	",": "...../...../...../...../.##../..#../.#...",
	"!": "..#../..#../..#../..#../..#../...../..#..",
	"?": ".###./#...#/....#/...#./..#../...../..#..",
	":": "...../.##../.##../...../.##../.##../.....",
	";": "...../.##../.##../...../.##../..#../.#...",
	"-": "...../...../...../#####/...../...../.....",
	"+": "...../..#../..#../#####/..#../..#../.....",
	"=": "...../...../#####/...../#####/...../.....",
	"/": "....#/....#/...#./..#../.#.../#..../#....",
	"'": "..#../..#../...../...../...../...../.....",
	"\"": ".#.#./.#.#./...../...../...../...../.....",
	"%": "##..#/##.#./...#./..#../.#.../#.##./#..##",
	"(": "...#./..#../.#.../.#.../.#.../..#../...#.",
	")": ".#.../..#../...#./...#./...#./..#../.#...",
	"[": ".###./.#.../.#.../.#.../.#.../.#.../.###.",
	"]": ".###./...#./...#./...#./...#./...#./.###.",
	"<": "...#./..#../.#.../#..../.#.../..#../...#.",
	">": ".#.../..#../...#./....#/...#./..#../.#...",
	"#": ".#.#./#####/.#.#./.#.#./#####/.#.#./.....",
	"*": "...../#.#.#/.###./#####/.###./#.#.#/.....",
	"&": ".##../#..#./#..#./.##../#.#.#/#..##/.##.#",
	"^": "..#../.#.#./#...#/...../...../...../.....",
	"_": "...../...../...../...../...../...../#####",
	"~": "...../...../.##.#/#..#./...../...../.....",
}

const CHAR_MAP := {
	"—": "-",
	"–": "-",
	"·": "-",
	"•": "-",
	"×": "X",
	"’": "'",
	"‘": "'",
	"“": "\"",
	"”": "\"",
	"…": ".",
	"→": ">",
	"←": "<",
	"\t": " ",
}

static var _glyph_tex: Dictionary = {}


static func _ensure_glyphs() -> void:
	if not _glyph_tex.is_empty():
		return
	for ch in RAW.keys():
		var rows: PackedStringArray = String(RAW[ch]).split("/")
		var surf := PixelSurface.new(CHAR_W, CHAR_H)
		for y in range(mini(CHAR_H, rows.size())):
			var row: String = rows[y]
			for x in range(mini(CHAR_W, row.length())):
				if row[x] == "#":
					surf.px(x, y, 1, 1, Color.WHITE)
		_glyph_tex[ch] = surf.to_texture()


static func normalize(text: String) -> String:
	var upper := text.to_upper()
	var out := ""
	for i in range(upper.length()):
		var ch := upper[i]
		if ch == "\n":
			out += ch
		elif RAW.has(ch):
			out += ch
		elif CHAR_MAP.has(ch):
			out += CHAR_MAP[ch]
		else:
			out += "?"
	return out


static func text_width(text: String, scale: int = 1, spacing: int = 1) -> int:
	var str := normalize(text)
	var max_w := 0
	for line in str.split("\n"):
		max_w = maxi(max_w, line.length() * (CHAR_W + spacing) - spacing)
	return max_w * scale


static func text_height(text: String, scale: int = 1, line_gap: int = LINE_GAP) -> int:
	var lines := normalize(text).split("\n").size()
	return (lines * CHAR_H + (lines - 1) * line_gap) * scale


## Draw pixel text into a CanvasItem's `_draw`.
## opts: scale:int, align:String ("left"|"center"|"right"), shadow:Color, spacing:int
static func draw_text(ci: CanvasItem, text: String, x: float, y: float, color: Color = Color.WHITE, opts: Dictionary = {}) -> void:
	_ensure_glyphs()
	var scale: int = int(opts.get("scale", 1))
	var spacing: int = int(opts.get("spacing", 1))
	var align: String = opts.get("align", "left")
	var shadow = opts.get("shadow", null)
	var lines := normalize(text).split("\n")
	var line_h := (CHAR_H + LINE_GAP) * scale
	var advance := (CHAR_W + spacing) * scale

	if shadow != null:
		var shadow_opts := opts.duplicate()
		shadow_opts["shadow"] = null
		draw_text(ci, text, x + scale, y + scale, shadow, shadow_opts)

	var cy := y
	for line in lines:
		var width := line.length() * advance - spacing * scale
		var cx := x
		if align == "center":
			cx = x - width / 2.0
		elif align == "right":
			cx = x - width
		cx = roundf(cx)
		var px_pos := cx
		for i in range(line.length()):
			var ch := line[i]
			var tex: Texture2D = _glyph_tex.get(ch, _glyph_tex["?"])
			ci.draw_texture_rect(tex, Rect2(px_pos, roundf(cy), CHAR_W * scale, CHAR_H * scale), false, color)
			px_pos += advance
		cy += line_h


## Convenience: text with the standard drop shadow used in-game.
static func draw_text_shadow(ci: CanvasItem, text: String, x: float, y: float, color: Color, opts: Dictionary = {}) -> void:
	var o := opts.duplicate()
	if not o.has("shadow"):
		o["shadow"] = Color("171221")
	draw_text(ci, text, x, y, color, o)


static func glyph_texture(ch: String) -> Texture2D:
	_ensure_glyphs()
	return _glyph_tex.get(ch, _glyph_tex["?"])
