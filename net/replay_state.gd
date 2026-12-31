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
# Immutable entries shared by checkpoints. Times exclude match pauses.
var standing := []
var rubble := {}


func _remember_effects(batch: Array) -> void:
	var now := _active_time()
	for i in range(standing.size() - 1, -1, -1):
		if standing[i].end <= now:
			standing.remove_at(i)
	for fx in batch:
		if not fx is Dictionary:
			continue
		match fx.get("k", ""):
			"effect_end":
				for i in standing.size():
					if standing[i].fx.get("eid") == fx.eid:
						standing.remove_at(i)
						break
			"beam":
				# The middle bend consumes the first matching lens, just as on screen.
				var pts: Array = fx.get("pts", [])
				if pts.size() >= 6:
					for i in standing.size():
						var lens: Dictionary = standing[i].fx
						if lens.k == "lens" and lens.team == fx.team and Vector2(lens.x, lens.z).distance_to(Vector2(pts[2], pts[3])) <= 1.0:
							standing.remove_at(i)
							break
			"ev":
				if fx.get("e") == "passive" and fx.get("pe") in ["belt_lend", "belt_grow", "belt_break"]:
					_remember_belt(fx, now)
				# Someone took the crate or debris, or pulled it away.
				if fx.get("e", "") == "pickup":
					_forget_standing("pick", [fx.get("pid", 0)])
			"mirror":
				# A refresh sends the same id again; "ev" lists the ones it replaced.
				_forget_standing("mirror", [fx.get("id", 0)] + fx.get("ev", []))
				_stand(fx, now, float(fx.get("dur", 0.0)))
			"pick":
				# Its "dur" already counts the fall.
				_stand(fx, now, float(fx.get("dur", 0.0)))
			"corridor":
				_stand(fx, now, INF if fx.get("until_end", false) else float(fx.dur))
			"lens", "field", "storm", "cons", "trail", "line", "dome", "area", "planet", "tangle":
				_stand(fx, now, float(fx.get("dur", 5.0 if fx.k == "lens" else 0.0)) + float(fx.get("delay", 0.0)))


## Keep belt events on the same pause-aware clock as other lasting FX.
## Clipped events already have a remaining duration when unpacked.
func _remember_belt(fx: Dictionary, now: float) -> void:
	var life := float(fx.get("dur", 0.0))
	if fx.pe == "belt_break":
		if not fx.has("dur"):
			life = preload("res://data/oort.tres").passive.regrow_time
			# Breaks on the expanded ring expire with it, never as small seeds.
			for entry in standing:
				if entry.fx.get("u") == fx.u and entry.fx.get("pe") == "belt_grow":
					life = entry.end - now
					break
	else:
		# A new loan or ring replaces the old one.
		_forget_belt(fx.u, fx.pe)
	_stand(fx, now, life)


func _forget_belt(id: int, which := "") -> void:
	for i in range(standing.size() - 1, -1, -1):
		var fx: Dictionary = standing[i].fx
		if fx.get("u") == id and fx.get("pe") in ["belt_lend", "belt_grow", "belt_break"]:
			if which == "" or fx.pe == which:
				standing.remove_at(i)


func _stand(fx: Dictionary, now: float, life: float) -> void:
	if life > 0.0:
		standing.append({"fx": fx, "start": now, "end": now + life})


func _forget_standing(kind: String, ids: Array) -> void:
	for i in range(standing.size() - 1, -1, -1):
		var fx: Dictionary = standing[i].fx
		if fx.k == kind and ids.has(fx.get("id", 0)):
			standing.remove_at(i)


## Only the outstanding portion of each recorded message. Never edit a
## recording or a checkpoint shared with the indexing thread.
func remaining_effects() -> Array:
	var out := []
	var now := _active_time()
	for entry in standing:
		if entry.end <= now:
			continue
		var fx: Dictionary = entry.fx.duplicate()
		var age: float = now - entry.start
		if fx.has("delay"):
			fx.delay = maxf(0.0, fx.delay - age)
		if fx.k == "pick":
			fx.dur = entry.end - now
			if fx.has("homing_left"):
				fx.homing_left = maxf(0.0, fx.homing_left - age)
		elif fx.k == "corridor":
			fx.dur = maxf(0.0, fx.dur - age)
		elif fx.k != "area":
			fx.dur = entry.end - now - float(fx.get("delay", 0.0))
		if fx.has("fu"):
			fx.fu = maxf(0.0, fx.fu - age)
			if fx.fu == 0.0:
				fx.erase("fol")
		out.append(fx)
	return out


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
			standing.clear()
			rubble.clear()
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
				if d.get("kind", "") in ["tower", "gate", "core"]:
					rubble.erase(Vector2(d.x, d.z))
		"_died":
			var victim: Dictionary = units.get(args[0], {})
			if victim.get("kind") == "champion":
				_forget_belt(args[0])
			if victim.get("kind", "") in ["tower", "gate", "core"]:
				rubble[Vector2(victim.x, victim.z)] = victim
		"_effects":
			if args[0] is Array:
				_remember_effects(args[0])
		"_gone":
			for id in args[0]:
				if units.get(id, {}).get("kind") == "champion":
					_forget_belt(id)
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
	s.standing = standing.duplicate()
	s.rubble = rubble.duplicate()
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
		"tick": tick, "time": time, "match": match_seconds,
		"effects": remaining_effects(), "rubble": rubble}


## The reverse of pack(), or null when `d` isn't one.
static func unpack(d: Dictionary) -> ReplayState:
	if not (d.get("units") is Array and d.get("rows") is Array and d.get("roster") is Array \
			and d.get("props") is Dictionary and d.get("watch") is Dictionary):
		return null
	var s := ReplayState.new()
	s.time = float(d.get("time", 0.0))
	s._remember_effects(d.get("effects", []))
	s.rubble = d.get("rubble", {}).duplicate()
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
