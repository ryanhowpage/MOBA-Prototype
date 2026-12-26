extends Node
## Delta with nobody playing: only the minion waves, towers and camps. Shows
## whether a lane drifts toward one of its two bases by itself.
## --minutes=N --sim-seed=N --order=0,1,2 (the order teams' waves spawn in)

var _minutes := 12.0
var _seed := 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--minutes="):
			_minutes = a.get_slice("=", 1).to_float()
		elif a.begins_with("--sim-seed="):
			_seed = a.get_slice("=", 1).to_int()
		elif a.begins_with("--order="):
			Game.set_meta("wave_order", Array(a.get_slice("=", 1).split(",")).map(func(s): return int(s)))
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Engine.max_fps = 0
	seed(_seed)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	setup.mode = 1
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().node_added.connect(func(n): if n is BotAI: n.queue_free())
	get_tree().change_scene_to_file("res://main.tscn")
	await get_tree().process_frame
	while Game.world == null or Game.player == null:
		await get_tree().process_frame
	var falls := []
	var hits := []
	Game.unit_died.connect(func(u, _k):
		if u.is_structure:
			falls.append([snappedf(Game.match_time / 60.0, 0.1), u.team, u.unit_name]))
	var next := 60.0
	var rows := []
	var over := [false]
	Game.match_ended.connect(func(_t): over[0] = true)
	while Game.match_time < _minutes * 60.0 and not over[0]:
		await get_tree().process_frame
		if Game.match_time >= next:
			next += 15.0
			# Where the two waves of each lane meet: + is past the middle, toward team_b.
			var row := []
			for l in Game.lanes:
				var mid := 0.0
				var ends := [0.0, 0.0]
				for u in Game.units:
					if is_instance_valid(u) and u.alive and u is Minion and u.lane == l:
						var side: int = 0 if u.team == l.team_a else 1
						ends[side] = maxf(ends[side], l.team_progress(u.team, u.global_position))
				if ends[0] > 0.0 and ends[1] > 0.0:
					mid = (ends[0] - ends[1]) * 0.5
				row.append(snappedf(mid, 0.1))
			rows.append(row)
			print("ROW %d %d %s %s" % [Time.get_ticks_msec() / 1000, int(Game.match_time), str(row), str(falls)])
	print("PROBE " + JSON.stringify({"seed": _seed, "order": Game.get_meta("wave_order", [0, 1, 2]), "rows": rows, "falls": falls, "minutes": Game.match_time / 60.0}))
	get_tree().quit(0)
