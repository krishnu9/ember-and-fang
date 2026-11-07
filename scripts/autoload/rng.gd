class_name Rng32
extends RefCounted
## Exact port of mulberry32, so procedural decoration and sprite variants match the
## original Canvas2D build pixel for pixel.

var state: int = 0


func _init(seed_value: int = 1) -> void:
	state = seed_value & 0xFFFFFFFF


## 32-bit wrapping multiply (GDScript ints are 64-bit, so split to avoid overflow).
static func imul(a: int, b: int) -> int:
	var lo := (a & 0xFFFF) * b
	var hi := ((a >> 16) * b & 0xFFFF) << 16
	return (lo + hi) & 0xFFFFFFFF


func next_float() -> float:
	state = (state + 0x6D2B79F5) & 0xFFFFFFFF
	var t := state
	t = imul(t ^ (t >> 15), t | 1) & 0xFFFFFFFF
	t = (t ^ ((t + imul(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF
	return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0


func rand_range_f(a: float, b: float) -> float:
	return a + next_float() * (b - a)


func pick(arr: Array):
	return arr[int(next_float() * arr.size())]
