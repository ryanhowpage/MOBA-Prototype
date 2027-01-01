extends Node
## Headless test for the end of a match (visuals/match_ending.gd), offline:
##   godot --headless --path . res://tests/match_ending_smoke.tscn
## Relay Prime, its core destroyed: the results wait, the HUD is away, the
## core and the towers around it fall one after the other, the five winners
## line up with the player in the middle, and everything is put back when the
## results open. The Delta, ended by a surrender: the last team's base falls
## though its buildings have left the match, and Space skips it, but not in the
## first moments. Then the cases without one, and leaving in the middle.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	MatchEnding.enabled = true
	await _prime()
	await _delta()
	(load("res://data/match_setup.tres") as MatchSetup).mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> bool:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
	return ok


func _until(done: Callable, limit := 20.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _match(mode: int, size: int, map: String) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = mode
	Game.picked_map = map
	Game.picked_team_size = size
	Game.picked_champion = setup.blue_team[1]
	Game.player = null
	get_tree().change_scene_to_file("res://main.tscn")
	await _until(func() -> bool: return Game.player != null and is_instance_valid(Game.world) and Game.world.get("_started"), 90.0)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await get_tree().process_frame


func _core(t: int) -> CoreStructure:
	for u in Game.units:
		if is_instance_valid(u) and u is CoreStructure and u.team == t:
			return u
	return null


func _space() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_SPACE
		ev.keycode = KEY_SPACE
		ev.pressed = down
		Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _rubble() -> int:
	return get_tree().get_nodes_in_group("structure_debris").filter(func(d) -> bool: return d.is_processing() or d.settled).size()


func _prime() -> void:
	print("\n== Relay Prime, a core destroyed")
	await _match(MatchSetup.Mode.CLASSIC, 5, MatchSetup.MAP_PRIME)
	var hud: Hud = Game.world._match_hud
	var rig: CameraRig = Game.camera
	var red := _core(1)
	hud._chat.open(0)
	hud._chat.line.text = "gg"
	red.die(_core(0))
	var e := MatchEnding.playing
	if not _check(Game.game_over and e != null, "the match is over and its ending plays"):
		return
	_check(hud._post_game == null and not hud.visible, "the results wait and the HUD is away")
	_check(e._cam.current and not rig.is_processing() and FogOverlay.lifted, "it has the camera, and the fog is off")
	_check(Game.flat_dist(e._fall_at, red.global_position) < 0.1, "it looks at the core that fell")
	var towers := Game.units.filter(func(u) -> bool: return u is Tower and u.team == 1 and Game.flat_dist(u.global_position, e._fall_at) < MatchEnding.BASE_REACH)
	_check(not towers.is_empty() and _rubble() == 0, "the core and %d towers by it still stand at first" % towers.size())
	_space()
	_check(MatchEnding.playing == e, "a press left over from the fight doesn't skip it")
	_check(await _until(func() -> bool: return e._t > MatchEnding.BLAST + 0.1) and _rubble() == 1, "the core falls first (%d falling)" % _rubble())
	_check(await _until(func() -> bool: return e._t > MatchEnding.CUT - 0.3) and _rubble() == 1 + e._gone.size() - 1 and e._gone.size() > towers.size(), "then the buildings by it (%d fell)" % _rubble())
	await _until(func() -> bool: return e._t > MatchEnding.CUT + MatchEnding.WALK_TIME + 0.1)
	_check(e._models.size() == 5 and not e._models.has(null), "all five winners line up")
	_check(e._line[0] == Game.player and is_equal_approx(e._place(0).x, _core(0).global_position.x), "the player in the middle, in front of their own core")
	_check(not Game.player.visible, "nobody stands there twice")
	_check(await _until(func() -> bool: return hud._post_game != null), "the results open by themselves")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(hud._chat.is_open() and hud._chat.line.has_focus() and hud._chat.line.text == "gg", "someone who was typing can finish the line on the results")
	_check(MatchEnding.playing == null and rig.current and rig.is_processing() and not FogOverlay.lifted, "camera and fog are back")
	_check(hud._post_game.winner_team == 0 and Game.player.visible, "the winner is right and the Voyagers show again")
	_check(towers.all(func(u) -> bool: return not u.visible), "the fallen towers stay down behind the results")
	get_tree().call_group(MatchEnding.GROUP, "undo")
	_check(towers.all(func(u) -> bool: return u.visible), "going back in a replay stands them up again")


func _delta() -> void:
	print("\n== The Delta, ended by a surrender")
	await _match(MatchSetup.Mode.THREE_TEAMS, 3, MatchSetup.MAP_DELTA)
	Game.eliminate_team(1, 2)
	await get_tree().process_frame
	_check(MatchEnding.playing == null, "one team out of three isn't the end")
	var green: Vector3 = _core(2).global_position
	var hud: Hud = Game.world._match_hud
	Game.eliminate_team(2, 0)
	var e := MatchEnding.playing
	if not _check(e != null and Game.flat_dist(e._fall_at, green) < 0.1, "it looks at the base of the team that went out last"):
		return
	await get_tree().process_frame
	_check(_core(2) == null and e._gone.size() > 1 and e._falls.size() == e._gone.size(), "its %d buildings have left the match and still fall" % e._gone.size())
	await _until(func() -> bool: return e._t > MatchEnding.SKIP_AFTER + 0.1)
	ResultsStage.enabled = true
	_space()
	_check(MatchEnding.playing == null and hud._post_game != null, "Space goes straight to the results")
	var stage := hud._post_game.summary.stage
	_check(stage.is_open() and stage._cam.current and stage._models.is_empty(), "the results' scene is open and builds no Voyager in that same frame")
	_check(await _until(func() -> bool: return stage._models.size() == stage._cast.size()) and stage._cast.size() == 3 and not stage._models.has(null), "its three Voyagers follow, one a frame")
	stage.close()
	ResultsStage.enabled = false

	print("\n== No ending")
	var net := DedicatedServer.new()
	net.name = DedicatedServer.NODE_NAME
	var old := get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME)
	if old != null:
		old.free()
	get_tree().root.add_child(net)
	net.winner_team = 0
	net.results_time = 30.0
	_check(MatchEnding.wanted(get_tree()), "online with the usual time for the results: yes")
	net.results_time = 5.0
	_check(not MatchEnding.wanted(get_tree()), "with only 5 seconds of results left: no")
	net.free()
	MatchEnding.held_off = true
	_check(MatchEnding.begin(get_tree(), 0) == null, "a replay that jumps past the end: no")
	MatchEnding.held_off = false

	print("\n== Leaving in the middle")
	e = MatchEnding.begin(get_tree(), 0)
	await _until(func() -> bool: return e._t > 0.5)
	get_tree().change_scene_to_file("res://menu.tscn")
	await _until(func() -> bool: return not is_instance_valid(e))
	_check(MatchEnding.playing == null and not FogOverlay.lifted, "leaving the match ends it cleanly")
