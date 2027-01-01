extends Node
## The Top Plays tab after an online match, with the plays the server cut from
## its own recording (net/top_plays_reel.gd, net/clip_player.gd,
## ui/top_plays_view.gd):
##   godot --headless --path . res://tests/top_plays_online_server.tscn -- --port=7797 --quick-draft --map=prime --team-size=5 --record --replay-dir=/tmp/top_plays &
##   godot --headless --path . res://tests/top_plays_online_client.tscn -- --port=7797
## Checks: the results open on the tab and wait; the plays arrive and the first
## one is our Triple Kill; it plays in the match scene with our own Voyager as
## one of the units, the victims alive and then dead; the live match no longer
## reaches the scene; the scoreboard stops it and going back starts it over;
## full screen, pause and next play work; the results' size doesn't change
## between the tabs; the countdown keeps real time; and leaving puts speed and
## sound back. With --expect-none (a server started with --no-kills): the
## scoreboard takes over. --ending plays the match ending first
## (visuals/match_ending.gd), so the plays are there before the results.
## --shots=PREFIX saves pictures (needs a window).
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer = null
var _shots := ""
var _none := false
## Set at the end of _run, so a script error that stops it early fails.
var _ran_to_end := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	if DisplayServer.get_name() == "headless":
		get_window().size = Vector2i(1280, 720)
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a == "--ending":
			MatchEnding.enabled = true
		elif a == "--expect-none":
			_none = true
	get_tree().create_timer(170.0 if _shots == "" else 500.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	if port <= 0:
		print("Needs --port= (run against tests/top_plays_online_server.tscn)")
		get_tree().quit(1)
		return
	await _run(port)
	_check(_ran_to_end, "the test ran to the end")
	_finish()


func _check(ok: bool, what: String) -> bool:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	if _net != null:
		_net.leave()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## Waits in real time: the plays speed the game's own up and stop it.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _until(done: Callable, limit: float) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _shot(what: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_shots, what])


## Clicks a spot of the tab, in its design units.
func _click(view: TopPlaysView, spot: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = spot * view._s
		view._gui_input(ev)


func _press(key: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = down
		Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _run(port: int) -> void:
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not _check(await _until(func() -> bool: return _net.my_champ_id != 0, 60.0), "the server gave us a Voyager"):
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	if not _check(await _until(func() -> bool: return Game.game_over, 200.0 if _shots != "" else 70.0), "the match ends"):
		return
	var screens := func() -> Array: return get_tree().root.find_children("*", "PostGameScreen", true, false)
	await _until(func() -> bool: return not screens.call().is_empty(), 25.0)
	var found: Array = screens.call()
	if not _check(not found.is_empty(), "the results open"):
		return
	var results: PostGameScreen = found[0]
	if _none:
		_check(await _until(func() -> bool: return results.plays == null, 12.0), "without any plays the scoreboard takes over")
		_check(results.material == null and results.size.y > 100.0 and world._clips == null, "and nothing else changes")
		_ran_to_end = true
		return
	var view := results.plays
	if not _check(view != null and results.in_summary() and not view.visible, "on the Summary, with a Top Plays tab"):
		return
	_check(results.summary._tabs.has_node("TopPlays"), "the Summary has the tab too")
	results.open_tab("Top Plays")
	_check(view.visible and not results.in_summary(), "which opens from there")
	await _shot("wait")
	if not _check(await _until(func() -> bool: return results.plays != null and results.plays.clips != null, 9.0 if _shots == "" else 90.0), "the plays arrive"):
		return
	for i in 3:
		await get_tree().process_frame
	_check(not world._hud.visible, "the HUD makes way for them")
	var clips := view.clips
	print("INFO  %d plays: %s" % [clips.clips.size(), clips.clips.map(func(c: Dictionary) -> String: return c.play.title)])
	var play: Dictionary = clips.clips[0].play
	_check(play.title == "Triple Kill" and play.champ == _net.my_champ_id, "the best is our Triple Kill (%s)" % play.title)
	_check(clips.index == 0 and clips.is_landing() and Engine.time_scale > 1.0, "it starts by itself")
	var left := results.next_draft_in
	var since := Time.get_ticks_msec()
	_check(await _until(func() -> bool: return not clips.is_landing(), 8.0), "it reaches its first moment")
	var star = world.unit(play.champ)
	_check(star != null and star is Champion and not star is NetChampion and star.alive and world.player == null and Game.spectating, "our Voyager is one of the units on screen")
	_check(absf((left - results.next_draft_in) - (Time.get_ticks_msec() - since) / 1000.0) < 0.5 or left <= 0.0, "the countdown keeps real time")
	_check(clips.view.has_area() and Game.camera.get_viewport().get_visible_rect().encloses(clips.view), "the play shows inside the results (%s)" % clips.view)
	var middle: Vector2 = Game.camera.unproject_position(star.global_position)
	_check(clips.view.has_point(middle), "with our Voyager in it (%s)" % middle)
	var victims: Array = Array(play.units).filter(func(id: int) -> bool: return world.unit(id) is Champion and world.unit(id).team != star.team)
	_check(victims.size() >= 3 and victims.all(func(id: int) -> bool: return world.unit(id).alive), "the enemies are alive when it starts (%d)" % victims.size())
	for i in 3 if _shots != "" else 0:
		await _until(func() -> bool: return clips.time() > 3.0 + i * 1.6, 30.0)
		await _shot("play%d" % i)
	_check(await _until(func() -> bool: return victims.all(func(id: int) -> bool: return not world.unit(id).alive), 20.0) and clips.index == 0, "and dead by the end")

	# The Tab scoreboard keeps the final match, whatever the clip shows.
	var board: Scoreboard = world._hud._scores
	var final := {}
	for r in _net.final_stats:
		final[r.id] = [r.kills, r.deaths]
	var shown := {}
	for team in board._teams():
		for c in team:
			shown[c.get_meta("net_id")] = [c.kills, c.deaths]
	_check(shown == final and final[_net.my_champ_id][0] == 3, "the Tab scoreboard has the final numbers (%s)" % [shown])
	_check(board._teams()[_net.my_team].any(func(c) -> bool: return c == board.champ), "and our own row")
	_net.notice_received.emit("Server restart soon", Color.WHITE)
	_check(results._notice[0] == "Server restart soon", "a server notice shows on the results")
	var nodes := world.get_child_count()
	_net.ping_received.emit(0, Vector3.ZERO, "Ally", "", 0)
	_check(world.get_child_count() == nodes and not world._on_ping_received in _net.ping_received.get_connections().map(func(c: Dictionary) -> Callable: return c.callable), "a live ping stays out of the play")

	var size := results.size
	_click(view, view.tab_rect(TopPlaysView.SCOREBOARD).get_center())
	_check(clips.is_idle() and view.tab == TopPlaysView.SCOREBOARD and Engine.time_scale == 1.0, "the scoreboard stops the play")
	_check(results.size == size, "and is as big (%s, %s)" % [results.size, size])
	await _wait(0.3)
	_check(not results._row_rects.is_empty(), "and shows everyone's numbers")
	await _shot("scoreboard")
	_check(view.screen.tab_names() == ["Top Plays", "Scoreboard", "Gold"], "the server's rows say where gold came from")
	_click(view, view.tab_rect(TopPlaysView.GOLD).get_center())
	await get_tree().process_frame
	await get_tree().process_frame
	_check(view.screen.showing_gold() and not view.screen._gold_rects.is_empty() and clips.is_idle(), "the Gold tab opens beside the Top Plays")
	_click(view, view.tab_rect(TopPlaysView.PLAYS).get_center())
	_check(clips.index == 0 and clips.time() == 0.0 and not clips.is_idle(), "going back starts the play over")
	_click(view, view.tab_rect(TopPlaysView.SUMMARY).get_center())
	await _wait(0.2)
	_check(results.in_summary() and clips.is_idle() and Engine.time_scale == 1.0 and not view.visible, "the Summary stops it")
	results.open_tab("Top Plays")
	await _until(func() -> bool: return clips.time() > 1.0, 20.0)
	_check(world.unit(victims[0]).alive, "with everyone alive again")
	_click(view, TopPlaysView.PLAYER.get_center())
	var at := clips.time()
	await _wait(0.5)
	_check(clips.is_idle() and clips.time() == at and Engine.time_scale == 0.0, "a click pauses it")
	_click(view, view.full_button().get_center())
	await _wait(0.3)
	_check(view.full and clips.view.size == get_viewport().get_visible_rect().size, "Full Screen fills the window")
	await _shot("full")
	_press(KEY_ESCAPE)
	await _wait(0.2)
	_check(not view.full and results.is_visible_in_tree() and get_tree().root.find_children("*", "SettingsMenu", true, false).all(func(m) -> bool: return not m.visible),
		"Esc comes back to the results, without the menu")
	_click(view, TopPlaysView.PLAYER.get_center())
	if clips.clips.size() > 1:
		_press(KEY_SPACE)
		await _wait(0.2)
		_check(clips.index == 1, "Space shows the next play")
	_check(await _until(func() -> bool: return clips.is_idle(), 60.0) and clips.index == clips.clips.size() - 1, "the plays stop after the last")
	clips.play(0)
	_check(Engine.time_scale > 1.0 and Audio.hushed, "a play starts again")
	_net.leave()
	remove_child(world)
	world.free()
	_check(Engine.time_scale == 1.0 and not Audio.hushed, "leaving in the middle puts speed and sound back")
	_ran_to_end = true
