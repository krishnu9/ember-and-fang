extends Node
## Playtest recorder. While it is on, every gameplay event worth reconstructing
## afterwards is appended to a timestamped log: what was gathered, built, bought,
## eaten, killed, and where the run turned.
##
## Off unless the build is launched with `--play-log`:
##
##   Godot --path . -- --play-log
##   Godot --path . -- --play-log --play-log-dir=/tmp/ember
##
## Sessions are filed by branch, one directory per branch, beside the repo rather
## than inside it — a playtest log is not a source file:
##
##   <repo>/../game_log/<branch>/playtest-YYYY-MM-DD HH-MM-SS.log
##
## Every line carries the run's context, so the file reads as one story:
##
##   [012:34.567] [D3 C2 night W2/3 spawning] enemy_kill type=crawler
##
## The recorder is a development aid and holds no gameplay values: turning it on
## or off never changes what the game does, and every call site is a plain
## `PlayLog.event(...)` with no branch around it. `event()` returns at once when
## the log is off, so the cost on a normal build is one call and a boolean.
##
## The same lines are echoed to stdout, which means a session can also be
## captured by redirecting the launcher's output.

## The most lines one file will hold. A long session stops appending here rather
## than filling the disk; the file says so on its last line.
const MAX_LINES := 200000

var enabled: bool = false

var _file: FileAccess = null
var _path: String = ""
var _dir: String = "user://"
var _started_ms: int = 0
var _lines: int = 0
var _counts: Dictionary = {}
var _truncated: bool = false
var _summary_written: bool = false


func _ready() -> void:
	_started_ms = Time.get_ticks_msec()
	_dir = _default_dir()
	for arg in OS.get_cmdline_args():
		_parse_arg(arg)
	for arg in OS.get_cmdline_user_args():
		_parse_arg(arg)
	if enabled:
		_open()


## Where a session lands when no `--play-log-dir` is given: `game_log/<branch>/`
## beside the repo, so a log is filed under the branch it was played on and never
## appears in `git status`. Falls back to `user://` when the build is not running
## from source (an exported game has no repo) or `git` cannot be asked.
func _default_dir() -> String:
	var root := ProjectSettings.globalize_path("res://")
	if root == "" or not DirAccess.dir_exists_absolute(root):
		return "user://"
	var branch := _git_branch(root)
	if branch == "":
		return "user://"
	var dir := root.path_join("..").simplify_path().path_join("game_log").path_join(branch)
	DirAccess.make_dir_recursive_absolute(dir)
	return dir + "/"


## The checked-out branch, with its slashes kept so `feature/x` files under
## `game_log/feature/x/`. A detached HEAD files under its short sha instead.
func _git_branch(root: String) -> String:
	var branch := _git(root, ["rev-parse", "--abbrev-ref", "HEAD"])
	if branch == "HEAD":
		return _git(root, ["rev-parse", "--short", "HEAD"])
	return branch


func _git(root: String, args: Array) -> String:
	var argv: Array = ["-C", root] + args
	var out: Array = []
	if OS.execute("git", argv, out, true) != 0 or out.is_empty():
		return ""
	return String(out[0]).strip_edges()


func _parse_arg(arg: String) -> void:
	if arg == "--play-log":
		enabled = true
	elif arg.begins_with("--play-log-dir="):
		_dir = arg.substr(15)
		if not _dir.ends_with("/"):
			_dir += "/"
		enabled = true


func _open() -> void:
	var stamp := Time.get_datetime_string_from_system(false, true)
	stamp = stamp.replace(":", "-").replace("T", "-")
	_path = "%splaytest-%s.log" % [_dir, stamp]
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		enabled = false
		push_warning("PlayLog: cannot write %s — logging stays off" % _path)
		return
	var latest := FileAccess.open("%splaytest-latest.txt" % _dir, FileAccess.WRITE)
	if latest != null:
		latest.store_line(ProjectSettings.globalize_path(_path))
		latest.close()
	print("PlayLog: writing to %s" % ProjectSettings.globalize_path(_path))
	_write("=== Ember & Fang playtest log — Godot %s ===" % Engine.get_version_info()["string"])
	_write("=== started %s ===" % Time.get_datetime_string_from_system(false, true))


## Record one event. `data` may be a Dictionary of `key=value` pairs, a single
## value, or nothing. Does nothing when the log is off.
func event(name: String, data: Variant = null) -> void:
	if not enabled or _file == null:
		return
	_counts[name] = int(_counts.get(name, 0)) + 1
	var line := "[%s] [%s] %s" % [_clock(), context(), name]
	if data is Dictionary:
		for key in data.keys():
			line += " %s=%s" % [key, _fmt(data[key])]
	elif data != null:
		line += " " + _fmt(data)
	_write(line)


## Record a free-text line: a toast the player saw, or a note from the game.
func note(text: String) -> void:
	event("note", text)


## The `D3 C2 night W2/3 spawning` prefix every line carries. Empty of context
## (but still one token) before a Game exists.
func context() -> String:
	var g = Debug.game
	if g == null:
		return "-"
	var out := "D%d C%d %s" % [int(g.day), int(g.cycle), String(g.phase)]
	var wr = g.waveRunner
	if wr != null:
		out += " W%d/%d %s" % [mini(int(wr.waveIndex), int(wr.total_waves())),
			int(wr.total_waves()), String(wr.state)]
	return out


func _clock() -> String:
	var ms: int = Time.get_ticks_msec() - _started_ms
	var secs: int = ms / 1000
	return "%03d:%02d.%03d" % [secs / 60, secs % 60, ms % 1000]


func _fmt(value: Variant) -> String:
	if value is float:
		return "%.1f" % value
	if value is Vector2:
		return "%d,%d" % [roundi(value.x), roundi(value.y)]
	if value is Array:
		var parts: PackedStringArray = []
		for item in value:
			parts.append(_fmt(item))
		return ",".join(parts)
	if value is Dictionary:
		var pairs: PackedStringArray = []
		for key in value.keys():
			pairs.append("%s:%s" % [key, _fmt(value[key])])
		return ",".join(pairs)
	var text := str(value)
	if text == "" or text.contains(" ") or text.contains("="):
		return "\"%s\"" % text
	return text


func _write(line: String) -> void:
	if _truncated or _file == null:
		return
	_file.store_line(line)
	_file.flush()
	_lines += 1
	print(line)
	if _lines >= MAX_LINES:
		_truncated = true
		_file.store_line("=== truncated at %d lines ===" % MAX_LINES)
		_file.flush()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_summary()


func _exit_tree() -> void:
	_summary()


## Close the session out with the totals that are cheaper to count here than to
## re-derive from the file: how long it ran and how often each event fired.
func _summary() -> void:
	if _summary_written or not enabled or _file == null:
		return
	_summary_written = true
	var g = Debug.game
	_write("=== session ended after %s ===" % _clock())
	if g != null:
		_write("=== reached %s · kills=%d · nights cleared=%d ===" % [
			context(), int(g.stats.get("kills", 0)), int(g.total_nights)])
	if not _counts.is_empty():
		var names: Array = _counts.keys()
		names.sort()
		var parts: PackedStringArray = []
		for n in names:
			parts.append("%s=%d" % [n, int(_counts[n])])
		_write("=== events: %s ===" % " ".join(parts))
	_file.close()
	_file = null
