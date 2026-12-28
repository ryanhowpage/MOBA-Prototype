class_name BroadcastStats
extends RefCounted
## The numbers behind the Relay Spectator's stats graphics (ui/stats_band.gd),
## read from the Voyagers on screen and what the server adds for spectators
## (WatchFeed.stats). Read-only.

## The gold graph's names for the moments in MatchStory, short enough to stand
## beside a point.
const SHORT := {"tower": "First Tower", "core": "Core Destroyed", "Relay Leviathan": "Leviathan"}
## Moments named on one graph, the most telling first.
const MOST_NAMED := 4


## {net id: [kinetic, energy, true]} dealt to enemy Voyagers. Empty with a
## server too old to send it.
static func damage(stats: Dictionary) -> Dictionary:
	var out := {}
	var sent: PackedInt32Array = stats.get("damage", PackedInt32Array())
	for i in range(0, sent.size() - 3, 4):
		out[sent[i]] = [sent[i + 1], sent[i + 2], sent[i + 3]]
	return out


## One row per Voyager, in the order given: {champ, name, voyager, team, level,
## kills, deaths, assists, cs, gold, types, damage, share (of the team's
## damage), part (of the team's kills), team_kills}.
static func players(voyagers: Array, stats: Dictionary) -> Array:
	var dealt := damage(stats)
	var kills := {}
	var hurt := {}
	var out := []
	for c in voyagers:
		var types: Array = dealt.get(c.get_meta("net_id", 0), [0, 0, 0])
		var total: int = types[0] + types[1] + types[2]
		kills[c.team] = int(kills.get(c.team, 0)) + c.kills
		hurt[c.team] = int(hurt.get(c.team, 0)) + total
		out.append({"champ": c, "name": c.player_name if str(c.player_name) != "" else c.unit_name, "voyager": c.unit_name,
			"team": c.team, "level": c.level, "kills": c.kills, "deaths": c.deaths, "assists": c.assists, "cs": c.cs,
			"gold": Scoreboard.net_worth(c), "types": types, "damage": total})
	for r in out:
		r.team_kills = kills[r.team]
		r.part = minf(1.0, float(r.kills + r.assists) / r.team_kills) if r.team_kills > 0 else 0.0
		r.share = float(r.damage) / hurt[r.team] if hurt[r.team] > 0 else 0.0
	return out


## {team: {kills, gold, towers, damage, objectives}}.
static func teams(rows: Array, stats: Dictionary) -> Dictionary:
	var out := {}
	for t in Scoreboard.display_teams():
		out[t] = {"kills": 0, "gold": 0, "damage": 0,
			"towers": int(stats.get("towers", [0, 0, 0])[t]), "objectives": int(stats.get("objectives", [0, 0, 0])[t])}
	for r in rows:
		if out.has(r.team):
			for key in ["kills", "gold", "damage"]:
				out[r.team][key] += r[key]
	return out


## {team: [gold per MatchStats.GOLD_GROUPS]} for the teams in play. Empty with
## a server or replay too old to have it.
static func gold_sources(stats: Dictionary) -> Dictionary:
	var out := {}
	var sent: PackedInt32Array = stats.get("sources", PackedInt32Array())
	var groups := MatchStats.GOLD_GROUPS.size()
	if sent.size() == groups * 3:
		for t in Scoreboard.display_teams():
			out[t] = Array(sent.slice(t * groups, (t + 1) * groups))
	return out


## Gold over the whole match as [[match second, {team: gold}]]: the server's
## samples up to where this client's own begin, then those.
static func gold_history(stats: Dictionary, own: Array) -> Array:
	var from: float = own[0][0] if not own.is_empty() else INF
	var out := []
	var samples: Dictionary = stats.get("samples", {})
	var numbers := samples.keys()
	numbers.sort()
	for i in numbers:
		var at: float = i * MatchStory.GOLD_EVERY
		if at < from:
			var row := {}
			for t in Scoreboard.display_teams():
				row[t] = int(samples[i][t])
			out.append([at, row])
	return out + own


## What a moment is called on the graph.
static func moment_text(m: Array) -> String:
	if m[2] == "fight":
		return "%d For %d Fight" % [m[3], m[4]]
	return SHORT.get(m[2], str(m[2]))


## The moments worth naming, in order of time: cores and the Leviathan first,
## then one-sided fights, the first tower and the rest.
static func best_moments(stats: Dictionary, most := MOST_NAMED) -> Array:
	var weight := func(m: Array) -> float:
		match str(m[2]):
			"core":
				return 9.0
			"Relay Leviathan":
				return 8.0
			"fight":
				return 3.0 + m[3] - m[4]
			"tower":
				return 5.0
		return 2.0
	var list: Array = stats.get("moments", []).duplicate()
	list.sort_custom(func(a: Array, b: Array) -> bool:
		var wa: float = weight.call(a)
		var wb: float = weight.call(b)
		return a[0] > b[0] if is_equal_approx(wa, wb) else wa > wb)
	list = list.slice(0, most)
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return list


## The one line on a Player Card: the most telling thing about row `r`.
static func player_line(r: Dictionary, rows: Array, team_name: String) -> String:
	var took_part: int = r.kills + r.assists
	if r.team_kills >= 4 and r.part >= 0.7:
		return "In on %d of %s's %d kills" % [took_part, team_name, r.team_kills]
	for q in [["damage", "Most damage in the match"], ["gold", "Most gold in the match"], ["kills", "Most kills in the match"], ["cs", "Most CS in the match"]]:
		if r[q[0]] > 0 and rows.all(func(o: Dictionary) -> bool: return o == r or o[q[0]] < r[q[0]]):
			return q[1]
	if r.deaths == 0 and took_part >= 3:
		return "%d takedowns without dying" % took_part
	if r.team_kills > 0 and took_part > 0:
		return "In on %d of %s's %d kills" % [took_part, team_name, r.team_kills]
	return "%s of %s's damage" % [percent(r.share), team_name] if r.damage > 0 else ""


static func percent(v: float) -> String:
	return "%d%%" % roundi(v * 100.0)


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
