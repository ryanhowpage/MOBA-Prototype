extends Node
## Headless test for the three-team core (3v3v3 step 1). Run from the project folder:
##   godot --headless --path . res://tests/three_teams_core_smoke.tscn
## Starts a 5v5 match, then puts one red champion on the green team with three
## teams in play, and checks: team ids, names and colours; per-team arrays
## take a third team; tower gold goes only to the destroying team; minion XP
## goes only to the killing team's champions in range; a fallen core knocks
## its team out and the last team left wins; and an unclear kill still goes
## to "the other team" with two teams.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _start_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	for n in get_tree().root.find_children("*", "JungleAI", true, false):
		n.queue_free()
	await _frames(1)


func _first(pred: Callable):
	for u in Game.units:
		if is_instance_valid(u) and pred.call(u):
			return u
	return null


func _run() -> void:
	print("\n== Ids, names, colours")
	_check(Game.TEAMS == [0, 1, 2] and Game.TEAM_GREEN == 2 and Game.TEAM_NEUTRAL == 3, "blue 0, red 1, green 2, neutral 3")
	_check(Game.team_name(Game.TEAM_GREEN) == "Green" and Game.team_name(Game.TEAM_NEUTRAL) == "Neutral", "team names")
	_check(Game.team_color(Game.TEAM_GREEN) == Color(0.45, 0.9, 0.5) and Game.team_color(Game.TEAM_NEUTRAL) == Game.NEUTRAL_COLOR, "green and neutral colours")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	_check(setup.mode == MatchSetup.Mode.CLASSIC and setup.team_count() == 2, "match setup still defaults to the two-team game")
	_check(setup.roster(Game.TEAM_GREEN).size() > 0, "match setup has a green roster")

	await _start_match()
	_check(Game.team_count == 2 and Game.teams() == [0, 1], "a 5v5 match plays two teams")
	var me: Champion = Game.player
	var reds := Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_RED)
	var red: Champion = reds[0]
	var green: Champion = reds[1]

	print("\n== Two teams: unclear kills go to the other team as before")
	var red_tower = _first(func(u): return u is Tower and u.team == Game.TEAM_RED)
	_check(Game.destroyer_team(red_tower, null) == Game.TEAM_BLUE, "no killer: blue credited for a red tower")
	_check(Game.destroyer_team(red_tower, me) == Game.TEAM_BLUE, "blue killer: blue credited")

	# Three teams in play: one red champion becomes green.
	Game.team_count = 3
	green.team = Game.TEAM_GREEN
	print("\n== Three teams")
	_check(Game.teams() == [0, 1, 2] and Game.enemy_teams(Game.TEAM_RED) == [0, 2], "teams() and enemy_teams()")
	_check(Game.destroyer_team(red_tower, null) == -1, "no killer with three teams: nobody credited")
	_check(Game.destroyer_team(red_tower, green) == Game.TEAM_GREEN, "green killer: green credited")
	Game.pool.add(Game.TEAM_GREEN, 10.0)
	_check(Game.pool.available(Game.TEAM_GREEN) == 10, "the team pool holds green gold")
	Game.vision.rebuild()
	_check(Game.can_see(Game.TEAM_GREEN, green), "vision works for green")

	print("\n== Tower gold only to the destroying team")
	var gold_before := {}
	for c in Game.units:
		if is_instance_valid(c) and c.is_champion:
			gold_before[c] = c.gold
	var blue_mates := Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_BLUE)
	red_tower.die(me)
	await _frames(2)
	var blue_paid := blue_mates.all(func(c): return c.gold > gold_before[c])
	_check(blue_paid, "every blue champion got tower gold")
	_check(green.gold == gold_before[green], "green got no tower gold (%d -> %d)" % [gold_before[green], green.gold])
	_check(red.gold == gold_before[red], "red got no tower gold")

	print("\n== Minion XP only to the killing team")
	var minion = _first(func(u): return u is Minion and u.team == Game.TEAM_RED)
	if minion == null:
		var m := Minion.new()
		m.configure("melee", Game.TEAM_RED)
		Game.world.add_child(m)
		m.set_lane(Game.lanes[0])
		minion = m
	await _frames(1)
	var spot: Vector3 = minion.global_position
	var mate: Champion = blue_mates[1]
	for c in [me, mate, green]:
		c.global_position = spot + Vector3(2, 0, 0)
		c._last_pos = c.global_position
	var xp_me := me.xp
	var xp_green := green.xp
	var lvl_green := green.level
	minion.die(me)
	await _frames(1)
	_check(me.xp > xp_me or me.level > 1, "blue killer earned minion XP")
	_check(green.xp == xp_green and green.level == lvl_green, "green standing in range earned no minion XP")

	print("\n== Core: last team standing")
	var won := [-99]
	Game.match_ended.connect(func(t): won[0] = t)
	var red_core = _first(func(u): return u is CoreStructure and u.team == Game.TEAM_RED)
	red_core.die(green)
	await _frames(1)
	_check(not Game.game_over and Game.is_eliminated(Game.TEAM_RED), "green destroyed red's core: red is out, the match goes on")
	var blue_core = _first(func(u): return u is CoreStructure and u.team == Game.TEAM_BLUE)
	blue_core.die(green)
	await _frames(1)
	_check(Game.game_over and won[0] == Game.TEAM_GREEN, "green destroyed blue's core too and won as the last team (winner %d)" % won[0])
