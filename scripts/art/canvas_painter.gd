class_name CanvasPainter
extends RefCounted
## The runtime twin of PixelSurface: the same drawing API, but commands go
## straight to a CanvasItem inside `_draw()`.
##
## The original art code only ever uses translate + uniform scale (plus a
## rotation for one projectile), so this keeps a cheap 2D transform stack and
## emits either axis-aligned `draw_rect` calls (fast path) or small polygons.

var ci: CanvasItem
var alpha: float = 1.0

var _xform: Transform2D = Transform2D.IDENTITY
var _stack: Array[Transform2D] = []
var _alpha_stack: Array[float] = []


func _init(canvas_item: CanvasItem) -> void:
	ci = canvas_item


func push() -> void:
	_stack.append(_xform)
	_alpha_stack.append(alpha)


func pop() -> void:
	if not _stack.is_empty():
		_xform = _stack.pop_back()
	if not _alpha_stack.is_empty():
		alpha = _alpha_stack.pop_back()


func translate(x: float, y: float) -> void:
	_xform = _xform * Transform2D(0.0, Vector2(x, y))


func rotate(angle: float) -> void:
	_xform = _xform * Transform2D(angle, Vector2.ZERO)


func scale(x: float, y: float) -> void:
	# Transform2D(rotation, position) is a translation; scale needs axes.
	_xform = _xform * Transform2D(Vector2(x, 0.0), Vector2(0.0, y), Vector2.ZERO)


func reset_transform() -> void:
	_xform = Transform2D.IDENTITY


func px(x: float, y: float, w: float = 1.0, h: float = 1.0, color: Color = Color.WHITE) -> void:
	x = roundf(x)
	y = roundf(y)
	w = roundf(w)
	h = roundf(h)
	if w <= 0.0 or h <= 0.0 or color.a <= 0.0 or alpha <= 0.0:
		return
	var c := _tinted(color)
	var p0 := _xform * Vector2(x, y)
	var p1 := _xform * Vector2(x + w, y)
	var p2 := _xform * Vector2(x, y + h)
	var p3 := _xform * Vector2(x + w, y + h)

	if is_zero_approx(_xform.x.y) and is_zero_approx(_xform.y.x):
		var x0 := minf(p0.x, p3.x)
		var y0 := minf(p0.y, p3.y)
		var x1 := maxf(p0.x, p3.x)
		var y1 := maxf(p0.y, p3.y)
		var rect := Rect2(roundf(x0), roundf(y0), roundf(x1 - x0), roundf(y1 - y0))
		ci.draw_rect(rect, c)
	else:
		ci.draw_colored_polygon(PackedVector2Array([p0, p1, p3, p2]), c)


func circle(cx: float, cy: float, radius: float, color: Color = Color.WHITE) -> void:
	var r := int(roundf(radius))
	cx = roundf(cx)
	cy = roundf(cy)
	for y in range(-r, r + 1):
		var w := int(floor(sqrt(maxf(0.0, float(r * r - y * y)))))
		px(cx - w, cy + y, w * 2 + 1, 1, color)


func ellipse(cx: float, cy: float, rx: float, ry: float, color: Color = Color.WHITE) -> void:
	cx = roundf(cx)
	cy = roundf(cy)
	var iy := int(roundf(ry))
	var fx := maxf(0.0, rx)
	for y in range(-iy, iy + 1):
		var w := int(floor(fx * sqrt(maxf(0.0, 1.0 - (float(y * y) / maxf(1.0, ry * ry))))))
		px(cx - w, cy + y, w * 2 + 1, 1, color)


func line(x0: float, y0: float, x1: float, y1: float, color: Color = Color.WHITE, thick: int = 1) -> void:
	x0 = roundf(x0)
	y0 = roundf(y0)
	x1 = roundf(x1)
	y1 = roundf(y1)
	var dx := int(absf(x1 - x0))
	var dy := -int(absf(y1 - y0))
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	var ix := int(x0)
	var iy := int(y0)
	var ex := int(x1)
	var ey := int(y1)
	for _guard in range(500):
		px(ix, iy, thick, thick, color)
		if ix == ex and iy == ey:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			ix += sx
		if e2 <= dx:
			err += dx
			iy += sy


func _tinted(color: Color) -> Color:
	if alpha >= 1.0 and color.a >= 1.0:
		return color
	return Color(color.r, color.g, color.b, color.a * alpha)
