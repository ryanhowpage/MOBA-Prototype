extends Node3D

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.presentation = false
	var server := DedicatedServer.new()
	server.phase = DedicatedServer.PHASE_MATCH
	server._seats = [[0, 2], [0, 0]]
	var proof := "a".repeat(32)
	server._remember_departure({"name": "Guest", "team": 0, "seat": 0, "guest_proof": proof}, false)
	check(server._return_seat("proof:" + proof) == [0, 0], "Guest session retains its seat on the larger team")
	check(server._return_seat("proof:" + "b".repeat(32)).is_empty(), "Another session with the same name cannot claim it")
	check(server._return_seat("guest:guest") == [0, 0], "A draining server can still find the seat by name")
	server._peers[3] = {"team": -1, "seat": -1}
	server._take_seat(3, 0, 0)
	check(server._return_seat("proof:" + proof).is_empty() and server._return_seat("guest:guest").is_empty(), "A new occupant cancels the return")
	server.free()
	var storm := AllyStorm.new()
	storm.visual_only = true
	add_child(storm)
	storm._process(0.1)
	check(not storm.is_queued_for_deletion(), "Losing sight does not end a storm")
	var target := Champion.new()
	storm.target = target
	target.alive = false
	storm._process(0.1)
	target.alive = true
	check(storm.is_queued_for_deletion(), "Revive cannot restore a dead storm")
	target.free()
	_test_visibility()
	_test_corridor()
	await _test_pause()
	get_tree().quit(int(failures != 0))



class LiveWorld extends ClientWorld:
	func _ready() -> void:
		pass


func _test_corridor() -> void:
	var server := DedicatedServer.new()
	var world := LiveWorld.new()
	add_child(world)
	var lane := CorridorEffect.new()
	lane.end = Vector3.RIGHT * 10.0
	add_child(lane)
	server._on_world_child(lane)
	var batch := server._collect_effects()
	var start := server._effects_for(2, 0, batch)
	world._on_effects(start)
	var state := ReplayState.new()
	state._remember_effects(start)
	state.time = lane.duration + 0.2
	var restored := state.remaining_effects()
	check(restored.size() == 1 and restored[0].dur == 0.0, "E105 seek preserves the final ride")
	var copy: CorridorEffect = world._standing_fx[lane.get_instance_id()]
	# The server still has a rider after boarding closes.
	lane._time = lane.duration + 0.2
	copy._process(lane._time)
	check(not copy.is_queued_for_deletion(), "E105 corridor stays through the final ride")
	var late := server._effects_for(3, 0, server._collect_effects())
	check(late.size() == 1 and late[0].dur == 0.0, "E105 late viewer receives the occupied corridor")
	lane.free()
	var ends := server._collect_effects()
	var stop := server._effects_for(2, 0, ends)
	check(stop.size() == 1 and stop[0].k == "effect_end" and server._effects_for(4, 0, ends).is_empty(),
		"E105 normal corridor exit reaches only viewers")
	state._remember_effects(stop)
	check(state.remaining_effects().is_empty(), "E105 seek forgets the ended corridor")
	world._on_effects(stop)
	check(copy.is_queued_for_deletion(), "E105 final exit removes the corridor")
	world.free()
	server.free()


func _test_pause() -> void:
	var world := LiveWorld.new()
	world.net = DedicatedServer.new()
	add_child(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	world._on_effects([
		{"k":"beam", "src":12, "team":0, "ch":true, "dur":0.15, "x":0, "z":0},
		{"k":"area", "eid":1, "r":2, "delay":0.15, "stun":true, "x":0, "z":0},
		{"k":"field", "eid":2, "r":2, "delay":0, "dur":0.15, "x":0, "z":0},
		{"k":"cons", "eid":3, "kind":"wall", "team":0, "x1":0, "z1":0, "x2":3, "z2":0, "r":1, "delay":0, "dur":0.15}
	])
	var copies := [world._beams[12]] + world._standing_fx.values()
	var voice := AudioStreamPlayer3D.new()
	voice.stream = AudioStreamGenerator.new()
	Audio.add_child(voice)
	voice.play()
	Game.paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	world._on_effects([{"k":"lens", "eid":4, "team":0, "x":0, "z":0, "dur":0.15}])
	var lens = world._standing_fx[4]
	var late := AudioStreamPlayer3D.new()
	late.stream = AudioStreamGenerator.new()
	Audio.add_child(late)
	late.play()
	await get_tree().create_timer(0.4).timeout
	check(voice.stream_paused and late.stream_paused, "E106 positional effects pause, including new arrivals")
	for i in copies.size():
		var n = copies[i]
		check(is_instance_valid(n) and n._time == 0.0, "E106 frozen " + ["beam", "circle", "field", "wall"][i])
	check(camera.can_process() and is_instance_valid(lens) and not lens.can_process(), "E106 late copy freezes while camera runs")
	world._on_effects([{"k":"effect_end", "eid":4}])
	await get_tree().process_frame
	check(not is_instance_valid(lens), "E106 removal during pause")
	Game.paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	check(is_instance_valid(copies[0]) and copies[0]._time > 0.0, "E106 resumes from frozen time")
	check(not voice.stream_paused and not late.stream_paused, "E106 effect voices resume")
	voice.free()
	late.free()
	world.net.free()
	world.free()


class Sight:
	var sees := false
	var ground := true

	func is_visible_to(_team: int, _unit) -> bool:
		return sees

	func point_seen(_team: int, _point: Vector2) -> bool:
		return ground


class Capture extends DedicatedServer:
	var sent := []

	func _view_changes(_p: Dictionary, _team: int) -> DedicatedServer.SentView:
		var view := DedicatedServer.SentView.new()
		view.gone.append(17)
		return view

	func _send(_peer_id: int, method: StringName, args: Array) -> void:
		sent.append(args[0][0].get("e", "cone") if method == &"_effects" else str(method))


func _test_visibility() -> void:
	var sight := Sight.new()
	Game.vision = sight
	var server := Capture.new()
	server.is_server = true
	server.world = self
	var c := Champion.new()
	c.apply_data(load("res://data/albedo.tres"), 0)
	c.puppet = true
	add_child(c)
	c.set_meta("net_id", 17)
	server._units_by_id[17] = c
	var info := {"ability": c.abilities.Q, "key": "Q", "point": Vector3.RIGHT}
	c.stealthed = true
	server._on_game_fx("cast", c, Vector3.ZERO, info)
	server._on_game_fx("buffed", c, Vector3.ZERO, {"source": c, "ability": c.abilities.Q})
	var events := server._collect_effects()
	events.append({"team": 0, "x": 0.0, "z": 0.0, "fx": {"k": "shot", "src": 17}})
	var hidden := server._effects_for(2, 1, events)
	check(hidden.size() == 1 and hidden[0].get("src") == 0, "Only the anonymous ground effect reaches the opponent")
	for team in [-1, 0]:
		var full := server._effects_for(3, team, events)
		check(full.size() == 3 and full.back().src == 17, "Allies and observers keep the originals")
	sight.sees = true
	server._on_game_fx("cast", c, Vector3.ZERO, info)
	var revealed := server._effects_for(2, 1, server._collect_effects())
	check(revealed.size() == 1 and revealed[0].u == 17, "True sight preserves the cast")
	c.stealthed = false
	server._on_game_fx("cast", c, Vector3.ZERO, info)
	var flash := ConeEffect.new()
	flash.setup(c, Vector3.RIGHT, 0.0, c.abilities.Q)
	flash.visual_only = true
	add_child(flash)
	server._on_world_child(flash)
	sight.sees = false
	sight.ground = false
	var batch := server._collect_effects()
	server._send_units(2, {"known": {}}, 1, batch)
	check(server.sent == ["cast", "_gone", "cone"], "Flash sounds before the caster leaves sight")
	var seen := server._effects_for(2, 1, batch)
	check(seen.size() == 2, "Flash and its cast reach the team that saw the cast before the blind")
	server._on_game_fx("cast", c, Vector3.ZERO, info)
	sight.sees = true
	sight.ground = true
	check(server._effects_for(2, 1, server._collect_effects()).is_empty(), "Later sight does not reveal a hidden cast")
	# Peak Drop hides Summit between the cast and the next network tick.
	var summit := Champion.new()
	summit.apply_data(load("res://data/summit.tres"), 0)
	summit.puppet = true
	add_child(summit)
	summit.set_meta("net_id", 17)
	server._units_by_id[17] = summit
	server.sent.clear()
	var jump := {"ability": summit.abilities.R, "key": "R", "point": Vector3.RIGHT * 8.0}
	server._on_game_fx("cast", summit, Vector3.ZERO, jump)
	summit.start_long_jump(jump.point, 1.0, summit.abilities.R)
	sight.sees = false
	var launch := server._collect_effects()
	server._send_units(2, {"known": {17: true}}, 1, launch)
	check(summit.hidden_in_peak_drop() and server.sent == ["cast", "_gone"] and launch[0].fx.st == "summit:R",
		"E104 Peak Drop reaches witnesses before Summit disappears")
	server._on_game_fx("cast", summit, Vector3.ZERO, jump)
	check(server._effects_for(2, 1, server._collect_effects()).is_empty(), "E104 hidden launch stays private")
	Game.vision = null
	server.free()
