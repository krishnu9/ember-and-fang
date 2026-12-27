class_name LanternMap
extends RefCounted
## The clearing: lanes, build spots and camp, in 960x540 render pixels.
## `tools/lantern/make_art.py` paints the ground from the same numbers.

const SIZE := Vector2(960, 540)
const WALK := Rect2(24, 40, 912, 476)
const TENT := Vector2(872, 306)
const FIRE := Vector2(792, 366)
const HOME := Vector2(742, 348)
## Light and reach are measured on the ground, which is seen at a slant.
const SLANT := 1.2

const LANE_NAMES := ["WEST", "NORTH"]
const LANE_POINTS := [
	[Vector2(-20, 150), Vector2(130, 140), Vector2(208, 184), Vector2(200, 280), Vector2(120, 344),
		Vector2(148, 428), Vector2(280, 452), Vector2(412, 412), Vector2(464, 320), Vector2(572, 280),
		Vector2(680, 300), Vector2(806, 296)],
	[Vector2(352, -20), Vector2(356, 88), Vector2(432, 168), Vector2(580, 156), Vector2(636, 84),
		Vector2(768, 80), Vector2(840, 148), Vector2(838, 262)],
]
const SPOTS := [Vector2(140, 236), Vector2(290, 250), Vector2(228, 372), Vector2(370, 340),
	Vector2(506, 222), Vector2(566, 356), Vector2(656, 218), Vector2(706, 148), Vector2(284, 84),
	Vector2(700, 384), Vector2(906, 186)]
## Stumps the main menu is written over.
const UNDER_MENU := [0, 1, 2, 3, 8]

static var _curves: Array[Curve2D] = []


## The lanes as evenly walkable curves, matching the painted Catmull-Rom path.
static func curve(lane: int) -> Curve2D:
	if _curves.is_empty():
		for pts in LANE_POINTS:
			var c := Curve2D.new()
			c.bake_interval = 4.0
			for i in pts.size():
				var before: Vector2 = pts[maxi(0, i - 1)]
				var after: Vector2 = pts[mini(pts.size() - 1, i + 1)]
				var tangent := (after - before) / 6.0
				c.add_point(pts[i], -tangent, tangent)
			_curves.append(c)
	return _curves[lane]


static func ground_dist(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) * SLANT).length()
