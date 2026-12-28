extends Node
## Smoke test for the Relay Spectator's Broadcast and Control windows
## (ui/spectator_hud.gd, ui/control_window.gd). Start a server with nobody on
## it, then this:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/broadcast_windows_smoke.tscn -- --port=7777 --spectator
## It watches a match of bots and checks: the broadcast carries no hints or
## messages, only the one bar; the server sends every Voyager's cooldowns and
## the objectives; the Control Window follows players, moves to saved cameras
## and saves new ones, passes its keys on, and finds a fight; the stats graphics
## get their numbers from the server, take the scoreboard's place, leave by
## themselves and when a fight starts, and the Standings scene goes over it all.
## With --shots=FOLDER and a display it also saves a picture of each graphic.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _shots := ""


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ShotFinder.PATH))
	_feed()
	_bonds()
	BroadcastGraphics.explain_bonds = false
	_net = DedicatedServer.instance(get_tree())
	_net.want_spectate = true
	_net.start_client("127.0.0.1", port)
	if not await _until(func() -> bool: return _net.lobby.get("can_watch_bots", false), 15.0):
		_check(false, "the server offers a match of bots")
		return _finish()
	# The welcome swaps the scene: this node has to outlive it.
	reparent(get_tree().root)
	get_tree().current_scene = null
	_net.welcomed.connect(func(_id: int, _team: int) -> void:
		get_tree().change_scene_to_file.call_deferred("res://net/client.tscn"), CONNECT_ONE_SHOT)
	_net.send_start()
	await _until(func() -> bool: return _hud() != null and _hud().voyagers().size() >= 2, 60.0)
	var hud := _hud()
	if hud == null or hud.control == null:
		_check(false, "the match opens with a Control Window")
		return _finish()
	await _windows(hud)
	await _graphics(hud)
	_finish()


## What goes over the wire comes back as it was.
func _feed() -> void:
	var sent := PackedInt32Array([7, 0, 250, 1200, WatchFeed.UNLEARNED])
	var row: Dictionary = WatchFeed.read_cooldowns(sent, 60.0)[7]
	_check(FollowPanel.cooldown_text(row, "Q", 60.0) == "" and FollowPanel.cooldown_text(row, "W", 60.0) == "3"
		and FollowPanel.cooldown_text(row, "E", 71.5) == "0.5" and FollowPanel.cooldown_text(row, "R", 60.0) == null,
		"ready, waiting and unlearned abilities read right")
	_check(FollowPanel.cooldown_text({}, "Q", 60.0) == null, "an ability nothing is known about doesn't read as ready")
	var state := ReplayState.new()
	state.apply([1.0, "_watch", [{"match_time": 60.0, "cooldowns": sent, "objectives": [["Salvage Drones", 90.0]]}]])
	state.apply([1.1, "_watch", [{"match_time": 60.2}]])
	_check(state.watch.match_time == 60.2 and state.watch.get("cooldowns_at", 0.0) == 60.0 and state.watch.get("cooldowns") == sent
		and state.watch.get("objectives", []).size() == 1, "a jump in a replay keeps the newest cooldowns and objectives")
	_check(ObjectiveBoard.state_text(["Salvage Drones", 0.0], 50.0) == "Up" and ObjectiveBoard.state_text(["Relay Leviathan", 125.0], 60.0) == "1:05",
		"an objective is up or counts down")


## Which players share a marked bond, and what it says.
func _bonds() -> void:
	var made := []
	for row in [["summit", 0, "Basecamp"], ["rover", 0, "Nightlamp"], ["capcom", 0, ""], ["beepis", 0, "Zero_K"], ["redshift", 1, "Pitstop"]]:
		var c := Champion.new()
		c.data = load("res://data/%s.tres" % row[0])
		c.unit_name = c.data.display_name
		c.team = row[1]
		c.player_name = row[2]
		made.append(c)
	var found := MatchBonds.of(made)
	_check(found.size() == 2 and found[0].kind == "rival" and found[1].kind == "squad", "a crew of three and two rivals are found (%d)" % found.size())
	if found.size() == 2:
		_check(MatchBonds.who(found[0]) == "Zero_K vs Pitstop" and MatchBonds.who(found[1]) == "Basecamp, Nightlamp and Capcom", "with their players (%s)" % MatchBonds.who(found[1]))
		_check(MatchBonds.about(found[0]) == "When one takes down the other, the winner gets 40 gold and 10% move speed for 30 s", "and what they do (%s)" % MatchBonds.about(found[0]))
		_check(MatchBonds.about(found[1]).contains("20% stronger below 40% health"), "for both kinds (%s)" % MatchBonds.about(found[1]))
	_check(MatchBonds.with(made[4], made).size() == 1 and MatchBonds.line(MatchBonds.with(made[4], made)[0], made[4]) == "Rival: Zero_K (The Record)", "a player's own line names the other one")
	made[2].team = 1
	_check(MatchBonds.of(made).size() == 1, "two of a crew aren't one")
	for c in made:
		c.free()


func _windows(hud: SpectatorHud) -> void:
	var world: ClientWorld = hud.get_parent()
	_check(not hud._help.visible and not hud._status.visible and not hud._top.visible and hud._stream is BroadcastBar,
		"the broadcast has one bar and no hints")
	_check(await _until(func() -> bool: return world.watch_cooldowns.size() == hud.voyagers().size(), 10.0),
		"every Voyager's cooldowns arrive (%d)" % world.watch_cooldowns.size())
	var row: Dictionary = world.watch_cooldowns.get(hud.voyagers()[0].get_meta("net_id"), {})
	_check(row.size() == 4 and (row.R != WatchFeed.UNLEARNED) == hud.voyagers()[0].data.free_ult_rank, "the ultimate matches its starting rank (%s)" % [row])
	_check(world.watch_objectives.size() >= 2, "the objectives arrive (%s)" % [world.watch_objectives])

	var control := hud.control
	hud.notice("Only for the caster")
	_check(control._said.text == "Only for the caster", "messages go to the Control Window")
	await _until(func() -> bool: return control._rows.size() >= 2, 5.0)
	control._rows[1].pressed.emit()
	_check(hud.following == hud.voyagers()[1], "a click on a player follows them")
	var teams := Scoreboard.display_teams()
	_check(control._rows.all(func(r) -> bool: return not r.visible or control._teams[r.champ.team].box == r.get_parent())
		and control._sides[0].is_ancestor_of(control._teams[teams[0]].box) and control._sides[1].is_ancestor_of(control._teams[teams[-1]].box),
		"each player is under their team, a team on each side")
	control._tabs[ControlWindow.CAMERAS].pressed.emit()
	_check(control._save.is_visible_in_tree() and not control._take_down.is_visible_in_tree(), "a tab shows its own buttons")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(hud._follow_panel.visible and hud._follow_panel.champ == hud.following, "their panel shows")

	var cameras := ShotFinder.cameras()
	_check(cameras.size() == ShotFinder.COUNT, "the map has four cameras (%s)" % ", ".join(cameras.map(func(c: Dictionary) -> String: return c.name)))
	_key(control, KEY_F3)
	_check(hud.following == null and hud.cam.looking_at().distance_to(Game.clamp_to_map(cameras[2].at)) < 0.1, "F3 in the Control Window goes to the third camera")
	control._save.button_pressed = true
	control._cameras[0].pressed.emit()
	control._cameras[1].pressed.emit()
	control._cameras[0].pressed.emit()
	_check(hud.cam.looking_at().distance_to(Game.clamp_to_map(cameras[2].at)) < 0.1, "a view saved over the first camera comes back")
	_key(control, KEY_O)
	_check(hud.director, "O turns the auto camera on from there")

	var fighters := hud.voyagers()
	var a = fighters[0]
	var b = fighters.filter(func(c) -> bool: return c.team != a.team)[0]
	for c in [a, b]:
		c.global_position = Vector3.ZERO
	var fight := ShotFinder.fight([a, b])
	_check(str(fight.get("text", "")).ends_with(", 1 vs 1"), "a fight is named by its place and sides (%s)" % fight.get("text", ""))
	control.close_requested.emit()
	_check(not control.visible, "closing the Control Window leaves the broadcast")
	_push(get_tree().root, KEY_C)
	_check(control.visible, "C opens it again")


func _graphics(hud: SpectatorHud) -> void:
	var g := hud.graphics
	var control := hud.control
	hud.set_director(false)
	_check(await _until(func() -> bool: return BroadcastStats.damage(hud.stats()).size() == hud.voyagers().size(), 15.0),
		"every Voyager's damage arrives (%s)" % [hud.stats()])
	_check(await _until(func() -> bool: return not hud.stats().get("samples", {}).is_empty(), 15.0) and int(hud.stats().samples[0][0]) > 0, "and the gold since the start")
	# Bots far apart: no fight takes a graphic down while they are checked.
	BroadcastGraphics.hide_in_fights = false
	_check(BroadcastStats.gold_sources(hud.stats()).size() == Scoreboard.display_teams().size(), "and where each team's gold came from")
	for what in ["team", "player", "duel", "damage", "gold", "sources"]:
		_check(g.press(what) and g.up == what, "%s comes up" % what)
		await _wait(0.6)
		_check(g._band.is_visible_in_tree() and g._band.board == what and not hud._board.visible, "%s takes the scoreboard's place" % what)
		await _shot(what)
	control._tabs[ControlWindow.GRAPHICS].pressed.emit()
	for size: Vector2i in [control.min_size, ControlWindow.START_SIZE]:
		control.size = size
		await _wait(0.3)
		var low := 0.0
		var wide := 0.0
		for b: Control in control._graphics.values() + [control._keep, control._hide_in_fights, control._picked, control._up_note]:
			low = maxf(low, b.get_global_rect().end.y)
			wide = maxf(wide, b.get_global_rect().end.x)
		_check(low <= control.size.y - 16.0 and wide <= control.size.x - 16.0, "every graphic's button fits a %d x %d Control Window (%d, %d)" % [size.x, size.y, wide, low])
		if _shots != "":
			await RenderingServer.frame_post_draw
			control.get_texture().get_image().save_png(_shots.path_join("control_graphics_%d.png" % size.x))
	_check(g.press("bonds") == not MatchBonds.of(hud.voyagers()).is_empty(), "Bonds come up only when there are some")
	g.take_down()
	_check(not g.press("tower") and not g.press("ordnance") and g.offer().is_empty(), "nothing to explain before a tower is bought back")
	var now := int(Game.match_time)
	var happened := func() -> void:
		hud.stats()["rebuilt"] = [now, 1, 300, 40, 450]
	happened.call()
	_check(g.offer().size() == 2 and g.offer()[0] == "tower", "a tower bought back is offered to the caster")
	control._show_graphics()
	_check(control._graphics.tower.modulate == ControlWindow.OFFERED and not control._graphics.tower.disabled, "its button lights up")
	_check(g.press("tower") and g.offer().is_empty(), "and it comes up")
	get_tree().process_frame.connect(happened)
	await _wait(0.5)
	_check(g._band.is_visible_in_tree() and g._band.board == "tower", "in the scoreboard's place")
	await _shot("tower")
	get_tree().process_frame.disconnect(happened)
	g._band.board = "ordnance"
	await _wait(0.3)
	_key(control, KEY_F5)
	await _wait(0.2)
	control._show_graphics()
	var how := HowItWorks.instance(get_tree())
	_check(how.topic == "tower" and not control._to_match.disabled, "F5 in the Control Window explains it full screen")
	control._to_match.pressed.emit()
	_check(how.topic == "", "and Back To Match ends that")
	g.take_down()
	g.press("gold")
	await _wait(0.4)
	_check(g.up == "gold", "Gold Story again")
	g.press("gold")
	await _wait(0.4)
	_check(g.up == "" and not g._band.visible and hud._board.visible, "the same press puts it away and the scoreboard comes back")

	control._rows[0].pressed.emit()
	_key(control, KEY_P)
	_check(g.up == "player" and is_same(g._band.subject, hud.voyagers()[0]), "P in the Control Window shows the player just picked")
	control._rows[1].pressed.emit()
	_check(is_same(g._band.subject, hud.voyagers()[1]), "picking another player moves the card on to them")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	control._rows[0].gui_input.emit(click)
	_key(control, KEY_H)
	_check(g.up == "duel" and is_same(g._band.subject, hud.voyagers()[1]) and is_same(g._band.rival, hud.voyagers()[0]), "a right-click picks who they are compared with")
	control._rows[0].gui_input.emit(click)
	_check(g._band.rival != null and g._band.rival.team != g._band.subject.team, "and another one leaves it to the app")

	g.left = 0.1
	await _wait(0.4)
	_check(g.up == "", "a graphic leaves by itself")
	g.set_keep(true)
	g.press("team")
	g.left = 0.1
	await _wait(0.4)
	_check(g.up == "team", "unless it is kept up")
	hud.set_hud_hidden(true)
	await _wait(0.1)
	_check(g._band.is_visible_in_tree(), "it stays on a Clean Shot")
	hud.set_hud_hidden(false)
	BroadcastGraphics.hide_in_fights = true
	g._fighting = false
	for c in hud.voyagers():
		c.global_position = Vector3.ZERO
		c.hp = 1.0
	g._look()
	_check(g.up == "" or hud.voyagers().size() < 4, "a fight takes it down")
	await _wait(0.4)
	_check(control._hide_in_fights.text.ends_with(": On"), "the Control Window says so")
	g.take_down()
	g.set_keep(false)

	_check(not g.press("stands") and g.up == "", "As It Stands is for Stage 1 matches")
	_check(not g.press_scene(BroadcastGraphics.STANDINGS) and not g.press_scene(BroadcastGraphics.PLAYER), "a scene with nothing to show doesn't come up")
	var pages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/event_pages/pages.json"))
	g.feed.take(pages.upper_final_done)
	await _wait(0.4)
	_check(not control._standings.disabled, "with a tournament's results the Standings can be shown")
	_check(control._voyagers.disabled and control._voyagers.tooltip_text != "", "Voyager Stats wait for a page that has them")
	g.feed._on_voyagers(HTTPRequest.RESULT_SUCCESS, 200, [], FileAccess.get_file_as_bytes("res://tests/fixtures/event_pages/voyagers.json"))
	await _wait(0.4)
	_key(control, KEY_G)
	await _wait(0.4)
	_check(how.topic == HowItWorks.VOYAGERS and not control._voyagers.disabled, "and G brings them up")
	_key(control, KEY_G)
	control._standings.pressed.emit()
	await _wait(0.2)
	_check(g._standings.is_visible_in_tree() and ObsLink.moment(_net) == ObsLink.STANDINGS, "over the match, with OBS on their scene")
	await _shot("standings")
	control._to_match.pressed.emit()
	await _wait(0.2)
	_check(not g._standings.visible and ObsLink.moment(_net) == ObsLink.MATCH, "and Back To Match ends it")
	hud._final_rows = [MatchStats.row_of(hud.voyagers()[0]).merged({"mvp": true}, true)] if hud.voyagers()[0].stats != null else []
	if not hud._final_rows.is_empty():
		_check(g.press_scene(BroadcastGraphics.PLAYER), "the Player Of The Match shows")
		await _shot("player_of_the_match")
		g.show_scene("")
	g.press("damage")
	await _wait(0.5)
	if _shots != "":
		await RenderingServer.frame_post_draw
		control.get_texture().get_image().save_png(_shots.path_join("control.png"))
	g.feed.data = {}


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(name: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(_shots.path_join(name + ".png"))


func _key(window: Window, code: Key) -> void:
	window.window_input.emit(_event(code))


func _push(window: Window, code: Key) -> void:
	window.push_input(_event(code))


func _event(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func _hud() -> SpectatorHud:
	var found := get_tree().root.find_children("*", "SpectatorHud", true, false)
	return found[0] if not found.is_empty() else null


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("ALL PASSED" if _failures == 0 else "%d FAILURE(S)" % _failures)
	_net.leave()
	get_tree().quit(1 if _failures > 0 else 0)
