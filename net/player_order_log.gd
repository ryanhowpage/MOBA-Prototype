class_name PlayerOrderLog
extends RefCounted
## Server-side receipt log. Inclusion means an order arrived, not that it succeeded.

var path := ""
var _visibility := {}
var _file: FileAccess
var _start_ms := 0
var _flushed_ms := 0
var _seq := 0


static func path_for(replay: String) -> String:
	return replay.get_basename() + ".orders.jsonl"


func open(replay: String, header: Dictionary, event_match: String) -> bool:
	path = path_for(replay)
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		push_warning("Could not open tournament order log for " + replay.get_file())
		return false
	_start_ms = Time.get_ticks_msec()
	_flushed_ms = _start_ms
	_seq = 0
	_file.store_line(JSON.stringify({"type": "header", "version": 1, "replay": replay.get_file(),
		"protocol": header.protocol, "map": header.map, "started_at": header.started_at, "event_match": event_match}))
	_file.flush()
	return true


## Preserve the time of a sampled hidden-to-visible transition. A target
## already in view on the first sample has an unknown reveal time.
func sample_visibility(views: Dictionary, all_units: Dictionary) -> void:
	var sample := {}
	var stamp := Time.get_ticks_msec()
	for team in views:
		if team < 0:
			continue
		var previous: Dictionary = _visibility.get(team, {})
		var current := {}
		for id in all_units:
			current[id] = -1  # known hidden
		for unit in views[team]:
			var id: int = unit.get_meta("net_id")
			var old: int = previous.get(id, -2)  # already visible, onset unknown
			current[id] = stamp if old == -1 else old
		sample[team] = current
	_visibility = sample


func record(peer: int, team: int, seat: int, order: String, args: Dictionary, match_s: float, target_visible = null) -> void:
	var stamp := Time.get_ticks_msec()
	_seq += 1
	var fields := {}
	for key in args:
		var value = args[key]
		if value is Vector2:
			fields[key] = [value.x, value.y] if value.is_finite() else null
		elif value is String:
			fields[key] = value.left(128)
		else:
			fields[key] = value
	var row := {"type": "order", "seq": _seq, "t_ms": stamp - _start_ms,
		"match_s": match_s, "peer": peer, "team": team, "seat": seat, "order": order, "args": fields}
	if target_visible != null:
		row["target_visible"] = target_visible
		var id: int = args.target_id
		var seen: Dictionary = _visibility.get(team, {})
		if not target_visible:
			seen[id] = -1
		elif int(seen.get(id, -2)) >= 0:
			row["target_visible_ms"] = stamp - int(seen[id])
	_file.store_line(JSON.stringify(row))
	if stamp - _flushed_ms >= 1000:
		_file.flush()
		_flushed_ms = stamp


func close() -> void:
	if _file != null:
		_file.close()
		_file = null
