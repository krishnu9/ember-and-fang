class_name Palette
extends RefCounted
## The original game's palette, unchanged. Values are authored as sRGB hex.

static var C: Dictionary = {
	"ink": Color("171221"),
	"ink2": Color("241b2f"),
	"ink3": Color("33263d"),
	"night": Color("141a2e"),
	"nightSoft": Color("202844"),

	"cream": Color("f4e3c1"),
	"cream2": Color("e2cba0"),
	"cream3": Color("c4a878"),

	"gold": Color("f0b64a"),
	"gold2": Color("c98836"),
	"gold3": Color("8f5a2b"),

	"orange": Color("ec7d3c"),
	"orange2": Color("b8502f"),
	"ember": Color("ffd27a"),
	"red": Color("d9514e"),
	"red2": Color("9c3644"),
	"red3": Color("672638"),
	"teal": Color("5cb7a4"),
	"teal2": Color("38887f"),
	"tealGlow": Color("8fe6c7"),

	"green0": Color("182820"),
	"green1": Color("20382b"),
	"green2": Color("2c4a33"),
	"green3": Color("3b6040"),
	"green4": Color("4f7a4a"),
	"green5": Color("6b9a5b"),
	"green6": Color("8bbd72"),
	"moss": Color("7a9a55"),
	"fern": Color("54935f"),

	"dirt0": Color("2c2119"),
	"dirt1": Color("443226"),
	"dirt2": Color("5f4632"),
	"dirt3": Color("7d5d40"),
	"dirt4": Color("9c7850"),
	"dirt5": Color("bf9a6d"),

	"stone0": Color("2b2f3a"),
	"stone1": Color("424958"),
	"stone2": Color("5d6678"),
	"stone3": Color("808b9e"),
	"stone4": Color("aab4c6"),

	"brown0": Color("3a271c"),
	"brown1": Color("5c3e27"),
	"brown2": Color("7e5735"),
	"brown3": Color("a8794a"),
	"brown4": Color("c99b66"),

	"purple0": Color("241a30"),
	"purple1": Color("39264a"),
	"purple2": Color("553568"),
	"purple3": Color("774b8a"),
	"purple4": Color("a06cae"),
	"purple5": Color("c693cf"),

	"blue1": Color("243252"),
	"blue2": Color("3d5c94"),
	"blue3": Color("6689c4"),
	"blue4": Color("9ab6df"),

	"white": Color("fbf6ea"),
	"whiteDim": Color("d8d2c4"),
	"eye": Color("ff4d5e"),
	"eyeGlow": Color("ff9aa4"),
	"web": Color("c9c3d6"),

	"dusk": Color("6b5878"),
	"sky": Color("8fc5cf"),
	"black": Color("07060c"),
}

static var RESOURCE_COLORS: Dictionary = {
	"wood": Color("7e5735"),
	"stone": Color("5d6678"),
	"berries": Color("d9514e"),
	"herbs": Color("5cb7a4"),
}

static func get_color(name: String) -> Color:
	return C.get(name, Color.MAGENTA)
