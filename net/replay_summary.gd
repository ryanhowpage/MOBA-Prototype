class_name ReplaySummary
extends RefCounted
## What a list of replays shows about each file without playing it: the header
## (map, teams, build, when) and, from the end of the recording, how long the
## match was and who won. Reading one unpacks only its last few chunks.

## A delayed viewer can extend the results phase by up to ten minutes.
## Retain only offsets so the extra window does not pin compressed snapshots.
const LAST_CHUNKS := 24 + int(600.0 / ReplayRecorder.CHUNK_SECONDS)


## The file's header with "seconds", "winner" (-1: the recording stopped before
## the end) and "kills" (one count per team) added, or {} if it isn't a replay
## this build can read.
static func read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var out := _header(f)
	if out.is_empty():
		return {}
	var offsets: Array[int] = []
	while f.get_position() < f.get_length():
		var offset := f.get_position()
		var c = f.get_var()
		if not ReplayRecorder.valid_chunk(c):
			break
		offsets.append(offset)
		if offsets.size() > LAST_CHUNKS:
			offsets.pop_front()
	out.merge({"seconds": 0.0, "winner": -1, "kills": []}, true)
	offsets.reverse()
	for offset in offsets:
		f.seek(offset)
		var c = f.get_var()
		if not ReplayRecorder.valid_chunk(c):
			continue
		var raw: PackedByteArray = c.data.decompress(c.size, FileAccess.COMPRESSION_ZSTD)
		var list = bytes_to_var(raw) if raw.size() == c.size else null
		if not list is Array:
			continue
		for i in range(list.size() - 1, -1, -1):
			var m = list[i]
			if not (m is Array and m.size() == 3 and m[2] is Array):
				continue
			if out.seconds == 0.0:
				out.seconds = float(m[0])
			if m[1] == "_match_over" and m[2].size() >= 4 and m[2][1] is Array:
				out.seconds = float(m[2][3])
				out.winner = int(m[2][0])
				out.kills = _kills(m[2][1], int(out.get("team_count", 2)))
				return out
	return out


## Just the header, or {}.
static func header(path: String) -> Dictionary:
	return _header(FileAccess.open(path, FileAccess.READ))


static func _header(f: FileAccess) -> Dictionary:
	if f == null or f.get_length() < 8 or f.get_var() != ReplayRecorder.MAGIC or f.get_var() != ReplayRecorder.FORMAT:
		return {}
	var h = f.get_var()
	return h if h is Dictionary else {}


static func _kills(rows: Array, teams: int) -> Array:
	var out := []
	out.resize(clampi(teams, 2, 3))
	out.fill(0)
	for r in rows:
		if r is Dictionary and int(r.get("team", -1)) in range(out.size()):
			out[int(r.team)] += int(r.get("kills", 0))
	return out
