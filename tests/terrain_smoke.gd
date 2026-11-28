extends Node
## Headless test for the 5v5 map's terrain (map/terrain.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/terrain_smoke.tscn
## Checks the rocks are mirrored into all four jungle quadrants and keep clear
## of lanes, the river, camps and pits; that a champion sent straight through
## each rock walks around it and arrives; that a move order into a rock stops
## at its edge; that a blink into a rock lands outside it; and that in a
## 5v5 bot match nobody ends up inside a rock or stuck against one.
## Prints PASS/FAIL lines; exits 1 on any failure.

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


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _inside_rock(p: Vector3, radius: float) -> bool:
	for o in Game.obstacles:
		if Vector2(p.x - o.x, p.z - o.y).length() < o.z + radius - 0.05:
			return true
	return false


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame

	print("\n== Layout")
	_check(Game.map_info.has("layout") and Game.player != null, "the 5v5 map loaded")
	if not Game.map_info.has("layout") or Game.player == null:
		return
	var layout: MapLayout = Game.map_info["layout"]
	_check(not layout.rocks.is_empty(), "the map has rocks (%d per quadrant)" % layout.rocks.size())
	_check(Game.obstacles.size() == layout.rocks.size() * 4, "rocks mirrored into four quadrants (%d)" % Game.obstacles.size())
	var clear := true
	for o in Game.obstacles:
		var p := Vector3(o.x, 0, o.y)
		for l in Game.lanes:
			if l.distance_to(p) < l.width * 0.5 + o.z + 1.5:
				clear = false
				print("  rock at %s is on the %s lane" % [p, l.name])
		if absf(o.x - o.y) * 0.7071 < layout.river_width * 0.5 + o.z:
			clear = false
			print("  rock at %s is in the river" % p)
		for c in Game.map_info["camps"]:
			if Game.flat_dist(c.global_position, p) < o.z + 4.5:
				clear = false
				print("  rock at %s crowds a camp" % p)
		for k in ["salvage", "relay"]:
			if Game.flat_dist(Game.map_info["pits"][k], p) < Game.map_info["pits"]["radius"] + o.z + 1.0:
				clear = false
				print("  rock at %s is in a pit" % p)
	_check(clear, "rocks keep clear of lanes, river, camps and pits")

	print("\n== Walking around rocks")
	var me: Champion = Game.player
	# Keep bots out of the way: only the player moves in this part.
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = SPEED
	var arrived := 0
	var total := 0
	var worst := ""
	for o in Game.obstacles:
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector3(cos(a), 0, sin(a))
			var c := Vector3(o.x, 0, o.y)
			var from := Game.clamp_to_map(c - dir * (o.z + 2.5))
			var to := Game.clamp_to_map(c + dir * (o.z + 2.5))
			if _inside_rock(from, me.radius) or _inside_rock(to, me.radius):
				continue
			total += 1
			me.global_position = from
			me._last_pos = from
			me.hp = me.max_hp
			me.order_move(to)
			var limit := (Game.flat_dist(from, to) * 2.5 + 2.0) / me.current_move_speed()
			var t := 0.0
			var entered := false
			while t < limit and Game.flat_dist(me.global_position, to) > 0.3:
				await _wait(0.1)
				t += 0.1
				if _inside_rock(me.global_position, me.radius):
					entered = true
			if Game.flat_dist(me.global_position, to) <= 0.3 and not entered:
				arrived += 1
			elif worst == "":
				worst = "from %s to %s ended at %s%s" % [from, to, me.global_position, " (went inside)" if entered else ""]
	_check(arrived == total, "walked straight past every rock (%d of %d)%s" % [arrived, total, "" if worst == "" else ": " + worst])

	var o0: Vector3 = Game.obstacles[0]
	var c0 := Vector3(o0.x, 0, o0.y)
	me.global_position = c0 + Vector3(o0.z + 3.0, 0, 0.5)
	me._last_pos = me.global_position
	me.order_move(c0)
	await _wait(4.0)
	var d := Game.flat_dist(me.global_position, c0)
	_check(absf(d - (o0.z + me.radius)) < 0.15, "a move into a rock stops at its edge (%.2f m from centre, rock %.1f)" % [d, o0.z])

	me.global_position = c0
	me._last_pos = c0
	await _wait(0.2)
	_check(not _inside_rock(me.global_position, me.radius), "landing inside a rock pushes you out")

	print("\n== Bot match on the terrain")
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_INHERIT
	var ai := BotAI.new()
	ai.champ = me
	ai.lane = Game.lanes[0]
	Game.world.add_child(ai)
	me.global_position = Game.map_info[Game.TEAM_BLUE]["fountain"]
	me._last_pos = me.global_position
	var inside := 0
	var stuck := {}
	var last := {}
	var still := {}
	for step in 120:
		await _wait(2.0)
		for u in Game.units:
			if not is_instance_valid(u) or not u.alive or u.is_structure or u.move_speed <= 0.0:
				continue
			if _inside_rock(u.global_position, u.radius):
				inside += 1
			if not u.is_champion:
				continue
			var id: int = u.get_instance_id()
			# Stuck: pressed against a rock and not moving for 10 s while not fighting.
			var near := _inside_rock(u.global_position, u.radius + 0.15)
			if last.has(id) and Game.flat_dist(last[id], u.global_position) < 0.2 and near and u.attack_target == null and u.move_target != null:
				still[id] = still.get(id, 0) + 1
				if still[id] >= 5:
					stuck[u.unit_name] = u.global_position
			else:
				still[id] = 0
			last[id] = u.global_position
	_check(inside == 0, "no unit stood inside a rock during 4 minutes of bot play (%d samples inside)" % inside)
	_check(stuck.is_empty(), "no champion got stuck against a rock %s" % ("" if stuck.is_empty() else str(stuck)))
