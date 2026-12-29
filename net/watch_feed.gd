class_name WatchFeed
extends RefCounted
## What the server adds to the spectators' state (DedicatedServer._watch_state)
## for a broadcast: every Voyager's ability cooldowns, when the neutral
## objectives come back and the numbers for the stats graphics. Players never
## get any of it. Recordings carry them too.

const KEYS := ["Q", "W", "E", "R"]
## Ticks between two of these. A multiple of RECORD_EVERY and PRIVATE_EVERY, so
## the recorder gets them too. Viewers count down by themselves in between.
const EVERY := 12
## Ticks between two looks at the numbers behind the broadcast graphics.
const STATS_EVERY := EVERY * 5
## Gold samples (MatchStory) in one of them: the whole match goes round and
## round in pieces, so whoever joins late has it all within a minute.
const GOLD_PIECE := 16
## Sent in place of hundredths of a second for an ability with no rank yet.
const UNLEARNED := -1


## [net id, then hundredths of a second left for Q, W, E and R] per Voyager.
static func cooldowns(ids: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for id in ids:
		out.append(id)
		for key in KEYS:
			out.append(_left(ids[id], key))
	return out


## `now` (a _watch message) with the newest cooldowns and objectives from
## `before`, since only some messages carry them. "cooldowns_at" is the match
## second the cooldowns were read.
static func carry(before: Dictionary, now: Dictionary) -> Dictionary:
	var out := now.duplicate()
	if now.has("cooldowns"):
		out.cooldowns_at = now.get("match_time", 0.0)
	elif before.has("cooldowns"):
		out.cooldowns = before.cooldowns
		out.cooldowns_at = before.cooldowns_at
	if not now.has("objectives") and before.has("objectives"):
		out.objectives = before.objectives
	if now.has("stats"):
		out.stats = merge_stats(before.get("stats", {}), now.stats)
	elif before.has("stats"):
		out.stats = before.stats
	return out


## The numbers behind the broadcast graphics (ui/broadcast_stats.gd):
##   damage: [net id, kinetic, energy, true] per Voyager, to enemy Voyagers
##   towers, objectives, moments: see MatchStory
##   cores, reactors: The Delta's cores destroyed and Reactor captures per team
##   out_at, rebuilt, ordnance: see MatchStory
##   sources: gold per MatchStats.GOLD_GROUPS for each of the three teams in turn
##   gold_from, gold: the piece of the gold samples for `turn`, three per sample
static func stats(ids: Dictionary, turn: int, cores: Array, reactors: Array) -> Dictionary:
	var damage := PackedInt32Array()
	for id in ids:
		if ids[id].stats != null:
			damage.append(id)
			for v in ids[id].stats.damage_to_champions:
				damage.append(roundi(v))
	var story := Game.story
	var groups := MatchStats.GOLD_GROUPS.size()
	var sources := PackedInt32Array()
	sources.resize(groups * 3)
	for id in ids:
		if ids[id].stats != null and Game.is_team(ids[id].team):
			var paid := MatchStats.gold_groups(ids[id].stats.gold_by_source)
			for i in groups:
				sources[ids[id].team * groups + i] += roundi(paid[i])
	var pieces := maxi(1, ceili(story.gold.size() / float(GOLD_PIECE)))
	var from := (turn % pieces) * GOLD_PIECE
	var gold := PackedInt32Array()
	for row in story.gold.slice(from, from + GOLD_PIECE):
		gold.append_array(PackedInt32Array(row))
	return {"damage": damage, "towers": story.towers.duplicate(), "objectives": story.objectives.duplicate(),
		"moments": story.moments.duplicate(), "cores": cores.duplicate(), "reactors": reactors.duplicate(),
		"out_at": story.out_at.duplicate(), "rebuilt": story.rebuilt.duplicate(), "ordnance": story.ordnance.duplicate(true),
		"sources": sources, "gold_from": from, "gold": gold}


## `now` (a "stats" part) with every gold sample so far in "samples": {number:
## [gold per team]}.
static func merge_stats(before: Dictionary, now: Dictionary) -> Dictionary:
	var out := now.duplicate()
	var samples: Dictionary = now.get("samples", before.get("samples", {})).duplicate()
	var gold: PackedInt32Array = now.get("gold", PackedInt32Array())
	for i in gold.size() / 3:
		samples[int(now.get("gold_from", 0)) + i] = [gold[i * 3], gold[i * 3 + 1], gold[i * 3 + 2]]
	out.samples = samples
	return out


static func _left(c, key: String) -> int:
	if not c.abilities.has(key):
		return 0
	if int(c.ranks.get(key, 0)) <= 0:
		return UNLEARNED
	if c.abilities[key].charges > 1 and int(c.charges.get(key, 0)) > 0:
		return 0
	return ceili(float(c.cooldowns.get(key, 0.0)) * 100.0)


## {net id: {key: the match second it is ready, or UNLEARNED}}.
static func read_cooldowns(sent: PackedInt32Array, now: float) -> Dictionary:
	var out := {}
	var step := KEYS.size() + 1
	for at in range(0, sent.size() - step + 1, step):
		var row := {}
		for i in KEYS.size():
			var left := sent[at + 1 + i]
			row[KEYS[i]] = float(UNLEARNED) if left == UNLEARNED else now + left / 100.0
		out[sent[at]] = row
	return out


## The neutral objectives, as viewers of every team see them: [name, the match
## second it comes back, or 0 when it is up], in a fixed order.
static func objectives() -> Array:
	var out := []
	var ts = Game.team_systems
	if ts != null and ts.gate_state != "off":
		var at := 0.0
		if ts.gate_state == "closed":
			at = TeamSystems.GATE_FIRST_SPAWN
		elif ts.gate_state == "reforming":
			at = ts.gate_reform_at
		out.append(["Relay Leviathan", ceilf(at)])
	if ts != null and ts.drone_timer < INF:
		out.append(["Salvage Hauler" if ts.hauler_unlocked else "Salvage Drones",
			ceilf(Game.match_time + ts.drone_timer) if ts.drone_timer > 0.0 else 0.0])
	var reactor := Game.reactor()
	if reactor != null:
		out.append([reactor.rules.display_name, 0.0 if reactor.state == "ready" else ceilf(reactor.opens_at)])
	# Each half of the river has its own: the soonest one counts.
	var koi := INF
	var koi_name := ""
	for camp in Game.map_info.get("camps", []):
		if is_instance_valid(camp) and camp is PrismKoiCamp and camp.data != null:
			koi_name = camp.data.display_name
			koi = minf(koi, 0.0 if camp.is_alive() else ceilf(Game.match_time + camp.time_to_spawn()))
	if koi < INF:
		out.append([koi_name, koi])
	return out
