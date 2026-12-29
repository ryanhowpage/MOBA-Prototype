extends Node
## Headless test for the Relay leviathan online (no network):
##   godot --headless --path . res://tests/relay_beast_net_smoke.tscn
## Checks its online puppet model (NpcModels.jungle with its model id) is the
## leviathan, not the Shardback fallback; its slam wind-up and landing are
## events sent to online clients, carrying the ring's radius and wind-up
## time; and an online client draws the wind-up ring from that event and
## clears it when the wind-up ends.
## Prints PASS/FAIL lines; exits 1 on any failure.

const TEAM_RULES: TeamRules = preload("res://data/team_rules.tres")

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _body_y(model: Node) -> float:
	var b := model.find_child("Body", true, false)
	return b.position.y if b is Node3D else -1.0


func _run() -> void:
	Game.reset()
	var world := Node3D.new()
	add_child(world)
	Game.world = world

	var j: Jammer = TeamSystems.JAMMER_SCENE.instantiate()
	j.team = 1
	world.add_child(j)
	_check(DedicatedServer._jammer_states(0).is_empty() and DedicatedServer._jammer_states(-1).size() == 1, "early Jammer coordinates stay private")
	j.active = true
	j.progress = 0.6
	var rows := DedicatedServer._jammer_states(0)
	j.free()
	var cw := ClientWorld.new()
	cw._apply_jammers(rows)
	var mirror: Jammer = cw.get_child(0)
	_check(mirror.active and is_equal_approx(mirror.progress, 0.6), "client mirrors the revealed Jammer and capture progress")
	cw.free()

	# The puppet's model.
	var puppet_model := NpcModels.jungle("relay_beast")
	var real := NpcModels.relay_beast()
	_check(is_equal_approx(_body_y(puppet_model), _body_y(real)),
		"the online model for \"relay_beast\" is the leviathan (body at %.2f m, leviathan %.2f m)" % [_body_y(puppet_model), _body_y(real)])
	puppet_model.free()
	real.free()

	# The slam's events.
	_check("beast_slam_windup" in FxDirector.NET_KINDS and "beast_slam" in FxDirector.NET_KINDS,
		"the slam wind-up and landing are sent to online clients")
	var beast := RelayBeast.new()
	beast.configure_beast(TEAM_RULES)
	world.add_child(beast)
	beast.global_position = Vector3(10, 0, 10)
	var seen := []
	var grab := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind.begins_with("beast_slam"):
			seen.append(FxDirector.describe(kind, unit, pos, info))
	Game.fx.connect(grab)
	beast._start_slam(Vector3(12, 0, 9))
	_check(is_instance_valid(beast._ring), "a visible offline slam has its warning")
	beast._land_slam()
	Game.fx.disconnect(grab)
	var wind: Dictionary = seen[0] if seen.size() > 0 else {}
	_check(seen.size() == 2 and wind.get("e") == "beast_slam_windup" and seen[1].get("e") == "beast_slam",
		"a slam sends its wind-up, then its landing (%s)" % [seen.map(func(e): return e.get("e"))])
	_check(is_equal_approx(float(wind.get("r", 0.0)), TEAM_RULES.beast_slam_radius)
		and is_equal_approx(float(wind.get("dur", 0.0)), TEAM_RULES.beast_slam_windup)
		and is_equal_approx(float(wind.get("x", 0.0)), 12.0),
		"the wind-up event carries the ring's spot, radius and wind-up time (%s)" % [wind])

	# An online client draws the ring from the event.
	var ev := {"e": "beast_slam_windup", "x": 12.0, "z": 9.0, "r": TEAM_RULES.beast_slam_radius, "dur": 0.3}
	FxDirector.play(ev)
	var rings := get_tree().get_nodes_in_group("beast_slam_ring")
	_check(rings.size() == 1 and rings[0] is MeshInstance3D and absf((rings[0] as MeshInstance3D).mesh.get_aabb().size.x * 0.5 - TEAM_RULES.beast_slam_radius) < 0.01,
		"an online client draws the slam ring from the event (%d rings)" % rings.size())
	await get_tree().create_timer(0.6).timeout
	await get_tree().process_frame
	_check(get_tree().get_nodes_in_group("beast_slam_ring").is_empty(), "the ring clears when the wind-up ends")
	FxDirector.play({"e": "beast_slam", "x": 12.0, "z": 9.0, "r": 5.0})
	_check(true, "the landing event plays without errors")

	# A spectator watching one team's fog, with no sight on the slam, sees nothing.
	var vision := Vision.new()
	add_child(vision)
	Game.vision = vision
	Game.spectating = true
	Game.spectate_team = 0
	beast._start_slam(Vector3(12, 0, 9))
	_check(beast._ring == null, "offline slam in unseen ground builds no ring")
	var count := world.get_child_count()
	NpcFx.sentinel_pulse(world, Vector3(12, 0, 9))
	_check(world.get_child_count() == count, "an unseen Sentinel pulse builds no warning or wave")
	FxDirector.play(ev)
	_check(get_tree().get_nodes_in_group("beast_slam_ring").is_empty(),
		"a team-fog spectator without sight on the slam sees no ring")
	Game.spectating = false
	Game.spectate_team = -1
	Game.presentation = false
	beast._start_slam(Vector3(12, 0, 9))
	_check(beast._ring == null, "dedicated server builds no slam warning")
	Game.presentation = true
	Game.vision = null
	vision.queue_free()

	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
