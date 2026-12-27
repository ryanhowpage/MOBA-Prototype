extends Node3D

class Stage extends ClientWorld:
	func _ready() -> void:
		set_process(false)
		set_physics_process(false)

var failed := false

func check(ok: bool, label: String) -> void:
	print(label, ": ", ok)
	failed = failed or not ok

func _ready() -> void:
	Game.presentation = false
	var server := DedicatedServer.new()
	var lens := LensEffect.new()
	lens.duration = 10.0
	add_child(lens)
	server._new_effects.append(lens)
	var first := server._collect_effects()
	check(server._effects_for(7, 0, first).size() == 1, "original player sees lens")
	lens._process(6.0)
	var later := server._collect_effects()
	var late := server._effects_for(8, 0, later)
	check(late.size() == 1 and late[0].dur == 4.0 and server._effects_for(7, 0, later).is_empty(), "late player gets remaining lens once")
	server.free()
	lens.free()
	var world := Stage.new()
	add_child(world)
	var index := ReplayIndex.new()
	var fx := [{"k":"lens", "team":0, "x":1.0, "z":2.0, "dur":10.0},
		{"k":"field", "team":0, "x":0.0, "z":0.0, "delay":1.0, "dur":9.0, "r":2.0, "fol":9},
		{"k":"storm", "team":0, "x":0.0, "z":0.0, "dur":10.0, "r":3.0, "dst":9},
		{"k":"corridor", "team":0, "x":0.0, "z":0.0, "x2":3.0, "z2":4.0, "dur":10.0, "w":2.0},
		{"k":"lens", "team":0, "x":8.0, "z":8.0, "dur":3.0}]
	index.messages = [[5.0,"_spawn",[[{"kind":"tower","id":1,"team":0,"x":3.0,"z":6.0}]]],
		[6.0,"_died",[1,0,0]], [6.1,"_gone",[[1]]], [7.0,"_effects",[fx]],
		[10.0,"_lobby",[{"comp":{"paused":true}}]], [12.0,"_lobby",[{}]],
		[16.0,"_effects",[[{"k":"beam","team":0,"pts":[0,0,1,2,3,4]}]]]]
	index.build()
	var tape := LiveTape.new()
	for message in index.messages:
		tape.index.add(message)
	var state := index.state_at(15.0)
	var clip := TopPlays.unpack(TopPlays.pack({"to":15.0}, state, []))
	var target := Champion.new()
	target.puppet = true
	target.set_meta("net_seen", true)
	world._units[9] = target
	world.add_child(target)
	target.position = Vector3(17,0,5)
	for frame in [state, clip.state, tape.index.state_at(15.0), index.state_at(16.0), index.state_at(19.0), index.state_at(15.0)]:
		world.rewind_to(frame)
		var count := [0,0,0,0,0]
		for n in world.get_children():
			if n.is_queued_for_deletion():
				continue
			if n is LensEffect:
				count[0] += 1
				check(is_equal_approx(n.time_left(), 4.0), "remaining lens lifetime")
			if n is FieldEffect:
				count[1] += 1
				target.position.x += 1.0
				n._process(0.0)
				check(n.caster == target and n.ability.delay == 0.0 and n.global_position == target.position, "field resumes following")
			if n is AllyStorm:
				count[2] += 1
				check(n.target == target, "storm resumes following")
			if n is CorridorEffect:
				count[3] += 1
			if n is StructureDebris and n.settled:
				count[4] += 1
		var expected := [1,1,1,1,1] if frame.time == 15.0 else ([0,1,1,1,1] if frame.time == 16.0 else [0,0,0,0,1])
		check(count == expected, "standing effects at %s %s" % [frame.time, count])
	_check_kept_by_id()
	get_tree().quit(1 if failed else 0)


## Mirrors, crates, planets and pair beams: a refresh, a replaced mirror and a
## taken crate leave nothing behind, and each keeps only the time it has left.
func _check_kept_by_id() -> void:
	var s := ReplayState.new()
	s.time = 10.0
	s._remember_effects([{"k":"mirror", "team":0, "x":0.0, "z":0.0, "id":1, "dur":8.0, "ev":[]},
		{"k":"mirror", "team":0, "x":1.0, "z":0.0, "id":2, "dur":8.0, "ev":[]},
		{"k":"pick", "id":5, "kind":"crate_heal", "team":0, "x":0.0, "z":0.0, "delay":1.0, "dur":9.0, "homing_left":1.0},
		{"k":"pick", "id":6, "kind":"crate_heal", "team":0, "x":0.0, "z":0.0, "delay":0.0, "dur":9.0},
		{"k":"planet", "team":0, "src":3, "dst":4, "dur":7.0},
		{"k":"tangle", "team":0, "src":3, "dst":4, "dur":5.0}])
	s.time = 14.0
	s._remember_effects([{"k":"mirror", "team":0, "x":0.0, "z":0.0, "id":1, "dur":8.0, "ev":[]},
		{"k":"mirror", "team":0, "x":2.0, "z":0.0, "id":3, "dur":8.0, "ev":[2]},
		{"k":"ev", "e":"pickup", "pid":6, "act":"take", "u":4}])
	s.time = 16.0
	var left := {}
	for fx in s.remaining_effects():
		left["%s%s" % [fx.k, fx.get("id", "")]] = [fx.dur, fx.get("delay", 0.0), fx.get("homing_left", 0.0)]
	check(left == {"mirror1": [6.0, 0.0, 0.0], "mirror3": [6.0, 0.0, 0.0], "pick5": [3.0, 0.0, 0.0], "planet": [1.0, 0.0, 0.0]},
		"kept by id %s" % left)
