class_name WatchFeed
extends RefCounted
## What the server adds to the spectators' state (DedicatedServer._watch_state)
## for a broadcast: every Voyager's ability cooldowns and when the neutral
## objectives come back. Players never get either. Recordings carry them too.

const KEYS := ["Q", "W", "E", "R"]
## Ticks between two of these. A multiple of RECORD_EVERY and PRIVATE_EVERY, so
## the recorder gets them too. Viewers count down by themselves in between.
const EVERY := 12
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
