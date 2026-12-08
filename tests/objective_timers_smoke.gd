extends Node
## Headless test for the objective respawn timers on the HUD. Run from the
## project folder:
##   godot --headless --path . res://tests/objective_timers_smoke.tscn
## Relay Prime (5v5): the four major camps' first spawn shows for everyone;
## a camp cleared out of sight stays hidden from the other team while the
## team that cleared it (or saw it fall) gets the timer; Salvage drones and
## the reforming Relay gate show for everyone; the HUD panel draws them; the
## server sends the list in the private state and the client keeps it.
## The Delta (3v3v3): one major camp per team, named by team. The Spire: the
## Spire Beacon only. Prints PASS/FAIL lines; exits 1 on
## any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _prime()
	await _delta()
	await _spire()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _load_match(mode: MatchSetup.Mode, size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)


func _panel() -> ObjectiveTimersPanel:
	for n in get_tree().root.find_children("*", "", true, false):
		if n is ObjectiveTimersPanel:
			return n
	return null


func _champ(team: int, not_this = null) -> Champion:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u != not_this:
			return u
	return null


func _majors() -> Array:
	return Game.map_info.get("camps", []).filter(func(c): return c.is_major)


func _camps_in(list: Array) -> Array:
	return list.filter(func(e): return e["kind"] == "camp")


## Spawns `camp` now and kills every monster, crediting `killer`.
func _clear(camp: JungleCamp, killer) -> void:
	camp._timer = 0.01
	await _frames(3)
	for m in camp.monsters:
		if is_instance_valid(m) and m.alive:
			m.take_damage(999999.0, killer)
	await _frames(1)


func _move(u, p: Vector3) -> void:
	u.global_position = p
	u._last_pos = p
	u.stop()


func _prime() -> void:
	print("\n== Relay Prime")
	await _load_match(MatchSetup.Mode.CLASSIC, 5)
	_check(Game.map_id == MatchSetup.MAP_PRIME, "a 5v5 plays Relay Prime (%s)" % Game.map_id)
	var majors := _majors()
	_check(majors.size() == 4 and majors.all(func(c): return Game.is_team(c.side)), "four major camps, each on a team's side")
	var blue := ObjectiveTimers.known(Game.TEAM_BLUE)
	var red := ObjectiveTimers.known(Game.TEAM_RED)
	_check(_camps_in(blue).size() == 4 and _camps_in(red).size() == 4, "every team knows the first spawn of all four major camps")
	_check(blue.any(func(e): return e["kind"] == "drones"), "the first Salvage drone pack shows")
	var koi := blue.filter(func(e): return e["kind"] == "koi")
	_check(koi.size() == 2 and koi.all(func(e): return e["at"] == 195.0), "both river halves show their first Koi at 3:15")
	_check(blue.any(func(e): return e["kind"] == "gate" and e.at == 1080), "the first Leviathan timer shows 18:00")
	_check(blue[0]["kind"] == "camp" and is_equal_approx(blue[0]["at"], majors[0].data.first_spawn_seconds), "soonest first: camps at their first spawn (%s)" % str(blue[0]))
	var labels := blue.map(func(e): return ObjectiveTimers.label(e, Game.TEAM_BLUE))
	_check(labels.has("Your Hull crawler (power)") and labels.has("Red Hull crawler (signal)"), "camps are named by side and relay cell (%s)" % ", ".join(labels))
	_check(ObjectiveTimers.clock(65.2) == "1:06" and ObjectiveTimers.clock(5.0) == "0:05", "times read m:ss")
	var panel := _panel()
	_check(panel != null and panel.entries().size() == mini(blue.size(), ObjectiveTimersPanel.MAX_ROWS), "the HUD panel shows the timers (%d rows)" % (panel.entries().size() if panel else -1))

	# Everyone far from the camps, so no one sees them by accident.
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			_move(u, Game.map_info[u.team]["fountain"])
	await _frames(3)
	var red_camp: JungleCamp = null
	var blue_camp: JungleCamp = null
	for c in majors:
		if c.side == Game.TEAM_RED and red_camp == null:
			red_camp = c
		elif c.side == Game.TEAM_BLUE and blue_camp == null:
			blue_camp = c
	var red_champ := _champ(Game.TEAM_RED)
	_move(red_champ, red_camp.global_position + Vector3(2, 0, 0))
	await _frames(3)
	await _clear(red_camp, red_champ)
	_check(not red_camp.is_alive(), "red cleared its own crawler")
	var red_back: float = red_camp.known_spawn_at[Game.TEAM_RED]
	_check(red_back > Game.match_time + 100.0, "red knows when it comes back (in %.0f s)" % (red_back - Game.match_time))
	_check(red_camp.known_spawn_at[Game.TEAM_BLUE] < Game.match_time, "blue, who didn't see it, doesn't")
	var red_entry := _camps_in(ObjectiveTimers.known(Game.TEAM_RED)).filter(func(e): return e["side"] == Game.TEAM_RED and e["cell"] == red_camp.cell_kind)
	_check(red_entry.size() == 1, "red's HUD list has the timer")
	var blue_has := _camps_in(ObjectiveTimers.known(Game.TEAM_BLUE)).any(func(e): return e["side"] == Game.TEAM_RED and e["cell"] == red_camp.cell_kind)
	_check(not blue_has, "blue's HUD list leaves it out")
	_move(red_champ, Game.map_info[Game.TEAM_RED]["fountain"])

	# A blue champion watches a minion-less clear of blue's camp (no killer).
	var player: Champion = Game.player
	_move(player, blue_camp.global_position + Vector3(3, 0, 0))
	await _frames(3)
	await _clear(blue_camp, null)
	_check(blue_camp.known_spawn_at[Game.TEAM_BLUE] > Game.match_time + 100.0, "blue saw its camp fall and knows the timer")
	_check(blue_camp.known_spawn_at[Game.TEAM_RED] < Game.match_time, "red, out of sight, doesn't")
	var panel_rows := panel.entries().map(func(e): return ObjectiveTimers.label(e, Game.TEAM_BLUE))
	_check(panel_rows.has("Your Hull crawler (%s)" % blue_camp.cell_kind), "the panel shows it (%s)" % ", ".join(panel_rows))

	# Public timers: the drones and the reforming gate.
	var ts: TeamSystems = Game.team_systems
	ts.gate_state = "reforming"
	ts.gate_reform_at = Game.match_time + 90.0
	for t in Game.teams():
		_check(ObjectiveTimers.known(t).any(func(e): return e["kind"] == "gate"), "%s sees the Relay gate reform timer" % Game.team_name(t))
	ts.drone_timer = -1.0
	_check(not ObjectiveTimers.known(Game.TEAM_BLUE).any(func(e): return e["kind"] == "drones"), "no drone timer while a pack is up")
	ts.drone_timer = 300.0

	print("\n== Online")
	var server := DedicatedServer.new()
	var blue_state: Dictionary = server._private_state(player)
	var red_state: Dictionary = server._private_state(red_champ)
	_check(blue_state.get("objectives", []) == ObjectiveTimers.known(Game.TEAM_BLUE), "the server sends blue its team's timers")
	_check(red_state.get("objectives", []) == ObjectiveTimers.known(Game.TEAM_RED), "and red its own")
	_check(blue_state["objectives"] != red_state["objectives"], "the two teams' lists differ (each saw a different clear)")
	_check(DedicatedServer.PROTOCOL_VERSION >= 26, "protocol bumped (%d)" % DedicatedServer.PROTOCOL_VERSION)
	server.free()
	var puppet := NetChampion.new()
	puppet.team = Game.TEAM_BLUE
	puppet.objective_timers = blue_state["objectives"]
	var p2 := ObjectiveTimersPanel.new()
	p2.champ = puppet
	_check(p2.entries().size() == mini(blue_state["objectives"].size(), ObjectiveTimersPanel.MAX_ROWS), "online, the panel reads the server's list")
	p2.free()
	puppet.free()


func _delta() -> void:
	print("\n== The Delta")
	await _load_match(MatchSetup.Mode.THREE_TEAMS, 3)
	_check(Game.map_id == MatchSetup.MAP_DELTA, "3v3v3 plays The Delta")
	var camps := _camps_in(ObjectiveTimers.known(Game.TEAM_GREEN))
	var sides := camps.map(func(e): return e["side"])
	sides.sort()
	_check(sides == [0, 1, 2], "one major camp per team (%s)" % str(sides))
	var labels := camps.map(func(e): return ObjectiveTimers.label(e, Game.TEAM_GREEN))
	_check(labels.has("Your Hull crawler") and labels.has("Blue Hull crawler") and labels.has("Red Hull crawler"), "named by team, no cell (they alternate) (%s)" % ", ".join(labels))
	var panel := _panel()
	_check(panel != null and not panel.entries().is_empty(), "the HUD panel shows them")


func _spire() -> void:
	print("\n== The Spire")
	await _load_match(MatchSetup.Mode.CLASSIC, 1)
	_check(Game.map_id == MatchSetup.MAP_SPIRE, "a 1v1 plays The Spire (%s)" % Game.map_id)
	var known := ObjectiveTimers.known(Game.TEAM_BLUE)
	_check(known.size() == 1 and known[0]["kind"] == "reactor" and known[0]["name"] == "Spire Beacon", "The Spire's one objective is the Spire Beacon (%s)" % str(known))
	var panel := _panel()
	await _frames(2)
	_check(panel != null and panel.entries().size() == 1, "so the panel shows it")
