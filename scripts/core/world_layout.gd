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

## The legacy fixed build anchors. v5 stores towers by coordinate, so this table
## survives only as the v4 save mapping and as deterministic placement anchors.
static var PADS: Array = [
	Vector2(306, 152),
	Vector2(288, 199),
	Vector2(240, 216),
	Vector2(192, 199),
	Vector2(174, 152),
	Vector2(240, 86),
	Vector2(288, 105),
]

## Free placement (v1.4) samples buildable ground on this grid inside BOUNDS.
const BUILD_GRID := 24.0
## Two pads may not stand closer than this. Checked against the dynamic pad
## list, so it cannot be baked into the static build spots.
const PAD_SPACING := 28.0
## A build spot must sit between these distances from the nearest lane segment:
## close enough to defend it, far enough that it never blocks the path.
const BUILD_LANE_MIN := 14.0
const BUILD_LANE_MAX := 42.0
## Keep-out radii from camp features and resource nodes.
const BUILD_TENT_CLEAR := 34.0
const BUILD_FIRE_CLEAR := 24.0
const BUILD_SPAWN_CLEAR := 18.0
const BUILD_NODE_CLEAR := 24.0


## Candidate ground for free tower placement: a 24 px grid over BOUNDS plus the
## seven legacy anchors, keeping only points that are 14-42 px from a lane and
## clear of the tent, campfire, dog spawn and every resource node.
static func buildable_spots(nodes: Array) -> Array:
	var spots: Array = []
	var x := BOUNDS.position.x
	while x <= BOUNDS.end.x:
		var y := BOUNDS.position.y
		while y <= BOUNDS.end.y:
			var p := Vector2(x, y)
			if _is_buildable(p, nodes):
				spots.append(p)
			y += BUILD_GRID
		x += BUILD_GRID
	for pad in PADS:
		if _is_buildable(pad, nodes):
			spots.append(pad)
	return spots


static func _is_buildable(p: Vector2, nodes: Array) -> bool:
	var lane_d := _distance_to_lanes(p)
	if lane_d < BUILD_LANE_MIN or lane_d > BUILD_LANE_MAX:
		return false
	if p.distance_to(Vector2(TENT_X, TENT_Y)) < BUILD_TENT_CLEAR:
		return false
	if p.distance_to(CAMPFIRE) < BUILD_FIRE_CLEAR:
		return false
	if p.distance_to(SPAWN_DOG) < BUILD_SPAWN_CLEAR:
		return false
	for node in nodes:
		if p.distance_to(Vector2(node.x, node.y)) < float(node.r) + BUILD_NODE_CLEAR:
			return false
	return true


## Distance from `p` to the closest segment of any lane polyline.
static func _distance_to_lanes(p: Vector2) -> float:
	var best := INF
	for lane in LANES:
		for i in range((lane as Array).size() - 1):
			best = minf(best, _distance_to_segment(p, lane[i], lane[i + 1]))
	return best


static func _distance_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq == 0.0:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)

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
	"wood": {"charges": 3, "amount": 1, "r": 5},
	"stone": {"charges": 3, "amount": 1, "r": 8},
	"berries": {"charges": 2, "amount": 2, "r": 6},
	"herbs": {"charges": 2, "amount": 1, "r": 0},
}

static var CRITTER_SPAWNS: Array = [
	{"x": 112.0, "y": 118.0, "seed": 1.3},
	{"x": 356.0, "y": 178.0, "seed": 3.7},
	{"x": 226.0, "y": 64.0, "seed": 5.1},
]
