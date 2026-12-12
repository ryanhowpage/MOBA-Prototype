class_name RefereeTimeline
extends RefCounted
## Isolated spectator state. Never dispatch recorded RPCs to the live client.
## Snapshot packets are deltas, so every seek starts from a chunk checkpoint.

const MAX_RAW := 4194304
const MAX_PACKET := 524288
var units := {}
var rows := {}
var effects := []
var match_seconds := 0.0
var start := 0.0
var end := 0.0
var _seed := {}
var _messages := []
var _next := 0
var _time := -1.0


func apply(message: Array) -> void:
	var args: Array = message[2]
	match message[1]:
		"_spawn":
			for d in args[0]:
				units[d.id] = {"team": d.team, "kind": d.kind, "name": d.name, "ign": d.get("ign", "")}
		"_gone":
			for id in args[0]:
				units.erase(id)
				rows.erase(id)
		"_snapshot":
			DedicatedServer.unpack_rows(args[1], rows)
		"_watch":
			match_seconds = args[0].get("match_time", match_seconds)
		"_effects":
			for fx in args[0]:
				if fx.has("x") and fx.has("z"):
					effects.append([message[0], fx])
			_expire(message[0])


func _expire(t: float) -> void:
	while not effects.is_empty() and float(effects.front()[0]) < t - 0.6:
		effects.pop_front()


func checkpoint() -> Dictionary:
	var raw := var_to_bytes([units, rows, effects, match_seconds])
	return {"size": raw.size(), "data": raw.compress(FileAccess.COMPRESSION_ZSTD)}


static func decode(block: Dictionary) -> Array:
	var length := int(block.get("size", 0))
	if length <= 0 or length > MAX_RAW or not block.get("data") is PackedByteArray:
		return []
	var raw: PackedByteArray = block.data.decompress(length, FileAccess.COMPRESSION_ZSTD)
	var decoded = bytes_to_var(raw) if raw.size() == length else null
	return decoded if decoded is Array else []


func load_chunk(packet: PackedByteArray) -> bool:
	if packet.is_empty() or packet.size() > MAX_PACKET:
		return false
	var block = bytes_to_var(packet)
	if not block is Dictionary or not block.has("seed"):
		return false
	var baseline := decode(block.seed)
	var messages := decode(block)
	if baseline.size() != 4 or messages.is_empty():
		return false
	_seed = {"units": baseline[0], "rows": baseline[1], "effects": baseline[2], "clock": baseline[3]}
	_messages = messages
	start = block.start
	end = block.end
	_time = -1.0
	return true


func seek(t: float) -> void:
	if _messages.is_empty():
		return
	if _time < 0.0 or t < _time:
		units = _seed.units.duplicate()
		rows = _seed.rows.duplicate()
		effects = _seed.effects.duplicate()
		match_seconds = _seed.clock
		_next = 0
	_time = t
	while _next < _messages.size() and float(_messages[_next][0]) <= t:
		apply(_messages[_next])
		_next += 1
	_expire(t)
