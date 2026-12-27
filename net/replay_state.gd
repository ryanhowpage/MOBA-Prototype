class_name ReplayState
extends RefCounted
## A match's whole picture at one moment of a recording (net/replay.gd):
## every unit with its newest row, the roster, the map props and the watch
## state. Recorded messages are changes, so jumping to another moment starts
## from a saved picture before it and applies() what came after. Data only:
## it never touches the match on screen, so it can run on a worker thread.
## ReplayPlayer and TopPlays use it; ClientWorld.rewind_to() shows one.

## net id -> the unit's _spawn description.
var units := {}
## net id -> the active time its description was sent (its time bars, such
## as a ward's, count from there).
var spawned_at := {}
## net id -> its newest whole snapshot row (DedicatedServer.unpack_rows).
var rows := {}
var roster: Array = []
var props := {}
var watch := {}
var tick := 0
## Seconds into the recording.
var time := 0.0
## The match clock at `time`.
var match_seconds := 0.0
var over := false
var paused := false
var _pause_start := 0.0
var _pause_seconds := 0.0
## When each Voyager recalling now started to, in seconds.
var recalls := {}


## state_at() can land between messages, including in the middle of a pause.
func _active_time() -> float:
	return (_pause_start if paused else time) - _pause_seconds


## Applies one recorded message, [seconds, method, args].
func apply(m: Array) -> void:
	var args: Array = m[2]
	time = float(m[0])
	match String(m[1]):
		"_welcome":
			units.clear()
			spawned_at.clear()
			rows.clear()
			roster = []
			props = {}
			watch = {}
			tick = 0
			over = false
			recalls = {}
		"_lobby":
			var on := bool(args[0].get("comp", {}).get("paused", false))
			if on and not paused:
				_pause_start = time
			elif paused and not on:
				_pause_seconds += time - _pause_start
			paused = on
		"_spawn":
			for d in args[0]:
				units[d.id] = d
				spawned_at[d.id] = _active_time()
		"_gone":
			for id in args[0]:
				units.erase(id)
				spawned_at.erase(id)
				rows.erase(id)
				recalls.erase(id)
		"_snapshot":
			tick = args[0]
			for r in DedicatedServer.unpack_rows(args[1], rows):
				if int(r[6]) & DedicatedServer.FLAG_RECALLING == 0:
					recalls.erase(r[0])
				elif not recalls.has(r[0]):
					recalls[r[0]] = _active_time()
		"_roster":
			roster = DedicatedServer.merge_roster(roster, args[0])
		"_props":
			props = args[0]
		"_watch":
			watch = WatchFeed.carry(watch, args[0])
			match_seconds = float(watch.get("match_time", match_seconds))
		"_match_over":
			over = true


## A copy to carry on from. Descriptions, rows and states are replaced whole
## when they change, never edited, so the copies share them.
func copy() -> ReplayState:
	var s := ReplayState.new()
	s.units = units.duplicate()
	s.spawned_at = spawned_at.duplicate()
	s.rows = rows.duplicate()
	s.roster = roster
	s.props = props
	s.watch = watch
	s.tick = tick
	s.time = time
	s.match_seconds = match_seconds
	s.over = over
	s.paused = paused
	s._pause_start = _pause_start
	s._pause_seconds = _pause_seconds
	s.recalls = recalls.duplicate()
	return s


## The units as _spawn descriptions for this moment: where each one is now,
## with its time bars run down since it was first described.
func spawns() -> Array:
	var out := []
	var active := _active_time()
	for id in units:
		var d: Dictionary = units[id].duplicate()
		var row: Array = rows.get(id, [])
		if not row.is_empty():
			d.x = row[1]
			d.z = row[2]
		var age := active - float(spawned_at.get(id, active))
		if float(d.get("life", -1.0)) > 0.0:
			d.life = maxf(0.1, float(d.life) - age)
		if float(d.get("rl", -1.0)) >= 0.0:
			d.rl = float(d.rl) - age if float(d.rl) > age else -1.0
		if recalls.has(id):
			d.recalling = active - float(recalls[id])
		out.append(d)
	return out


## For sending or saving (TopPlays): plain values, without the units' ages.
func pack() -> Dictionary:
	return {"units": spawns(), "rows": rows.values(), "roster": roster, "props": props, "watch": watch,
		"tick": tick, "time": time, "match": match_seconds}


## The reverse of pack(), or null when `d` isn't one.
static func unpack(d: Dictionary) -> ReplayState:
	if not (d.get("units") is Array and d.get("rows") is Array and d.get("roster") is Array \
			and d.get("props") is Dictionary and d.get("watch") is Dictionary):
		return null
	var s := ReplayState.new()
	s.time = float(d.get("time", 0.0))
	for u in d.units:
		s.units[u.id] = u
		s.spawned_at[u.id] = s.time
	for r in d.rows:
		s.rows[r[0]] = r
	s.roster = d.roster
	s.props = d.props
	s.watch = d.watch
	s.tick = int(d.get("tick", 0))
	s.match_seconds = float(d.get("match", 0.0))
	return s
