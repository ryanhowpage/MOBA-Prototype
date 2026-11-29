extends Node
## Bots-only 3v3v3 match (step 5). Run from the project folder:
##   godot --headless --path . res://tests/three_team_bots_soak.tscn
## Nine bots (your champion gets a bot too) play a 3v3v3 match at high speed
## until one team is left standing or MAX_MINUTES pass. Checks that the match reaches a
## winner, that nobody stands idle (alive and not moving for IDLE_SECONDS
## with nothing to hit, no own wave and no camp about to spawn nearby, or
## waiting in the fountain at full health), and that nobody leaves the map.
## Also prints which teams each team took champions from. Prints a
## status line each game minute. Prints PASS/FAIL; exits 1 on any failure.

const SPEED := 5.0
## Last team standing plays on after the first core falls, so allow longer.
const MAX_MINUTES := 70.0
const IDLE_SECONDS := 20.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


## Standing behind its own fighting wave, or at a jungle camp that is about to
## spawn, is part of playing, not idling.
func _busy_nearby(c) -> bool:
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion and u.team == c.team and Game.flat_dist(u.global_position, c.global_position) < 12.0:
			return true
	for camp in Game.map_info.get("camps", []):
		if Game.flat_dist(camp.global_position, c.global_position) < 10.0 and (camp.is_alive() or camp.time_to_spawn() < 20.0):
			return true
	return false


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var main = get_tree().current_scene
	main.add_child(main._new_bot(Game.player, 0))
	var winner := [-99]
	Game.match_ended.connect(func(t): winner[0] = t)
	# Who damaged whom: team -> {enemy team: true}, from champion deaths.
	var fought := [{}, {}, {}]
	Game.unit_died.connect(func(u, k):
		if u.is_champion and k != null and is_instance_valid(k) and Game.is_team(k.team) and k.team != u.team:
			fought[k.team][u.team] = true)
	Engine.time_scale = SPEED

	var champs: Array = Game.units.filter(func(u): return u.is_champion)
	var last_pos := {}
	var still_for := {}
	var idle_reports := {}
	var off_map := 0
	var step := 2.0
	var minute := 0
	while not Game.game_over and Game.match_time < MAX_MINUTES * 60.0:
		await _wait(step)
		for c in champs:
			if not is_instance_valid(c):
				continue
			var p: Vector3 = c.global_position
			if absf(p.x) > Game.map_half.x + 0.01 or absf(p.z) > Game.map_half.y + 0.01:
				if not Game.in_arena(p):
					off_map += 1
			var full: bool = c.hp >= c.max_hp * 0.99 and c.mana >= c.max_mana * 0.6
			var moved: bool = not last_pos.has(c) or Game.flat_dist(p, last_pos[c]) > 1.0
			last_pos[c] = p
			var waiting: bool = c.alive and not moved and not c.is_recalling() and not c.is_channeling() \
				and (not c.at_fountain() or full) and not c.is_winding_up() and c.attack_target == null \
				and not _busy_nearby(c)
			# The first waves take a while to meet: start counting after 1:30.
			still_for[c] = still_for.get(c, 0.0) + step if waiting and Game.match_time > 90.0 else 0.0
			if still_for[c] >= IDLE_SECONDS:
				var key := "%s (%s) at %s" % [c.unit_name, Game.team_name(c.team), "fountain" if c.at_fountain() else "%d,%d" % [p.x, p.z]]
				if not idle_reports.has(key):
					idle_reports[key] = Game.match_time
				still_for[c] = 0.0
		if int(Game.match_time / 60.0) > minute:
			minute = int(Game.match_time / 60.0)
			var parts := []
			for t in Game.TEAMS:
				var st := Game.units.filter(func(u): return is_instance_valid(u) and u.alive and u.is_structure and u.team == t).size()
				var lv := 0
				for c in champs:
					if is_instance_valid(c) and c.team == t:
						lv += c.level
				parts.append("%s %d structures, levels %d" % [Game.team_name(t), st, lv])
			print("INFO  %d:00  %s" % [minute, "; ".join(parts)])

	print("")
	_check(Game.game_over and Game.is_team(winner[0]), "the last team left, %s, won (at %d:%02d)" % [Game.team_name(winner[0]), int(Game.match_time) / 60, int(Game.match_time) % 60])
	for k in idle_reports:
		print("INFO  idle: %s at %d:%02d" % [k, int(idle_reports[k]) / 60, int(idle_reports[k]) % 60])
	_check(idle_reports.is_empty(), "nobody stood idle for %d s (%d cases)" % [IDLE_SECONDS, idle_reports.size()])
	for t in Game.TEAMS:
		print("INFO  %s took down champions of: %s" % [Game.team_name(t), str(fought[t].keys().map(func(o): return Game.team_name(o)))])
	_check(off_map == 0, "nobody left the map (%d)" % off_map)
