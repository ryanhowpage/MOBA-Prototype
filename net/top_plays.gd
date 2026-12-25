class_name TopPlays
extends RefCounted
## Picks a match's best moments from its recording (net/replay.gd) and packs
## them as clips. Feed it every message in order with the ReplayState after it
## (watch()), then ask for the best() ones. Data only, so it runs on a worker
## thread: on the server when a match ends (DedicatedServer) and in the replay
## player (ReplayPlayer).
##
## A play is a Dictionary: {title, detail, champ (net id), name, player,
## data (the Voyager's resource path), team, kills, clock (match seconds),
## at, from, to (seconds into the recording), x, z (where), units (the net ids
## in the fight), score}.
##
## What counts: kills in quick succession, being outnumbered, finishing on low
## health, ending a bounty, wiping out a team, and the fight that ended the
## match. A real player's play beats a bot's equal one.

const COUNT := 3
## A run of kills needs each one within this of the last (MatchStats).
const CHAIN := MatchStats.MULTI_KILL_WINDOW
## Kills this close together, whoever got them, are one team fight.
const FIGHT_GAP := 7.0
## How far around a kill counts as the same fight, in meters.
const NEAR := 14.0
## Seconds a death takes at most to reach the snapshots.
const JUST_DIED := 0.5
const LEAD := 5.0
const TAIL := 2.5
const MAX_SECONDS := 14.0
const MAX_RUN_SECONDS := 30.0
## Kills this near the final result belong to the fight that won it.
const ENDING := 45.0
const LOW_HEALTH := 0.2
## Score for 1, 2, 3, 4 and 5 kills in a row.
const KILL_POINTS := [0.0, 10.0, 28.0, 60.0, 100.0, 150.0]
const NAMES := ["", "Solo Kill", "Double Kill", "Triple Kill", "Quadra Kill", "Penta Kill"]
## What a clip carries. Notices and the result stay out: they'd write over
## the results screen the clip plays on.
const CLIP_METHODS := ["_spawn", "_gone", "_snapshot", "_roster", "_effects", "_died", "_props", "_watch"]

## One entry per Voyager killed by an enemy: {at, clock, by, team, victim,
## victim_team, shutdown, hp, allies, enemies, x, z, wiped, units}.
var kills: Array = []
var _over_at := -1.0
var _winner := -1
var _dead := {}


## Notes `m`, a message that `state` has already applied.
func watch(m: Array, state: ReplayState) -> void:
	match String(m[1]):
		"_welcome":
			kills.clear()
			_dead.clear()
			_over_at = -1.0
		"_match_over":
			_over_at = float(m[0])
			_winner = int(m[2][0])
		"_died":
			_note_death(float(m[0]), m[2], state)


func _note_death(at: float, args: Array, state: ReplayState) -> void:
	var victim: Dictionary = state.units.get(args[0], {})
	if victim.get("kind", "") != "champion":
		return
	_dead[args[0]] = at
	var by := int(args[1])
	var killer: Dictionary = state.units.get(by, {})
	# A pet's kill is its owner's.
	if killer.get("kind", "") == "pet":
		by = int(killer.get("owner", 0))
		killer = state.units.get(by, {})
	if killer.get("kind", "") != "champion" or killer.team == victim.team:
		return
	var row: Array = state.rows.get(by, [])
	var spot: Array = state.rows.get(args[0], row)
	if row.is_empty() or spot.is_empty():
		return
	var center := Vector2(spot[1], spot[2])
	var allies := 0
	var enemies := 1
	var wiped := true
	var units := [by, args[0]]
	for id in state.units:
		var d: Dictionary = state.units[id]
		if d.kind != "champion" or id == by or id == args[0]:
			continue
		var r: Array = state.rows.get(id, [])
		# Someone who just died still counts as alive in the last snapshot.
		var alive: bool = not r.is_empty() and int(r[6]) & DedicatedServer.FLAG_ALIVE != 0 and at - float(_dead.get(id, -INF)) > JUST_DIED
		if d.team == victim.team and alive:
			wiped = false
		if not alive or Vector2(r[1], r[2]).distance_to(center) > NEAR:
			continue
		units.append(id)
		if d.team == killer.team:
			allies += 1
		else:
			enemies += 1
	var player := str(killer.get("ign", ""))
	for entry in state.roster:
		if entry.size() > 14 and entry[0] == by:
			player = str(entry[14]) # Empty means a bot took the seat.
			break
	var alive_now := int(row[6]) & DedicatedServer.FLAG_ALIVE != 0
	kills.append({"at": at, "clock": state.match_seconds, "by": by, "team": int(killer.team), "victim": int(args[0]),
		"victim_team": int(victim.team), "shutdown": int(args[2]), "hp": float(row[4]) / maxf(1.0, float(row[5])) if alive_now else 0.0,
		"allies": allies, "enemies": enemies, "x": center.x, "z": center.y, "wiped": wiped, "units": units,
		"name": str(killer.name), "player": player, "data": str(killer.get("data", ""))})


## The best plays, best first, none of them overlapping.
func best(count := COUNT) -> Array:
	var found := _runs()
	found.append_array(_fights())
	var out := []
	while out.size() < count:
		var pick := {}
		var top := 0.0
		for p in found:
			if out.any(func(o: Dictionary) -> bool: return p.from < o.to and o.from < p.to):
				continue
			# A second play by the same Voyager has to be clearly better.
			var worth: float = p.score * (0.7 if out.any(func(o: Dictionary) -> bool: return o.champ == p.champ) else 1.0)
			if worth > top:
				top = worth
				pick = p
		if pick.is_empty():
			break
		out.append(pick)
	return out


## Every Voyager's runs of kills.
func _runs() -> Array:
	var open := {}
	var runs := []
	for k in kills:
		var run: Array = open.get(k.by, [])
		if run.is_empty() or k.at - run.back().at > CHAIN or k.player != run.back().player:
			run = []
			open[k.by] = run
			runs.append(run)
		run.append(k)
	return runs.map(_run_play)


## Retry an oversized run without its earliest kill, including all scoring
## and marker calculations. Team fights use a different scoring rule.
func shorter_run(play: Dictionary) -> Dictionary:
	if play.kills <= 1 or play.title not in NAMES:
		return {}
	var run := kills.filter(func(k: Dictionary) -> bool:
		return k.by == play.champ and k.player == play.player and k.at >= play.at and k.at <= play.to)
	return _run_play(run.slice(1, play.kills)) if run.size() >= play.kills else {}


func _run_play(run: Array) -> Dictionary:
	var last: Dictionary = run.back()
	var end := _clip_end(last.at)
	var start := 0
	while start < run.size() - 1 and end - run[start].at > MAX_RUN_SECONDS:
		start += 1
	if start > 0:
		run = run.slice(start)
	var first: Dictionary = run[0]
	var n := run.size()
	var score: float = KILL_POINTS[mini(n, 5)]
	var notes := []
	var odds := 0
	var facing := 0
	var helpers := 0
	var bounty := 0
	for k in run:
		if k.enemies - k.allies - 1 > odds:
			facing = k.enemies
			helpers = k.allies
			odds = facing - helpers - 1
		bounty += k.shutdown
	if odds > 0:
		score += 14.0 * odds
		notes.append("Won A %d On %d" % [helpers + 1, facing])
	if last.wiped:
		score += 25.0
		notes.append("Wiped Out The Team")
	if last.hp > 0.0 and last.hp <= LOW_HEALTH:
		score += 12.0
		notes.append("Survived On %d%% Health" % maxi(1, roundi(last.hp * 100.0)))
	if bounty > 0:
		score += minf(20.0, bounty / 25.0)
		notes.append("Ended A %d Gold Bounty" % bounty)
	var limit := MAX_RUN_SECONDS if end - first.at > MAX_SECONDS else MAX_SECONDS
	return _play(run, NAMES[mini(n, 5)], notes, score, first, limit)


## Fights where one team came out ahead, for matches decided by teamwork
## rather than one Voyager's run.
func _fights() -> Array:
	var fights := []
	var fight := []
	for k in kills:
		if not fight.is_empty() and k.at - fight.back().at > FIGHT_GAP:
			fights.append(fight)
			fight = []
		fight.append(k)
	if not fight.is_empty():
		fights.append(fight)
	var out := []
	for f in fights:
		var by_team := {}
		for k in f:
			by_team[k.team] = by_team.get(k.team, 0) + 1
		var winner: int = by_team.keys()[0]
		for t in by_team:
			if by_team[t] > by_team[winner]:
				winner = t
		var won: int = by_team[winner]
		var lost: int = f.filter(func(k: Dictionary) -> bool: return k.victim_team == winner).size()
		if won < 3 or won - lost < 2:
			continue
		var mine: Array = f.filter(func(k: Dictionary) -> bool: return k.team == winner)
		# Whoever got the most of them stands for the team.
		var star: Dictionary = mine[0]
		var most := 0
		for k in mine:
			var n: int = mine.filter(func(o: Dictionary) -> bool: return o.by == k.by).size()
			if n > most:
				most = n
				star = k
		var notes := ["Won The Fight %d To %d" % [won, lost]]
		var score := 9.0 * won - 4.0 * lost
		if mine.back().wiped:
			score += 25.0
			notes.append("Wiped Out The Team")
		out.append(_play(mine, "Team Fight", notes, score, star))
	return out


func _clip_end(at: float) -> float:
	return minf(at + TAIL, _over_at) if _over_at >= 0.0 else at + TAIL


func _play(run: Array, title: String, notes: Array, score: float, star: Dictionary, limit := MAX_SECONDS) -> Dictionary:
	var last: Dictionary = run.back()
	if _over_at >= 0.0 and _winner == int(star.team) and _over_at - last.at <= ENDING:
		score += 12.0
		notes.append("Won The Match")
	if star.player != "":
		score *= 1.3
	var to := _clip_end(last.at)
	var from := maxf(0.0, maxf(float(run[0].at) - LEAD, to - limit))
	var units := {}
	for k in run:
		for id in k.units:
			units[id] = true
	return {"title": title, "detail": ", ".join(notes.slice(0, 2)), "champ": star.by, "name": star.name, "player": star.player,
		"data": star.data, "team": star.team, "kills": run.size(), "clock": float(run[0].clock), "at": float(run[0].at),
		"from": from, "to": to, "x": last.x, "z": last.z, "units": units.keys(), "score": score}


# ----------------------------------------------------------------- clips

## One play as bytes: the match as it was when the clip starts, then the
## messages up to its end. The size to unpack it with comes first.
static func pack(play: Dictionary, state: ReplayState, messages: Array) -> PackedByteArray:
	var list := []
	for i in range(ReplayPlayer.first_after(messages, state.time), ReplayPlayer.first_after(messages, play.to)):
		if String(messages[i][1]) in CLIP_METHODS:
			list.append(messages[i])
	var raw := var_to_bytes({"play": play, "state": state.pack(), "messages": list, "rate": ReplayPlayer.tick_rate(list)})
	var out := PackedByteArray()
	out.resize(4)
	out.encode_u32(0, raw.size())
	out.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD))
	return out


## The reverse of pack(): {play, state: ReplayState, messages, rate}, or {}.
static func unpack(bytes: PackedByteArray) -> Dictionary:
	var raw_size := bytes.decode_u32(0) if bytes.size() > 4 else 0
	if raw_size <= 0 or raw_size > RefereeTimeline.MAX_RAW:
		return {}
	var raw := bytes.slice(4).decompress(raw_size, FileAccess.COMPRESSION_ZSTD)
	var d = bytes_to_var(raw) if raw.size() == raw_size else null
	if not (d is Dictionary and d.get("play") is Dictionary and d.get("state") is Dictionary and d.get("messages") is Array):
		return {}
	var state := ReplayState.unpack(d.state)
	if state == null:
		return {}
	return {"play": d.play, "state": state, "messages": d.messages, "rate": float(d.get("rate", 60.0))}
