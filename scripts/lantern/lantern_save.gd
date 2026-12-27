class_name LanternSave
extends RefCounted
## One small file: the run in progress, the best night and the sound setting.
## A run is only ever saved by day, so no wave has to be stored.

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


## The saved run, or an empty dictionary when there is none.
static func run() -> Dictionary:
	var saved = read().get("run", {})
	return saved if saved is Dictionary else {}


static func best() -> int:
	return int(read().get("best", 0))


static func record_best(nights: int) -> void:
	if nights > best():
		put("best", nights)
