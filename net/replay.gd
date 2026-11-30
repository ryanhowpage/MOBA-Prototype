class_name ReplayRecorder
extends RefCounted
## Writes one match's replay (net/dedicated_server.gd records with --record).
## A replay is what a spectator is sent (every unit, no fog), as a list of
## the same messages the client already understands (_lobby, _welcome,
## _spawn, _snapshot, _effects, _roster, _died, _notice, _match_over...),
## each stamped with the seconds since recording began.
##
## File (zstd compressed, FileAccess.store_var values in order):
##   MAGIC, FORMAT, header Dictionary {protocol, build, map, map_name,
##   team_size, team_count, team_names, started_at}, then one
##   [seconds: float, method: String, args: Array] per message.
## ReplayPlayer (net/replay_player.gd) reads it back.

const MAGIC := "RRREPLAY"
const FORMAT := 1
const EXTENSION := "rrep"

var path := ""
var count := 0
var _f: FileAccess = null
var _t0 := 0


## Opens a new file in `dir` and writes the header. False on failure.
func open(dir: String, header: Dictionary) -> bool:
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		push_warning("ReplayRecorder: can't make %s" % dir)
		return false
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	path = "%s/replay_%s_%s.%s" % [dir, stamp, str(header.get("map", "match")), EXTENSION]
	_f = FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if _f == null:
		push_warning("ReplayRecorder: can't write %s" % path)
		return false
	_f.store_var(MAGIC)
	_f.store_var(FORMAT)
	_f.store_var(header)
	_t0 = Time.get_ticks_msec()
	return true


func add(method: StringName, args: Array) -> void:
	if _f == null:
		return
	_f.store_var([(Time.get_ticks_msec() - _t0) / 1000.0, String(method), args])
	count += 1


func close() -> void:
	if _f != null:
		_f.close()
	_f = null


## Reads a replay file: {header: Dictionary, messages: Array of
## [seconds, method, args]}, or {} if it isn't a replay this build can read.
static func load_file(file_path: String) -> Dictionary:
	var f := FileAccess.open_compressed(file_path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return {}
	if f.get_var() != MAGIC or int(f.get_var()) != FORMAT:
		return {}
	var header = f.get_var()
	if not header is Dictionary:
		return {}
	var messages: Array = []
	while f.get_position() < f.get_length():
		var m = f.get_var()
		if m is Array and m.size() == 3:
			messages.append(m)
		else:
			break
	f.close()
	return {"header": header, "messages": messages}


## Replay files in `dir`, newest first, as {path, name, bytes}. Empty
## files (a recording still running, or one whose server was killed) are
## left out.
static func list(dir: String) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for name in DirAccess.get_files_at(dir):
		if name.get_extension() == EXTENSION:
			var p := dir + "/" + name
			var f := FileAccess.open(p, FileAccess.READ)
			var bytes := f.get_length() if f != null else 0
			if bytes > 0:
				out.append({"path": p, "name": name, "bytes": bytes})
	out.sort_custom(func(a, b) -> bool: return a.name > b.name)
	return out
