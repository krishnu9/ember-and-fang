class_name WorldLayout
extends RefCounted
## Static map data, copied from world.js. All simulation coordinates below are
## in the 480x270 logical space; y grows downward like Canvas2D. Rendering runs
## at 2x that: RENDER_W x RENDER_H physical pixels, with sprites drawn at native
## (2x) texture sizes and procedural art scaled by RENDER_SCALE.

const W := 480
const H := 270

const RENDER_SCALE := 2
const RENDER_W := 960
const RENDER_H := 540

const BOUNDS := Rect2(20, 26, 440, 220)

const TENT_X := 196.0
const TENT_Y := 128.0
const TENT_MAX_HP := 130.0

const CAMPFIRE := Vector2(246, 152)
const SPAWN_DOG := Vector2(256, 174)
const TENT_ATTACK_POINT := Vector2(202, 138)

## Lane waypoints, one array per gate (north, south, west, east).
static var LANES: Array = [
	[
		Vector2(240, 10),
		Vector2(242, 64),
		Vector2(226, 98),
		Vector2(206, 118),
		Vector2(201, 133),
	],
	[
		Vector2(240, 262),
		Vector2(238, 214),
		Vector2(226, 182),
		Vector2(208, 156),
		Vector2(200, 139),
	],
	[
		Vector2(8, 150),
		Vector2(84, 149),
		Vector2(132, 152),
		Vector2(168, 146),
		Vector2(188, 140),
	],
	[
		Vector2(472, 150),
		Vector2(402, 150),
		Vector2(348, 144),
		Vector2(306, 138),
		Vector2(268, 132),
		Vector2(224, 134),
		Vector2(202, 136),
	],
]

static var GATES: Array = [
	{"x": 240.0, "y": 10.0, "lane": 0, "name": "north"},
	{"x": 240.0, "y": 262.0, "lane": 1, "name": "south"},
	{"x": 8.0, "y": 150.0, "lane": 2, "name": "west"},
	{"x": 472.0, "y": 150.0, "lane": 3, "name": "east"},
]

static var PADS: Array = [
	Vector2(306, 152),
	Vector2(288, 199),
	Vector2(240, 216),
	Vector2(192, 199),
	Vector2(174, 152),
	Vector2(240, 86),
	Vector2(288, 105),
]

## [type, x, y, variant]
static var RESOURCE_NODES: Array = [
	["wood", 86, 74, 0],
	["wood", 398, 62, 1],
	["wood", 430, 208, 2],
	["wood", 64, 206, 3],
	["wood", 322, 42, 4],
	["wood", 112, 214, 5],
	["stone", 144, 56, 20],
	["stone", 368, 112, 21],
	["stone", 416, 246, 22],
	["stone", 52, 112, 23],
	["stone", 128, 184, 24],
	["berries", 276, 50, 40],
	["berries", 142, 196, 41],
	["berries", 346, 58, 42],
	["berries", 76, 146, 43],
	["berries", 322, 196, 44],
	["herbs", 204, 44, 60],
	["herbs", 444, 166, 61],
	["herbs", 58, 214, 62],
	["herbs", 252, 248, 63],
]

## Resource config: charges, amount, collision radius.
static var NODE_CONFIG := {
	"wood": {"charges": 4, "amount": 1, "r": 5},
	"stone": {"charges": 3, "amount": 1, "r": 8},
	"berries": {"charges": 2, "amount": 2, "r": 6},
	"herbs": {"charges": 2, "amount": 1, "r": 0},
}

static var CRITTER_SPAWNS: Array = [
	{"x": 112.0, "y": 118.0, "seed": 1.3},
	{"x": 356.0, "y": 178.0, "seed": 3.7},
	{"x": 226.0, "y": 64.0, "seed": 5.1},
]
