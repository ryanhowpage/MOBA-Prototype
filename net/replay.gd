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

var path := "" # final name for match history, order logs and sidecars
var writing_path := ""
var count := 0
var _f: FileAccess = null
var _t0 := 0
var _chunk: Array = []
var _chunk_at := 0.0
# Only tournament recordings carry optional seek checkpoints. Older readers
# ignore extra chunk keys. Keep offsets in memory, not a second match copy.
var _timeline: RefereeTimeline
var _seed := {}
var _starts := PackedFloat64Array()
var _offsets := PackedInt64Array()
var duration := 0.0
## Follows the match for its Top Plays (servers).
var reel: TopPlaysReel = null


func enable_seeking() -> void:
	_timeline = RefereeTimeline.new()
	_seed = _timeline.checkpoint()


func chunk_at(seconds: float) -> PackedByteArray:
	if _timeline == null or _f == null or not is_finite(seconds) or seconds < 0 or seconds > duration:
		return PackedByteArray()
	var block: Dictionary
	if seconds >= _chunk_at and not _chunk.is_empty():
		# A referee can inspect even the first few seconds without flushing
		# or moving the recorder's write cursor.
		var raw := var_to_bytes(_chunk)
		if raw.size() > RefereeTimeline.MAX_RAW:
			return PackedByteArray()
		block = {"size": raw.size(), "data": raw.compress(FileAccess.COMPRESSION_ZSTD),
			"seed": _seed, "start": _chunk_at, "end": duration}
	elif not _offsets.is_empty():
		var i := maxi(0, _starts.bsearch(seconds, false) - 1)
		var reader := FileAccess.open(writing_path, FileAccess.READ)
		if reader == null:
			return PackedByteArray()
		reader.seek(_offsets[i])
		var stored = reader.get_var()
		reader.close()
		if not stored is Dictionary:
			return PackedByteArray()
		block = stored
	else:
		return PackedByteArray()
	var packet := var_to_bytes(block)
	return packet if packet.size() <= RefereeTimeline.MAX_PACKET else PackedByteArray()


## Opens a new file in `dir` and writes the header. False on failure.
func open(dir: String, header: Dictionary, port := 0, staged := false) -> bool:
	if DirAccess.make_dir_recursive_absolute(dir) != OK and not DirAccess.dir_exists_absolute(dir):
		push_warning("ReplayRecorder: can't make %s" % dir)
		return false
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "-")
	var stem := "%s/replay_%s_%s" % [dir, stamp, str(header.get("map", "match"))]
	if port > 0:
		stem += "-%d" % port
	path = "%s.%s" % [stem, EXTENSION]
	var collision := 2
	while FileAccess.file_exists(path) or FileAccess.file_exists(path + ".part"):
		path = "%s-%d.%s" % [stem, collision, EXTENSION]
		collision += 1
	writing_path = path + ".part" if staged else path
	_f = FileAccess.open(writing_path, FileAccess.WRITE)
	if _f == null:
		push_warning("ReplayRecorder: can't write %s" % path)
		return false
	_f.store_var(MAGIC)
	_f.store_var(FORMAT)
	_f.store_var(header)
	_f.flush()
	_timeline = null
	_seed = {}
	_starts.clear()
	_offsets.clear()
	duration = 0.0
	_t0 = Time.get_ticks_msec()
	if reel != null:
		reel.mark(_f.get_position())
	_chunk = []
	_chunk_at = 0.0
	return true


func add(method: StringName, args: Array) -> void:
	if _f == null:
		return
	var t := (Time.get_ticks_msec() - _t0) / 1000.0
	duration = t
	_chunk.append([t, String(method), args])
	if _timeline != null:
		_timeline.apply(_chunk.back())
	if reel != null:
		reel.watch(_chunk.back())
	count += 1
	if t - _chunk_at >= CHUNK_SECONDS:
		_write_chunk()
		_chunk_at = t


## Writes what's still in memory, so the file can be read up to now.
func flush() -> void:
	_write_chunk()
	_chunk_at = duration


func close() -> void:
	if _f != null:
		_write_chunk()
		_f.close()
		if writing_path != path:
			publish(writing_path)
	_f = null


static func publish(part: String) -> void:
	var final := part.trim_suffix(".part")
	if FileAccess.file_exists(final) or DirAccess.rename_absolute(part, final) != OK:
		push_warning("Could not publish recording: " + part)


## Extra match processes share the directory. Leave recent writes alone.
static func recover(dir: String, now := int(Time.get_unix_time_from_system())) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for name in DirAccess.get_files_at(dir):
		if not name.begins_with("replay_") or not (name.ends_with(".rrep.part") or name.ends_with(".dlog.part")):
			continue
		var part := dir.path_join(name)
		var modified := FileAccess.get_modified_time(part)
		if modified > 0 and now - modified >= 600 and not FileAccess.file_exists(part.trim_suffix(".part")):
			publish(part)


func _write_chunk() -> void:
	if _chunk.is_empty() or _f == null:
		return
	var raw := var_to_bytes(_chunk)
	var block := {"size": raw.size(), "data": raw.compress(FileAccess.COMPRESSION_ZSTD)}
	if _timeline != null:
		_starts.append(_chunk_at)
		_offsets.append(_f.get_position())
		block.merge({"seed": _seed, "start": _chunk_at, "end": duration})
		_seed = _timeline.checkpoint()
	_f.store_var(block)
	_f.flush()
	_chunk = []
	if reel != null:
		reel.mark(_f.get_position())


## Reads a replay file: {header: Dictionary, messages: Array of
## [seconds, method, args]}, or {} if it isn't a replay this build can read.
## A file cut off mid-chunk (its server was killed) reads up to the last
## whole chunk.
static func load_file(file_path: String) -> Dictionary:
	var messages: Array = []
	var header := read(file_path, func(list: Array) -> bool:
		messages.append_array(list)
		return true)
	return {} if header.is_empty() else {"header": header, "messages": messages}


static func valid_chunk(c: Variant) -> bool:
	return c is Dictionary and c.get("size") is int and c.size > 0 and c.size <= RefereeTimeline.MAX_RAW \
		and c.get("data") is PackedByteArray


## Goes through a replay file one chunk at a time, calling `each` with every
## chunk's messages until it returns false, and returns the header ({} if this
## build can't read the file). Only one chunk is in memory at once. `from` is
## the byte a chunk starts at, to skip those before it.
static func read(file_path: String, each: Callable, from := 0) -> Dictionary:
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null or f.get_length() < 8:
		return {}
	if f.get_var() != MAGIC or int(f.get_var()) != FORMAT:
		return {}
	var header = f.get_var()
	if not header is Dictionary:
		return {}
	if from > f.get_position():
		f.seek(from)
	while f.get_position() < f.get_length():
		var c = f.get_var()
		if not valid_chunk(c):
			break
		var raw: PackedByteArray = c.data.decompress(c.size, FileAccess.COMPRESSION_ZSTD)
		var list = bytes_to_var(raw) if raw.size() == c.size else null
		if not list is Array:
			break
		if not each.call(list.filter(func(m) -> bool: return m is Array and m.size() == 3)):
			break
	f.close()
	return header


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


## Moves one replay file to the Recycle Bin, where a player can get it back.
## True if it's gone, also when it already was. False if it's still there
## (another program has it open) or isn't a replay.
static func move_to_trash(file_path: String) -> bool:
	if file_path.get_extension() != EXTENSION:
		return false
	if not FileAccess.file_exists(file_path):
		return true
	return OS.move_to_trash(ProjectSettings.globalize_path(file_path)) == OK and not FileAccess.file_exists(file_path)
