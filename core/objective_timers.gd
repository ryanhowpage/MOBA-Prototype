class_name ObjectiveTimers
extends RefCounted
## Respawn timers for the neutral objectives a team can know about: the
## major jungle camps, the Salvage drone pack, the Relay gate creature and
## The Delta's capture reactor.
## Read by the HUD (ui/objective_timers_panel.gd); online the server sends
## each player their team's list in the private state.
##
## Fog of war: a major camp's timer is known to a team only if that team
## cleared it or saw it cleared (JungleCamp.known_spawn_at). The first spawn
## is on a fixed clock, so everyone knows it. Drone and gate events are
## announced to every team, so those timers are public.
##
## Each entry is a plain dictionary, so it can go over the wire as it is:
## {"kind": "camp" | "drones" | "gate" | "lane_gate" | "reactor", "side": the camp's team side (-1 if
## none), "name": the camp's display name, "cell": the relay cell it drops
## ("" if none or it alternates), "at": the match second it comes back}.


## Timers `team` knows about that are still counting down, soonest first.
## Times are whole seconds so the list only changes when something happens.
static func known(team: int) -> Array:
	var out := []
	if not Game.is_team(team):
		return out
	for camp in Game.map_info.get("camps", []):
		if not is_instance_valid(camp) or (not camp.is_major and not camp is PrismKoiCamp) or camp.data == null:
			continue
		var at: float = camp.known_spawn_at[team]
		if at > Game.match_time and not camp.is_alive():
			var name: String = camp.data.display_name
			if camp is PrismKoiCamp:
				name += " (upper river)" if camp.position.x < 0 else " (lower river)"
			out.append({"kind": "koi" if camp is PrismKoiCamp else "camp", "side": camp.side, "name": name,
				"cell": "" if camp.alternate_cells else camp.cell_kind, "at": ceilf(at)})
	var reactor := Game.reactor()
	if reactor != null and reactor.state != "ready":
		out.append({"kind": "reactor", "side": -1, "name": reactor.rules.display_name, "cell": "", "at": ceilf(reactor.opens_at)})
	# Gates that stand again (The Spire). Everyone sees one fall.
	for lane in Game.lanes:
		for t in Game.teams():
			if lane.gate_back_at[t] > Game.match_time and not Game.in_overtime():
				out.append({"kind": "lane_gate", "side": t, "name": "Your Gate" if t == team else "Enemy Gate", "cell": "", "at": ceilf(lane.gate_back_at[t])})
	var ts = Game.team_systems
	if ts != null:
		if ts.jammers_enabled and Game.match_time >= Jammer.RULES.active_at - Jammer.RULES.warning_seconds and Game.match_time < Jammer.RULES.active_at:
			for t in 2:
				out.append({"kind": "jammer", "side": t, "name": "Your Jammer" if t == team else "Enemy Jammer", "cell": "", "at": Jammer.RULES.active_at})
		if ts.drone_timer > 0.0 and ts.drone_timer < INF:
			if ts.hauler_unlocked:
				out.append({"kind": "hauler", "side": -1, "name": "Salvage Hauler", "cell": "", "at": ceilf(Game.match_time + ts.drone_timer)})
			else:
				out.append({"kind": "drones", "side": -1, "name": "Salvage drones", "cell": "", "at": ceilf(Game.match_time + ts.drone_timer)})
		if ts.gate_state == "closed" and Game.match_time < TeamSystems.GATE_FIRST_SPAWN:
			out.append({"kind": "gate", "side": -1, "name": "Relay Leviathan", "cell": "", "at": TeamSystems.GATE_FIRST_SPAWN})
		if ts.gate_state == "fight" and ts.gate_fight_ends_at > Game.match_time:
			out.append({"kind": "gate", "side": -1, "name": "Leviathan fight ends", "cell": "", "at": ceilf(ts.gate_fight_ends_at)})
		if ts.gate_state == "reforming" and ts.gate_reform_at > Game.match_time:
			out.append({"kind": "gate", "side": -1, "name": "Relay gate", "cell": "", "at": ceilf(ts.gate_reform_at)})
	out.sort_custom(func(a, b): return a["at"] < b["at"])
	return out


## What the HUD calls an entry, as seen by `viewer`: "Your Hull crawler
## (power)", "Red Hull crawler (signal)", "Salvage drones", "Relay gate".
static func label(e: Dictionary, viewer: int) -> String:
	if str(e.get("kind", "")) != "camp":
		return str(e.get("name", ""))
	var side: int = int(e.get("side", -1))
	var who := "Your" if side == viewer else Game.team_name(side)
	var s := "%s %s" % [who, e.get("name", "camp")]
	if str(e.get("cell", "")) != "":
		s += " (%s)" % e["cell"]
	return s


## "1:05" for 65 seconds.
static func clock(seconds: float) -> String:
	var t := maxi(0, ceili(seconds))
	return "%d:%02d" % [t / 60, t % 60]
