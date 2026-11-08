class_name PixelSurface
extends RefCounted
## A tiny CPU rasterizer over an RGBA8 byte buffer.
##
## This is the replacement for the Canvas2D context used by the original art code:
## same primitives (px / circle / ellipse / line), same transform stack, same
## source-over alpha blending. Rendering straight into bytes keeps boot-time art
## generation fast and makes it work headlessly.

var width: int
var height: int
var data: PackedByteArray
var alpha: float = 1.0

var _xform: Transform2D = Transform2D.IDENTITY
var _stack: Array[Transform2D] = []
var _alpha_stack: Array[float] = []


func _init(w: int, h: int) -> void:
	width = maxi(1, w)
	height = maxi(1, h)
	data = PackedByteArray()
	data.resize(width * height * 4)
	data.fill(0)


func clear(color: Color = Color(0, 0, 0, 0)) -> void:
	if color.a <= 0.0:
		data.fill(0)
		return
	var r := _byte(color.r)
	var g := _byte(color.g)
	var b := _byte(color.b)
	var a := _byte(color.a)
	for i in range(0, data.size(), 4):
		data[i] = r
		data[i + 1] = g
		data[i + 2] = b
		data[i + 3] = a


# --------------------------------------------------------------------------
# Transform stack (Canvas2D save / restore / translate / rotate / scale)
# --------------------------------------------------------------------------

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


# --------------------------------------------------------------------------
# Primitives
# --------------------------------------------------------------------------

## Filled rectangle, rounded exactly like Canvas2D's fillRect.
func px(x: float, y: float, w: float = 1.0, h: float = 1.0, color: Color = Color.WHITE) -> void:
	x = roundf(x)
	y = roundf(y)
	w = roundf(w)
	h = roundf(h)
	if w <= 0.0 or h <= 0.0 or color.a <= 0.0 or alpha <= 0.0:
		return
	var c := _tinted(color)

	if _xform == Transform2D.IDENTITY:
		var x0 := int(x)
		var y0 := int(y)
		var x1 := x0 + int(w)
		var y1 := y0 + int(h)
		x0 = maxi(0, x0)
		y0 = maxi(0, y0)
		x1 = mini(width, x1)
		y1 = mini(height, y1)
		for yy in range(y0, y1):
			var row := yy * width
			for xx in range(x0, x1):
				_blend_raw(row + xx, c)
		return

	var inv := _xform.affine_inverse()
	var corners := [
		_xform * Vector2(x, y),
		_xform * Vector2(x + w, y),
		_xform * Vector2(x, y + h),
		_xform * Vector2(x + w, y + h),
	]
	var min_x := INF
	var min_y := INF
	var max_x := -INF
	var max_y := -INF
	for p in corners:
		min_x = minf(min_x, p.x)
		min_y = minf(min_y, p.y)
		max_x = maxf(max_x, p.x)
		max_y = maxf(max_y, p.y)
	var bx0 := maxi(0, floori(min_x))
	var by0 := maxi(0, floori(min_y))
	var bx1 := mini(width, ceili(max_x))
	var by1 := mini(height, ceili(max_y))
	for yy in range(by0, by1):
		for xx in range(bx0, bx1):
			var lp := inv * Vector2(xx + 0.5, yy + 0.5)
			if lp.x >= x and lp.x < x + w and lp.y >= y and lp.y < y + h:
				_blend_raw(yy * width + xx, c)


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


## Copy another surface in at x,y with source-over alpha.
func blit(other: PixelSurface, x: int, y: int) -> void:
	var c := _tinted(Color.WHITE)
	for sy in range(other.height):
		var dy := y + sy
		if dy < 0 or dy >= height:
			continue
		for sx in range(other.width):
			var dxr := x + sx
			if dxr < 0 or dxr >= width:
				continue
			var si := (sy * other.width + sx) * 4
			var a := other.data[si + 3] / 255.0
			if a <= 0.0:
				continue
			_blend_raw(dy * width + dxr, Color(other.data[si] / 255.0, other.data[si + 1] / 255.0, other.data[si + 2] / 255.0, a * alpha * c.a))


# --------------------------------------------------------------------------
# Output
# --------------------------------------------------------------------------

func to_image() -> Image:
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, data)


func to_texture() -> ImageTexture:
	return ImageTexture.create_from_image(to_image())


# --------------------------------------------------------------------------
# Internals
# --------------------------------------------------------------------------

static func _byte(v: float) -> int:
	return clampi(int(roundf(v * 255.0)), 0, 255)


func _tinted(color: Color) -> Color:
	if alpha >= 1.0 and color.a >= 1.0:
		return color
	return Color(color.r, color.g, color.b, color.a * alpha)


func _blend_raw(index: int, src: Color) -> void:
	var i := index * 4
	var sa := src.a
	if sa <= 0.0:
		return
	if sa >= 1.0:
		data[i] = _byte(src.r)
		data[i + 1] = _byte(src.g)
		data[i + 2] = _byte(src.b)
		data[i + 3] = 255
		return

	var da := data[i + 3] / 255.0
	var out_a := sa + da * (1.0 - sa)
	if out_a <= 0.0:
		return
	var dr := data[i] / 255.0
	var dg := data[i + 1] / 255.0
	var db := data[i + 2] / 255.0
	var inv := da * (1.0 - sa)
	data[i] = _byte((src.r * sa + dr * inv) / out_a)
	data[i + 1] = _byte((src.g * sa + dg * inv) / out_a)
	data[i + 2] = _byte((src.b * sa + db * inv) / out_a)
	data[i + 3] = _byte(out_a)
