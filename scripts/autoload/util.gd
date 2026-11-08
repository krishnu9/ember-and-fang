class_name Util
extends RefCounted
## Math helpers ported 1:1 from util.js. Everything static.

const TAU := PI * 2.0

static func clampf01(v: float) -> float:
	return clampf(v, 0.0, 1.0)

static func inv_lerp(a: float, b: float, v: float) -> float:
	return clampf((v - a) / (b - a), 0.0, 1.0)

static func approach(v: float, target: float, delta: float) -> float:
	if v < target:
		return minf(v + delta, target)
	return maxf(v - delta, target)

static func dist2(ax: float, ay: float, bx: float, by: float) -> float:
	var dx := bx - ax
	var dy := by - ay
	return dx * dx + dy * dy

static func dist(ax: float, ay: float, bx: float, by: float) -> float:
	return sqrt(dist2(ax, ay, bx, by))

static func angle_diff(a: float, b: float) -> float:
	# JS % keeps the sign of the dividend; fmod matches that.
	var d := fmod(b - a, TAU)
	if d > PI:
		d -= TAU
	if d < -PI:
		d += TAU
	return d

static func ease_out_cubic(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)

static func ease_in_cubic(t: float) -> float:
	return t * t * t

static func ease_out_back(t: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)

## True when a circle overlaps an axis-aligned rectangle.
static func circle_rect(cx: float, cy: float, r: float, rx: float, ry: float, rw: float, rh: float) -> bool:
	var nx := clampf(cx, rx, rx + rw)
	var ny := clampf(cy, ry, ry + rh)
	return dist2(cx, cy, nx, ny) < r * r

static func point_in_rect(px: float, py: float, r: Rect2) -> bool:
	return r.has_point(Vector2(px, py))


## Resolve an entity (anything with x/y/r) against colliders axis-by-axis.
## Port of moveCircle from util.js.
## Push an entity out of any collider it is already inside. Without this, a dog
## knocked into a tree can never move again: every step still overlaps, so every
## step is reverted.
static func depenetrate(entity, colliders: Array, bounds: Rect2) -> void:
	var r: float = entity.r if entity.r else 6.0
	for _pass in range(3):
		var moved := false
		for c in colliders:
			if c["kind"] == "rect":
				var rect := Rect2(c["x"], c["y"], c["w"], c["h"])
				var cx: float = clampf(entity.x, rect.position.x, rect.end.x)
				var cy: float = clampf(entity.y, rect.position.y, rect.end.y)
				var d := Vector2(entity.x - cx, entity.y - cy)
				var dist := d.length()
				if dist < r:
					if dist < 0.001:
						var dl: float = entity.x - rect.position.x
						var dr: float = rect.end.x - entity.x
						var dt: float = entity.y - rect.position.y
						var db: float = rect.end.y - entity.y
						var m: float = minf(minf(dl, dr), minf(dt, db))
						if m == dl:
							entity.x = rect.position.x - r
						elif m == dr:
							entity.x = rect.end.x + r
						elif m == dt:
							entity.y = rect.position.y - r
						else:
							entity.y = rect.end.y + r
					else:
						var push := (r - dist) / dist
						entity.x += d.x * push
						entity.y += d.y * push
					moved = true
			else:
				var d := Vector2(entity.x - c["x"], entity.y - c["y"])
				var dist := d.length()
				var min_dist: float = r + c["r"]
				if dist < min_dist:
					if dist < 0.001:
						d = Vector2(1.0, 0.0)
						dist = 1.0
					var push := (min_dist - dist) / dist
					entity.x += d.x * push
					entity.y += d.y * push
					moved = true
		if not moved:
			break
	if bounds.size.x > 0.0:
		entity.x = clampf(entity.x, bounds.position.x + r, bounds.position.x + bounds.size.x - r)
	if bounds.size.y > 0.0:
		entity.y = clampf(entity.y, bounds.position.y + r, bounds.position.y + bounds.size.y - r)


static func move_circle(entity, dx: float, dy: float, colliders: Array, bounds: Rect2) -> void:
	var r: float = entity.r if entity.r else 6.0
	depenetrate(entity, colliders, bounds)
	var x: float = entity.x
	var y: float = entity.y

	x += dx
	if bounds.size.x > 0.0:
		x = clampf(x, bounds.position.x + r, bounds.position.x + bounds.size.x - r)
	for c in colliders:
		if c["kind"] == "rect":
			if circle_rect(x, y, r, c["x"], c["y"], c["w"], c["h"]):
				x -= dx
				break
		elif dist2(x, y, c["x"], c["y"]) < (r + c["r"]) * (r + c["r"]):
			x -= dx
			break

	y += dy
	if bounds.size.y > 0.0:
		y = clampf(y, bounds.position.y + r, bounds.position.y + bounds.size.y - r)
	for c in colliders:
		if c["kind"] == "rect":
			if circle_rect(x, y, r, c["x"], c["y"], c["w"], c["h"]):
				y -= dy
				break
		elif dist2(x, y, c["x"], c["y"]) < (r + c["r"]) * (r + c["r"]):
			y -= dy
			break

	entity.x = x
	entity.y = y

static func short_num(n: float) -> String:
	if n >= 1000.0:
		return "%.0fK" % (n / 1000.0) if n >= 10000.0 else "%.1fK" % (n / 1000.0)
	return str(roundi(n))

## Seconds -> "M:SS", matching the HUD clock.
static func time_string(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]
