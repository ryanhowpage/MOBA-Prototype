class_name MatchEconomyLog
extends RefCounted
## Server-side economy record for match result files: when each player got
## each item, their gold earned at every whole minute, and whether a person
## played the seat. Sampled once a second, so several buys in one second share
## its time. Items are logged when they appear in the inventory (a completed
## item shows up when its recipe finishes); sells and used-up components are
## not logged.

const SAMPLE_SECONDS := 1.0

## instance id -> {"held": {item id: count}, "buys": [[seconds, id]], "gold": [earned at minute 1, 2, ...], "human": bool}
var _players := {}
var _due := 0.0
var _last_time := -1.0


func reset() -> void:
	_players.clear()
	_due = 0.0
	_last_time = -1.0


## Call every server frame while a match runs.
func tick(units: Array, match_time: float) -> void:
	if match_time + 0.001 < _last_time:
		reset()  # a new match started
	_last_time = match_time
	if match_time < _due:
		return
	_due = match_time + SAMPLE_SECONDS
	for u in units:
		if is_instance_valid(u) and u.is_champion:
			_sample(u, match_time)


func _sample(c, match_time: float) -> void:
	var key: int = c.get_instance_id()
	if not _players.has(key):
		_players[key] = {"held": {}, "buys": [], "gold": [], "human": false}
	var p: Dictionary = _players[key]
	if c.has_meta("human_peer"):
		p.human = true
	var now := holdings(c)
	var held: Dictionary = p.held
	for id in now:
		for _n in maxi(0, int(now[id]) - int(held.get(id, 0))):
			p.buys.append([snappedf(match_time, 1.0), id])
	p.held = now
	var gold: Array = p.gold
	var earned: int = int(c.stats.gold_earned) if c.stats != null else 0
	while gold.size() < int(match_time / 60.0):
		gold.append(earned)


static func holdings(c) -> Dictionary:
	var out := {}
	var inv = c.inventory
	if inv == null:
		return out
	for i in inv.slots.size():
		var it = inv.slots[i]
		if it != null:
			out[it.id] = int(out.get(it.id, 0)) + maxi(1, inv.count_at(i))
	if inv.ward != null:
		out[inv.ward.id] = int(out.get(inv.ward.id, 0)) + 1
	return out


## Adds "buys", "gold_by_minute" and "played_by_person" to result rows, matched
## by the row's "id" (the champion's net id).
func annotate(rows: Array, units: Array) -> void:
	var by_net := {}
	for u in units:
		if is_instance_valid(u) and u.is_champion and u.has_meta("net_id"):
			by_net[u.get_meta("net_id")] = u
	for row in rows:
		var c = by_net.get(row.get("id"))
		if c == null:
			continue
		var p: Dictionary = _players.get(c.get_instance_id(), {})
		row["buys"] = p.get("buys", []).duplicate(true)
		row["gold_by_minute"] = p.get("gold", []).duplicate()
		row["played_by_person"] = bool(p.get("human", false)) or c.has_meta("human_peer")
