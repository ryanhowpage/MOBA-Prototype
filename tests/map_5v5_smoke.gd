extends Node
## Headless test for the 5v5 three-lane map. Run from the project folder:
##   godot --headless --path . res://tests/map_5v5_smoke.tscn
## Starts a 5v5 match and checks the layout (three lanes, towers, gates, core
## towers, pits, sixteen jungle camps), that waves walk all three lanes and
## bots spread across them, that jungle camps spawn, fight back, leash home
## and pay gold, and that structure gating works (gate after inner tower,
## core towers after any gate, core after both core towers, super minions
## behind a fallen gate). Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 8.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


## True when every monster in camp `c` is alive, at home, full health and
## not walking back from a pull.
func _camp_untouched(c) -> bool:
	for m in c.monsters:
		if not (is_instance_valid(m) and m.alive) or m.is_resetting() or m.hp < m.max_hp \
				or Game.flat_dist(m.global_position, m.home) > 1.0:
			return false
	return true


## Waits on the match clock. A real-time timer lets a busy machine run fewer
## game seconds than asked, so waves and monsters would still be on their way.
func _wait(game_seconds: float) -> void:
	var until := Game.match_time + game_seconds
	while Game.match_time < until:
		await get_tree().process_frame


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame

	print("\n== Layout")
	_check(Game.lanes.size() == 3, "three lanes (%d)" % Game.lanes.size())
	var champs := _units(func(u): return u.is_champion)
	_check(champs.size() == 10, "ten Voyagers (%d)" % champs.size())
	for l in Game.lanes:
		for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
			var s: Array = l.structures[t]
			_check(s.size() == 4 and s[0] is Tower and s[1] is Tower and s[2] is Tower and s[3] is LaneGate, "%s lane: %s has three towers and a gate" % [l.name, _tn(t)])
			_check(s.size() == 4 and s[0].targetable and not s[1].targetable and not s[2].targetable and not s[3].targetable, "%s lane: only %s outer tower can be hit at the start" % [l.name, _tn(t)])
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var info: Dictionary = Game.map_info[t]
		_check(info["core_towers"].size() == 2, "%s has two core towers" % _tn(t))
		_check(not info["core"].targetable and not info["core_towers"][0].targetable, "%s core and core towers start protected" % _tn(t))
	var pits: Dictionary = Game.map_info["pits"]
	_check(pits.has("salvage") and pits.has("relay"), "both objective pits exist")
	var river_off: float = absf(pits["salvage"].x - pits["salvage"].z) + absf(pits["relay"].x - pits["relay"].z)
	_check(river_off < 0.01 and pits["salvage"].distance_to(pits["relay"]) > 30.0, "pits sit on the river, on opposite sides of the map")
	var camps: Array = Game.map_info["camps"].filter(func(c): return not c is PrismKoiCamp)
	var majors := camps.filter(func(c): return c.is_major).size()
	var layout: MapLayout = Game.map_info["layout"]
	var extra := layout.extra_camps.size() * 2
	_check(camps.size() == 16 + extra and majors == 4 and extra == 6, "16 jungle camps plus %d in the strips outside the side lanes, 4 of them major (%d, %d)" % [extra, camps.size(), majors])
	# Every quadrant (split by the river x = z and the middle lane x = -z) gets
	# 3 + 1, plus its strip camps; each team's quadrants mirror the other's.
	var quads := {}
	for c in camps:
		var p: Vector3 = c.global_position
		var key := "%s%s" % ["B" if p.x - p.z < 0 else "R", "T" if p.x + p.z < 0 else "D"]
		quads[key] = quads.get(key, 0) + 1
	_check(quads.size() == 4 and quads.get("BT", 0) == quads.get("RD", -1) and quads.get("BD", 0) == quads.get("RT", -1) and quads.values().all(func(n): return n >= 4), "four quadrants with four camps each plus strip camps, mirrored between the teams %s" % str(quads))
	var clear := true
	for c in camps:
		for l in Game.lanes:
			if l.distance_to(c.global_position) < l.width * 0.5 + 2.0:
				clear = false
	_check(clear, "no camp sits on a lane")

	Engine.time_scale = SPEED
	print("\n== Waves and bots")
	await _wait(38.0)
	# Base teleport lands only on planted Signal Cell beacons, and there are
	# none this early, so bots walk to their lanes.
	_check(Game.team_systems.teleports_done == 0, "no beacons yet: bots walk to their lanes instead of teleporting (%d teleports)" % Game.team_systems.teleports_done)
	for l in Game.lanes:
		for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
			var furthest := 0.0
			for m in _units(func(u): return u is Minion and u.team == t and u.lane == l):
				furthest = maxf(furthest, l.team_progress(t, m.global_position))
			_check(furthest > 20.0, "%s lane: %s minions walk the lane (furthest %.0f m of %.0f)" % [l.name, _tn(t), furthest, l.length()])
	# Sample for 20 s: a bot can be dead or recalling at any one moment.
	var used := [{}, {}]
	for i in 5:
		await _wait(4.0)
		for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
			for c in _units(func(u): return u.is_champion and u.team == t and not u.is_player and u.alive):
				var l = Game.nearest_lane(c.global_position)
				if l != null and l.distance_to(c.global_position) < 8.0:
					used[t][l.name] = true
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		_check(used[t].size() == 3, "%s bots are spread over all three lanes %s" % [_tn(t), str(used[t].keys())])
	for u in Game.units:
		if is_instance_valid(u) and u.alive:
			var p: Vector3 = u.global_position
			if absf(p.x) > Game.map_half.x + 0.01 or absf(p.z) > Game.map_half.y + 0.01 or not is_finite(u.hp):
				_check(false, "%s is off the map or has broken health" % u.unit_name)

	print("\n== Jungle")
	await _wait(35.0)  # Past the major camps' first spawn at 1:30.
	# A jungle bot may already have cleared one (its respawn timer is running).
	var all_up := camps.all(func(c): return c.is_alive() or c.time_to_spawn() > 0.0)
	_check(all_up, "every camp has spawned by 1:35")
	var player: Champion = Game.player
	var camp: JungleCamp = null
	# Pick an untouched minor camp: a jungle bot may be fighting another one,
	# and a monster walking home after a pull ignores our attacks.
	for c in camps:
		if not c.is_major and c.is_alive() and _camp_untouched(c) and (camp == null or c.global_position.x - c.global_position.z < 0):
			camp = c
	_check(camp != null, "an untouched minor camp is up")
	if camp == null:
		return
	var mon: Monster = camp.monsters[0]
	player.global_position = mon.home + Vector3(2.0, 0, 0)
	player._last_pos = player.global_position
	# Let the fog of war catch up with the teleport before ordering the attack.
	await get_tree().process_frame
	await get_tree().process_frame
	player.order_attack(mon)
	# Up to 4 game seconds: a slow machine runs fewer frames per second.
	var hit_by := Game.match_time + 4.0
	while mon.hp >= mon.max_hp and Game.match_time < hit_by:
		await get_tree().process_frame
	_check(mon.hp < mon.max_hp, "the player's attacks hurt a monster (%.0f / %.0f)" % [mon.hp, mon.max_hp])
	var mates_aggro := true
	for m in camp.monsters:
		if is_instance_valid(m) and m.alive and m.attack_target != player:
			mates_aggro = false
	_check(mates_aggro, "the whole camp turns on the player")
	# Walk away: the monsters give up at the leash and heal on the way home.
	player.stop()
	player.order_move(mon.home + Vector3(0, 0, 25.0).rotated(Vector3.UP, 0.0) * (1.0 if mon.home.z < 0 else -1.0))
	await _wait(8.0)
	_check(is_instance_valid(mon) and mon.alive and Game.flat_dist(mon.global_position, mon.home) < 1.0 and mon.hp >= mon.max_hp - 1.0, "monsters leash home and heal (%.1f m away, %.0f hp)" % [Game.flat_dist(mon.global_position, mon.home), mon.hp])
	var gold_before := player.gold
	for m in camp.monsters:
		if is_instance_valid(m) and m.alive:
			m.take_damage(99999.0, player)
	# Bot routes can leave different minor camps untouched. Scrap scouts have
	# a shorter respawn. Check the exact delay before the next frame ticks it.
	var delay := camp.time_to_spawn()
	_check(not camp.is_alive() and delay > 0.0 and is_equal_approx(delay, camp.data.respawn_seconds),
			"%s respawn in %.1f s (expected %.1f s)" % [camp.data.display_name, delay, camp.data.respawn_seconds])
	await get_tree().process_frame
	_check(player.gold > gold_before, "killing the camp pays gold (%d -> %d)" % [gold_before, player.gold])

	print("\n== Structure gating")
	var top: Lane = Game.lanes[0]
	var blue_top: Array = top.structures[Game.TEAM_BLUE]
	var red_info: Dictionary = Game.map_info[Game.TEAM_RED]
	var blue_info: Dictionary = Game.map_info[Game.TEAM_BLUE]
	var gate_i := blue_top.size() - 1
	for i in gate_i:
		blue_top[i].take_damage(99999.0, null)
		await get_tree().process_frame
		if i + 1 < gate_i:
			_check(blue_top[i + 1].targetable and not blue_top[gate_i].targetable, "tower %d down: the next tower can be hit, gate still protected" % (i + 1))
	_check(blue_top[gate_i].targetable, "last tower down: gate can be hit")
	_check(not blue_info["core_towers"][0].targetable, "core towers still protected while every gate stands")
	blue_top[gate_i].take_damage(99999.0, null)
	await get_tree().process_frame
	_check(top.gate_down[Game.TEAM_BLUE], "gate down is recorded on the lane")
	_check(blue_info["core_towers"][0].targetable and blue_info["core_towers"][1].targetable, "a gate down opens both core towers")
	_check(not blue_info["core"].targetable, "core still protected while a core tower stands")
	blue_info["core_towers"][0].take_damage(99999.0, null)
	await get_tree().process_frame
	_check(not blue_info["core"].targetable, "core still protected with one core tower left")
	blue_info["core_towers"][1].take_damage(99999.0, null)
	await get_tree().process_frame
	_check(blue_info["core"].targetable, "both core towers down: core can be hit")
	_check(not red_info["core"].targetable, "red core unaffected")
	# Next red wave on the top lane spawns as super minions.
	await _wait(32.0)
	var supers := _units(func(u): return u is Minion and u.team == Game.TEAM_RED and u.lane == top and u.is_super)
	var other := _units(func(u): return u is Minion and u.lane != top and u.is_super)
	_check(supers.size() > 0 and other.is_empty(), "red's next top-lane wave is super minions, other lanes normal (%d super)" % supers.size())


func _units(f: Callable) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and f.call(u):
			out.append(u)
	return out


func _tn(t: int) -> String:
	return "blue" if t == Game.TEAM_BLUE else "red"
