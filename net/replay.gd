class_name ReplayRecorder
extends RefCounted
## Writes one match's replay (net/dedicated_server.gd records with --record).
## A replay is what a spectator is sent (every unit, no fog), as a list of
## the same messages the client already understands (_lobby, _welcome,
## _spawn, _snapshot, _effects, _roster, _died, _notice, _match_over...),
## each stamped with the seconds since recording began.
##
## File: plain FileAccess.store_var values in order, MAGIC, FORMAT, the
## header Dictionary {protocol, build, map, map_name, team_size, team_count,
## team_names, started_at}, then chunks. A chunk is a Dictionary {size,
## data}: `data` is a zstd-compressed var_to_bytes of an Array of
## [seconds: float, method: String, args: Array] messages, `size` its
## uncompressed length. A chunk is written and flushed every
## CHUNK_SECONDS, so a server that's killed mid-match still leaves a
## replay up to its last few seconds.
## ReplayPlayer (net/replay_player.gd) reads it back.

const MAGIC := "RRREPLAY"
const FORMAT := 2
const EXTENSION := "rrep"
const CHUNK_SECONDS := 5.0

var path := ""
var count := 0
var _f: FileAccess = null
var _t0 := 0
var _chunk: Array = []
var _chunk_at := 0.0


## Opens a new file in `dir` and writes the header. False on failure.
func open(dir: String, header: Dictionary, port := 0) -> bool:
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		push_warning("ReplayRecorder: can't make %s" % dir)
		return false
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	var stem := "%s/replay_%s_%s" % [dir, stamp, str(header.get("map", "match"))]
	if port > 0:
		stem += "-%d" % port
	path = "%s.%s" % [stem, EXTENSION]
	var collision := 2
	while FileAccess.file_exists(path):
		path = "%s-%d.%s" % [stem, collision, EXTENSION]
		collision += 1
	_f = FileAccess.open(path, FileAccess.WRITE)
	if _f == null:
		push_warning("ReplayRecorder: can't write %s" % path)
		return false
	_f.store_var(MAGIC)
	_f.store_var(FORMAT)
	_f.store_var(header)
	_f.flush()
	_t0 = Time.get_ticks_msec()
	_chunk = []
	_chunk_at = 0.0
	return true


func add(method: StringName, args: Array) -> void:
	if _f == null:
		return
	var t := (Time.get_ticks_msec() - _t0) / 1000.0
	_chunk.append([t, String(method), args])
	count += 1
	if t - _chunk_at >= CHUNK_SECONDS:
		_write_chunk()
		_chunk_at = t


func close() -> void:
	if _f != null:
		_write_chunk()
		_f.close()
	_f = null


func _write_chunk() -> void:
	if _chunk.is_empty() or _f == null:
		return
	var raw := var_to_bytes(_chunk)
	_f.store_var({"size": raw.size(), "data": raw.compress(FileAccess.COMPRESSION_ZSTD)})
	_f.flush()
	_chunk = []


## Reads a replay file: {header: Dictionary, messages: Array of
## [seconds, method, args]}, or {} if it isn't a replay this build can read.
## A file cut off mid-chunk (its server was killed) reads up to the last
## whole chunk.
static func load_file(file_path: String) -> Dictionary:
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null or f.get_length() < 8:
		return {}
	if f.get_var() != MAGIC or int(f.get_var()) != FORMAT:
		return {}
	var header = f.get_var()
	if not header is Dictionary:
		return {}
	var messages: Array = []
	while f.get_position() < f.get_length():
		var c = f.get_var()
		if not (c is Dictionary and c.has("size") and c.get("data") is PackedByteArray):
			break
		var raw: PackedByteArray = c.data.decompress(int(c.size), FileAccess.COMPRESSION_ZSTD)
		var list = bytes_to_var(raw) if raw.size() == int(c.size) else null
		if not list is Array:
			break
		for m in list:
			if m is Array and m.size() == 3:
				messages.append(m)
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
