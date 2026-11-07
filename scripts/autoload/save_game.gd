extends Node
## Persistent progress. The original only stored the best night in
## localStorage; this keeps that value (and leaves room for more later).

const PATH := "user://emberfang.cfg"

var best: int = 0


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		best = int(cfg.get_value("progress", "best", 0))


func save_best(day: int) -> void:
	best = maxi(best, day)
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("progress", "best", best)
	cfg.save(PATH)
