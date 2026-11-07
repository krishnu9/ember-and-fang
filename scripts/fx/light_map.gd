class_name LightMap
extends RefCounted
## A low-resolution darkness mask with radial holes, rebuilt each frame.
##
## The Canvas2D original painted a dark rectangle, then erased radial
## gradients with `destination-out`. Here the equivalent alpha mask is built on
## the CPU and drawn back over the world, which produces the same look without
## shaders or screen-space passes.

const LW := 160
const LH := 90
const PIX := 3.0

var _img: Image
var _tex: ImageTexture
var _alphas := PackedFloat32Array()


func _init() -> void:
	_img = Image.create_empty(LW, LH, false, Image.FORMAT_RGBA8)
	_tex = ImageTexture.create_from_image(_img)
	_alphas.resize(LW * LH)


func texture() -> ImageTexture:
	return _tex


func build(dark: float, lights: Array) -> void:
	_alphas.fill(dark)

	for light in lights:
		var cx: float = light[0] / PIX
		var cy: float = light[1] / PIX
		var r: float = light[2] / PIX
		var intensity: float = light[3]
		if r <= 0.0:
			continue
		var x0 := maxi(0, floori(cx - r))
		var x1 := mini(LW - 1, ceili(cx + r))
		var y0 := maxi(0, floori(cy - r))
		var y1 := mini(LH - 1, ceili(cy + r))
		if x1 < x0 or y1 < y0:
			continue
		for py in range(y0, y1 + 1):
			var dy := (py + 0.5 - cy) / r
			var dy2 := dy * dy
			if dy2 >= 1.0:
				continue
			var row := py * LW
			for px in range(x0, x1 + 1):
				var dx := (px + 0.5 - cx) / r
				var d2 := dx * dx + dy2
				if d2 >= 1.0:
					continue
				var cut: float = intensity * (1.0 - d2)
				var idx := row + px
				_alphas[idx] *= 1.0 - cut

	var data := _img.get_data()
	for i in range(LW * LH):
		var idx := i * 4
		data[idx] = 9
		data[idx + 1] = 10
		data[idx + 2] = 28
		data[idx + 3] = clampi(int(round(_alphas[i] * 255.0)), 0, 255)
	_img.set_data(LW, LH, false, Image.FORMAT_RGBA8, data)
	_tex.update(_img)
