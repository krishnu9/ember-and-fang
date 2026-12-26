class_name LanternSave
extends RefCounted
## One small file: the run in progress and the best result of each mode, and the
## sound setting. A run is only saved by day or at camp, so no wave has to be stored.

const VERSION := 1

## Tests point this somewhere else, so they never touch a real save.
static var path := "user://lantern.json"


static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary and int(parsed.get("version", 0)) == VERSION:
		return parsed
	return {}


static func put(key: String, value: Variant) -> void:
	var all := read()
	all["version"] = VERSION
	all[key] = value
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("could not write %s" % path)
		return
	f.store_string(JSON.stringify(all))


## Each mode keeps its own run and record, so neither can touch the other's.
static func run_key(long_night: bool) -> String:
	return "long_run" if long_night else "run"


## The saved run, or an empty dictionary when there is none.
static func run(long_night := false) -> Dictionary:
	var saved = read().get(run_key(long_night), {})
	return saved if saved is Dictionary else {}


## Nights survived, or waves cleared in the Long Night.
static func best(long_night := false) -> int:
	return int(read().get("best_wave" if long_night else "best", 0))


static func record_best(reached: int, long_night := false) -> void:
	if reached > best(long_night):
		put("best_wave" if long_night else "best", reached)
