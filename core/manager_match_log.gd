class_name ManagerMatchLog
extends RefCounted
## Server-side record of a Manager Night match (docs/events/manager-night.md):
## the `managers` block of the result file, which the after-match report reads.
## Gold over time, every Voyager kill, team fights with their true odds, neutral
## objectives, structures lost and a row per player.
##
## The world is looked at every SAMPLE seconds; kills, structures and
## objectives come from the simulation's own signals. A team fight is found
## the way tests/bot_sim.gd does it: Voyagers hit by an enemy in the last
## ENGAGED_WINDOW seconds, close to each other. Nothing here depends on what a
## team can see, and no team sheet setting is ever written: only the player's
## name, their lane and whether their Voyager came from their pool.

const VERSION := 1
const SAMPLE := 0.5
const GOLD_EVERY := 30
const ENGAGED_WINDOW := 2.0
const FIGHT_RADIUS := 12.0
## Fighting that starts again this soon and this close is the same fight.
const MERGE_GAP := 4.0
const MERGE_DIST := 20.0
const FIGHT_OBJECTIVE_DIST := 18.0
const SKIRMISH := 3
## How near counts as being at an objective, or with a dying ally.
const NEAR := 16.0
const BEHIND_ODDS := 0.9
const LANES := ["top", "mid", "bottom"]

## _champs[side][seat] = the Voyager.
var _champs: Array = [[], []]
## Voyager instance id -> [side, seat].
var _seat_of := {}
var _due := 0.0
var _gold: Array = []
var _kills: Array = []
## {start, end, pos, joined: [{seat: true}, {seat: true}], deaths, odds, objective}
var _fights: Array = []
var _objectives: Array = []
var _structures: Array = []
## Objectives that are up now: key -> {kind, present}.
var _up := {}


## Call once the match's units exist.
func start() -> void:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team in [0, 1] and u.has_meta("bot_slot"):
			var side: Array = _champs[u.team]
			var seat: int = u.get_meta("bot_slot")
			if side.size() <= seat:
				side.resize(seat + 1)
			side[seat] = u
			_seat_of[u.get_instance_id()] = [u.team, seat]
	_gold.append([0, 0, 0])
	Game.unit_died.connect(_on_unit_died)
	var ts = Game.team_systems
	if ts != null:
		ts.drones_taken.connect(func(team: int, _packs: int) -> void: _close("drones", "drones", team, ts.drone_pit()))
		ts.gate_fight_ended.connect(func(team: int) -> void: _close("gate", "gate", team, ts._gate_pos()))
	var reactor = Game.reactor()
	if reactor != null:
		reactor.captured.connect(func(team: int) -> void: _close("reactor", _reactor_kind(), team, reactor.global_position))


## Call every server frame while the match runs.
func tick(match_time: float) -> void:
	if match_time < _due:
		return
	_due = match_time + SAMPLE
	if match_time >= _gold.size() * GOLD_EVERY:
		_gold.append([_gold.size() * GOLD_EVERY] + _team_gold())
	var living := _living()
	var live := _live_objectives()
	_sample_objectives(live, living)
	_sample_fights(match_time, live, living)


## The finished match's `managers` block.
func finish(match_time: float) -> Dictionary:
	if Game.unit_died.is_connected(_on_unit_died):
		Game.unit_died.disconnect(_on_unit_died)
	var last := roundi(match_time)
	if last > int(_gold[-1][0]):
		_gold.append([last] + _team_gold())
	else:
		_gold[-1] = [_gold[-1][0]] + _team_gold()
	_fights = _fights.filter(_mattered)
	var fights := _fights.map(func(f: Dictionary) -> Dictionary: return {
		"start": _tenth(f.start), "end": _tenth(f.end), "teams": f.joined.map(_sorted_seats),
		"deaths": f.deaths, "odds": f.odds, "objective": f.objective})
	return {"version": VERSION, "gold": _gold, "kills": _kills, "fights": fights,
		"objectives": _objectives, "structures": _structures, "players": [_player_rows(0), _player_rows(1)]}


## Both sides' fight odds around `center`, seeing through fog: [side 0's, side
## 1's]. The same weights as the bots' own judgment (BotAI._odds_at), so a
## bot's choice can be held against the truth. `fighters` count wherever they are.
static func true_odds(center: Vector3, fighters: Array) -> Array:
	var power := [Vector2.ZERO, Vector2.ZERO]
	var minion_weight := BotTuning.get_rules().minion_odds_weight
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or not u.team in [0, 1]:
			continue
		var d: float = Game.flat_dist(u.global_position, center)
		if u.is_champion:
			if d <= FIGHT_RADIUS or u in fighters:
				power[u.team] += BotAI._power(u)
		elif u is Minion:
			if d <= FIGHT_RADIUS:
				power[u.team] += BotAI._power(u) * minion_weight
		elif u is Tower and d <= u.attack_range + u.radius + 1.0:
			power[u.team] += BotAI._power(u)
	return [snappedf(BotAI.fight_odds_from_power(power[0], power[1]), 0.01),
		snappedf(BotAI.fight_odds_from_power(power[1], power[0]), 0.01)]


# ------------------------------------------------------------ sampling

func _living() -> Array:
	var out := []
	for side in _champs:
		for c in side:
			if is_instance_valid(c) and c.alive:
				out.append(c)
	return out


func _team_gold() -> Array:
	return _champs.map(func(side: Array) -> int:
		var sum := 0.0
		for c in side:
			if is_instance_valid(c):
				sum += c.stats.gold_earned
		return int(sum))


static func _reactor_kind() -> String:
	return "beacon" if Game.map_id == MatchSetup.MAP_SPIRE else "reactor"


## Neutral objectives that can be fought for now, as {key, kind, pos}, the
## biggest first. The Salvage Hauler docks in the drone pack's place and
## counts as "drones"; so does a pack's salvage until somebody picks it up.
func _live_objectives() -> Array:
	var out := []
	var ts = Game.team_systems
	if ts != null:
		if ts.gate_state in ["ready", "fight"]:
			var formed: bool = is_instance_valid(ts.beast)
			out.append({"key": "gate", "kind": "gate", "pos": ts.beast.global_position if formed else ts._gate_pos()})
		if ts.drones_alive() > 0 or is_instance_valid(ts.drop):
			out.append({"key": "drones", "kind": "drones", "pos": ts.drone_pit()})
		if is_instance_valid(ts.hauler) and ts.hauler.alive:
			out.append({"key": "hauler", "kind": "drones", "pos": ts.hauler.global_position})
	var reactor = Game.reactor()
	if reactor != null and reactor.state == "ready":
		out.append({"key": "reactor", "kind": _reactor_kind(), "pos": reactor.global_position})
	for camp in Game.map_info.get("camps", []):
		if not is_instance_valid(camp) or _camp_kind(camp) == "":
			continue
		for m in camp.monsters:
			if is_instance_valid(m) and m.alive:
				out.append({"key": camp.get_instance_id(), "kind": _camp_kind(camp), "pos": m.global_position})
				break
	return out


static func _camp_kind(camp) -> String:
	return "koi" if camp is PrismKoiCamp else ("major_camp" if camp.is_major else "")


func _sample_objectives(live: Array, living: Array) -> void:
	var seen := {}
	for o in live:
		seen[o.key] = true
		if not _up.has(o.key):
			_up[o.key] = {"kind": o.kind, "present": [false, false]}
		_mark_present(_up[o.key].present, o.pos, living)
	# Gone without a taker: the salvage ran out of time.
	for key in _up.keys():
		if not seen.has(key):
			_note_objective(_up[key].kind, -1, _up[key].present)
			_up.erase(key)


static func _mark_present(present: Array, pos: Vector3, living: Array) -> void:
	for c in living:
		if not present[c.team] and Game.flat_dist(c.global_position, pos) <= NEAR:
			present[c.team] = true


## The objective `key` was taken by `team` (-1 for nobody) just now.
func _close(key, kind: String, team: int, pos: Vector3) -> void:
	var present: Array = _up.get(key, {}).get("present", [false, false])
	_up.erase(key)
	_mark_present(present, pos, _living())
	_note_objective(kind, team, present)


func _note_objective(kind: String, team: int, present: Array) -> void:
	_objectives.append({"t": _tenth(Game.match_time), "kind": kind,
		"winner": team if team in [0, 1] else null, "present": present})


func _sample_fights(now: float, live: Array, living: Array) -> void:
	var engaged := living.filter(func(c) -> bool:
		for k in c.assist_marks:
			if is_instance_valid(k) and k.team != c.team and now - float(c.assist_marks[k]) <= ENGAGED_WINDOW:
				return true
		return false)
	var seen := {}
	for first in engaged:
		if seen.has(first):
			continue
		# Everyone engaged within reach of someone already in the group.
		var group := [first]
		seen[first] = true
		var i := 0
		while i < group.size():
			for o in engaged:
				if not seen.has(o) and Game.flat_dist(o.global_position, group[i].global_position) <= FIGHT_RADIUS:
					seen[o] = true
					group.append(o)
			i += 1
		if group.all(func(c) -> bool: return c.team == first.team):
			continue
		var center := Vector3.ZERO
		for c in group:
			center += c.global_position
		center /= group.size()
		var near := living.filter(func(c) -> bool: return Game.flat_dist(c.global_position, center) <= FIGHT_RADIUS)
		var fight := _fight_at(now, center)
		if fight.is_empty():
			var blue: int = near.filter(func(c) -> bool: return c.team == 0).size()
			if group.size() < 3 or blue < 2 or near.size() - blue < 2:
				continue
			fight = {"start": now, "joined": [{}, {}], "deaths": [0, 0], "odds": true_odds(center, group), "objective": ""}
			_fights.append(fight)
		fight.end = now
		fight.pos = center
		for c in group + near:
			_join(fight, c)
		if fight.objective == "":
			for o in live:
				if Game.flat_dist(o.pos, center) <= FIGHT_OBJECTIVE_DIST:
					fight.objective = o.kind
					break


## The fight still going on around `pos`, or {}.
func _fight_at(now: float, pos: Vector3) -> Dictionary:
	for i in range(_fights.size() - 1, -1, -1):
		var f: Dictionary = _fights[i]
		if now - f.end <= MERGE_GAP and Game.flat_dist(f.pos, pos) <= MERGE_DIST:
			return f
	return {}


func _join(fight: Dictionary, c) -> void:
	var at: Array = _seat_of[c.get_instance_id()]
	fight.joined[at[0]][at[1]] = true


# ------------------------------------------------------------ deaths

func _on_unit_died(u, killer) -> void:
	if u.is_structure:
		_note_structure(u)
	elif _seat_of.has(u.get_instance_id()):
		_note_kill(u, killer)
	elif u is SalvageHauler:
		_close("hauler", "drones", _team_of(killer), u.global_position)
	elif u is Monster and u.camp is JungleCamp and _camp_kind(u.camp) != "" and not u.camp.is_alive():
		_close(u.camp.get_instance_id(), _camp_kind(u.camp), _team_of(killer), u.global_position)


static func _team_of(unit) -> int:
	return unit.team if is_instance_valid(unit) else -1


func _note_kill(victim, killer) -> void:
	var by = _seat_of.get(killer.get_instance_id()) if is_instance_valid(killer) and killer.team != victim.team else null
	var alone := true
	for c in _champs[victim.team]:
		if c != victim and is_instance_valid(c) and c.alive and Game.flat_dist(c.global_position, victim.global_position) <= NEAR:
			alone = false
	_kills.append({"t": _tenth(Game.match_time), "killer": by.duplicate() if by != null else null,
		"victim": _seat_of[victim.get_instance_id()].duplicate(), "alone": alone})
	var fight := _fight_at(Game.match_time, victim.global_position)
	if not fight.is_empty():
		_join(fight, victim)
		fight.deaths[victim.team] += 1
		fight.end = Game.match_time


func _note_structure(u) -> void:
	var kind := "core" if u is CoreStructure else ("gate" if u is LaneGate else ("tower" if u is Tower else ""))
	if kind == "" or not u.team in [0, 1]:
		return
	_structures.append({"t": _tenth(Game.match_time), "owner": u.team, "kind": kind, "lane": _lane_of(u)})


## "top", "mid" or "bottom"; "" for the core and the towers guarding it.
static func _lane_of(u) -> String:
	for i in mini(Game.lanes.size(), LANES.size()):
		var lane: Lane = Game.lanes[i]
		if u in lane.structures[u.team] or (u is Tower and is_instance_valid(u.ruin) and u.ruin.lane == lane):
			return LANES[i]
	return ""


# ------------------------------------------------------------ the block

func _player_rows(side: int) -> Array:
	var out := []
	var sheet := BotSheet.for_team(side)
	for seat in _champs[side].size():
		var c = _champs[side][seat]
		if not is_instance_valid(c):
			continue
		var id: String = c.data.resource_path.get_file().get_basename()
		var player: Dictionary = sheet.players[seat] if sheet != null and seat < sheet.players.size() else {}
		var joined := _fights.filter(func(f: Dictionary) -> bool: return f.joined[side].has(seat))
		var behind := joined.filter(func(f: Dictionary) -> bool: return f.odds[side] < BEHIND_ODDS)
		out.append({"seat": seat, "name": player.get("name", ""), "voyager": id, "lane": player.get("lane", ""),
			"cs": c.cs + c.stats.monsters, "kills": c.kills, "deaths": c.deaths, "assists": c.assists,
			"gold": int(c.stats.gold_earned), "damage": roundi(c.stats.damage_to_champions_total()),
			"wards": c.stats.wards_placed,
			"deaths_alone": _kills.filter(func(k: Dictionary) -> bool: return k.alone and k.victim == [side, seat]).size(),
			"fights": joined.size(), "fights_behind": behind.size(),
			"fights_behind_lost": behind.filter(func(f: Dictionary) -> bool: return f.deaths[side] > f.deaths[1 - side]).size(),
			"from_pool": sheet != null and id in sheet.pool_for(seat)})
	return out


## Trading shots two against two is laning. A fight counts once somebody dies
## in it, or with SKIRMISH or more a side.
static func _mattered(fight: Dictionary) -> bool:
	return fight.deaths[0] + fight.deaths[1] > 0 or mini(fight.joined[0].size(), fight.joined[1].size()) >= SKIRMISH


static func _sorted_seats(seats: Dictionary) -> Array:
	var out := seats.keys()
	out.sort()
	return out


static func _tenth(seconds: float) -> float:
	return snappedf(seconds, 0.1)
