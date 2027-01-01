extends Node
## Smoke test for spectate mode. Start a server, a player to start the match,
## then this:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --stay=40 &
##   godot --headless --path . res://tests/spectator_smoke.tscn -- --port=7777
## (add --map=delta to the server for The Delta; this test reads the map from
## the lobby). It joins with the main menu's Spectate path and checks:
##   - the lobby lists us as a spectator with no seat, and Ready does nothing;
##   - Play takes a seat and Spectate gives it back (if we got in before the
##     draft started);
##   - the draft arrives as no team sees it (no hovers, bans hidden while the
##     ban turn runs);
##   - the match welcomes us with no Voyager, the real client scene builds the
##     spectator HUD and a free camera, and there is no Game.player;
##   - the bottom scoreboard has a row per Voyager with its number key, a
##     click follows, and Ctrl+Shift+wheel zooms past the wheel's range;
##   - every team's Voyagers, towers and cores arrive, and enemies stay drawn
##     with no fog (vision: all teams);
##   - V switches to one team's vision and hides an enemy Voyager that team
##     can't see; back to all teams shows it again;
##   - following a Voyager (number key) keeps the camera on it, Space frees it;
##   - the clock comes from the server.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _draft_states: Array = []
## --stay=SECONDS: keep watching this long before quitting (to test the
## server's --spectator-delay, whose stats line shows the held messages).
var _stay := 0.0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--stay="):
			_stay = a.get_slice("=", 1).to_float()
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_net.draft_received.connect(func(st): _draft_states.append(st))
	var referee := "--delay-referee" in OS.get_cmdline_user_args()
	var observer := "--delay-observer" in OS.get_cmdline_user_args()
	if referee or observer:
		PlayerProfile._cached = "Delay Ref" if referee else "Delay Observer"
		_net.join_password = "ref" if referee else ""
	_net.want_spectate = true
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts (%d)" % port)
	if referee or observer:
		_test_live_delay(referee)
	else:
		_run()


func _test_live_delay(referee: bool) -> void:
	var stamps := []
	_net.lobby_received.connect(func(info: Dictionary):
		stamps.append([float(info.comp.spectator_delay), Time.get_ticks_msec()]))
	if not await _until(func(): return _net.watch_ready and "Delay Observer" in _net.lobby.spectators and "Delay Ref" in _net.lobby.spectators, 80.0):
		_check(false, "both spectators joined a live match")
		_finish()
		return
	if referee:
		_net.send_lobby_rules({"spectator_delay": 120.0})
		_check(await _until(func(): return _net.lobby.comp.spectator_delay == 120.0, 3.0), "spectating referee receives the live rule change immediately")
		await get_tree().create_timer(4.0).timeout
		_net.send_lobby_rules({"spectator_delay": 0.0})
	else:
		var active := await _until(func(): return _net.display_spectator_delay == 120.0, 8.0)
		_check(active and _net.lobby.comp.spectator_delay == 0.0, "spectator sees delay setting while game updates remain queued")
	var saw_delay := await _until(func(): return stamps.any(func(entry): return entry[0] == 120.0), 12.0)
	_check(saw_delay, "delay-on update delivered during the test")
	var delayed_at := -1
	for entry in stamps:
		if entry[0] == 120.0:
			delayed_at = entry[1]
	if saw_delay:
		_check(await _until(func(): return stamps[-1][0] == 0.0, 8.0), "delay disabled live")
		if not referee:
			_check(stamps[-1][1] - delayed_at < 1500, "turning delay off immediately flushes the older queued update")
	_finish()


func _run() -> void:
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server sent its lobby (this test needs a server and a player running, see this file's header)")
		_finish()
		return
	var l := _net.lobby
	_check(l.get("spectator", false) and _net.spectating, "the server has us as a spectator")
	_check(int(l.get("team", -1)) == -1 and int(l.get("seat", -1)) == -1, "spectators take no seat")
	_check(l.get("spectators", []).size() >= 1, "the lobby lists spectators (%s)" % [l.get("spectators", [])])
	var seated := 0
	for row in l.get("seats", []):
		for s in row:
			if int(s.peer) == int(l.you):
				seated += 1
	_check(seated == 0, "no seat holds our peer id")
	_net.send_ready(true)
	await get_tree().create_timer(0.4).timeout

	# Play, then Spectate again, while the lobby is still open.
	if _net.lobby.get("phase", "") == DedicatedServer.PHASE_LOBBY:
		_net.send_spectate(false)
		var took := await _until(func(): return int(_net.lobby.get("team", -1)) >= 0 or _net.lobby.phase != DedicatedServer.PHASE_LOBBY, 3.0)
		if _net.lobby.phase == DedicatedServer.PHASE_LOBBY:
			_check(took and not _net.spectating, "Play takes a seat (team %s)" % _net.lobby.get("team"))
			_net.send_spectate(true)
			var back := await _until(func(): return _net.spectating or _net.lobby.phase != DedicatedServer.PHASE_LOBBY, 3.0)
			_check(back and _net.spectating and int(_net.lobby.get("team", -1)) == -1, "Spectate gives the seat back")
		else:
			print("SKIP  the draft started before the seat swap could run")
	else:
		print("SKIP  the lobby had already closed: no seat swap test")

	if not await _until(func(): return _net.watch_ready, 90.0):
		_check(false, "the match welcomed us as a spectator")
		_finish()
		return
	_check(_net.my_champ_id == 0 and _net.my_team == -1, "welcomed with no Voyager and no team")
	if not _draft_states.is_empty():
		var any_hover := false
		var hidden_ok := true
		for st in _draft_states:
			for row in st.get("teams", []):
				for s in row:
					if str(s.get("hover", "")) != "":
						any_hover = true
			if st.get("phase", "") == Draft.PHASE_BAN:
				for row in st.get("bans", []):
					for b in row:
						if b != null and str(b) != "" and str(b) != "?":
							hidden_ok = false
		_check(not any_hover, "the draft shows no team's hovers to spectators")
		_check(hidden_ok, "bans stay hidden from spectators during the ban turn")
	else:
		print("SKIP  joined after the draft: no draft checks")

	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await get_tree().create_timer(2.5).timeout
	_check(Game.spectating and Game.player == null, "spectating, with no player Voyager")
	_check(world._spec_hud != null and world._hud == null and Game.camera is CameraRig, "spectator HUD and camera are up, no player HUD")
	var teams := int(_net.lobby.get("team_count", 2))
	var size := int(_net.lobby.get("team_size", 1))
	var per_team := {}
	var cores := 0
	var towers := {}
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		if u.is_champion:
			per_team[u.team] = per_team.get(u.team, 0) + 1
		elif u is CoreStructure:
			cores += 1
		elif u is Tower:
			towers[u.team] = true
	var all_teams := per_team.size() == teams
	for t in per_team:
		all_teams = all_teams and per_team[t] == size
	_check(all_teams, "every team's Voyagers arrive (%s, want %d teams of %d)" % [per_team, teams, size])
	_check(cores == teams and towers.size() == teams, "every team's towers and core arrive (%d cores)" % cores)
	var known_champs := 0
	for d in _net.known_units.values():
		if d.kind == "champion":
			known_champs += 1
	_check(known_champs == teams * size, "the server sends every Voyager's position, not just one team's (%d)" % known_champs)

	# No fog: every living Voyager is drawn.
	_check(Game.viewer_team() == -1, "vision starts on all teams")
	var drawn := true
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive and not u.visible:
			drawn = false
	_check(drawn, "every living Voyager is drawn with no fog")

	# One team's vision: someone far from team 0 is hidden.
	var hud: SpectatorHud = world._spec_hud
	hud.cycle_vision()
	await get_tree().create_timer(0.3).timeout
	var vt := Game.spectate_team
	_check(vt >= 0, "V switches to one team's vision (%s)" % Game.team_name(vt) if vt >= 0 else "V switches vision")
	var hidden_enemy = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive and u.team != vt and not Game.can_see(vt, u):
			hidden_enemy = u
			break
	if hidden_enemy != null:
		_check(not hidden_enemy.visible, "%s, out of %s's sight, is hidden" % [hidden_enemy.unit_name, Game.team_name(vt)])
		for i in Scoreboard.display_teams().size():
			hud.cycle_vision()
		await get_tree().create_timer(0.3).timeout
		_check(Game.spectate_team == -1 and hidden_enemy.visible, "all teams again shows %s" % hidden_enemy.unit_name)
	else:
		print("SKIP  every enemy was in %s's sight: no hidden check" % Game.team_name(vt))
		while Game.spectate_team != -1:
			hud.cycle_vision()

	# Follow the second Voyager in the list (number key 2), then free camera.
	var key := InputEventKey.new()
	key.physical_keycode = KEY_2
	key.pressed = true
	hud._unhandled_input(key)
	await get_tree().create_timer(0.5).timeout
	var target = hud.following
	var cam: CameraRig = Game.camera
	_check(target != null and target.is_champion, "2 follows a Voyager (%s)" % (target.unit_name if target != null else "none"))
	if target != null:
		var focus := cam.position - CameraRig.BASE_OFFSET * cam.zoom
		_check(Game.flat_dist(focus, target.global_position) < 1.5, "the camera stays on it")
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	hud._unhandled_input(space)
	await get_tree().create_timer(0.2).timeout
	_check(hud.following == null and not cam.locked and cam.follow == null, "Space frees the camera")

	# O: the auto director takes the camera; picking a Voyager hands it back.
	hud._unhandled_input(_key(KEY_O))
	await get_tree().create_timer(0.3).timeout
	_check(hud.director and hud.following != null and cam.follow == hud.following,
		"O turns on the auto director and it picks a Voyager (%s)" % SpectatorHud._name_of(hud.following))
	var lone = hud._order[0]
	_check(SpectatorHud.fight_score(lone, [lone]) == 0.0, "a Voyager alone scores no fight")
	hud._unhandled_input(_key(KEY_1))
	_check(not hud.director and hud.following == hud._order[0], "picking a Voyager turns the director off")
	hud._unhandled_input(_key(KEY_SPACE))
	# I: the gold graph samples each team's net worth.
	hud._unhandled_input(_key(KEY_I))
	await _until(func(): return hud.gold_history.size() >= 2, 12.0)
	var lines: Dictionary = hud.gold_lines()
	var want := 1 if Scoreboard.display_teams().size() == 2 else Scoreboard.display_teams().size()
	_check(hud._graph.visible and hud.gold_history.size() >= 2 and lines.size() == want,
		"I shows the gold graph (%d samples, %d lines)" % [hud.gold_history.size(), lines.size()])
	hud._unhandled_input(_key(KEY_I))
	# U: hide the HUD, then bring it back.
	hud._unhandled_input(_key(KEY_U))
	var hidden := not hud.visible
	hud._unhandled_input(_key(KEY_U))
	_check(hidden and hud.visible, "U hides the HUD and brings it back")

	# The bottom scoreboard replaced the top-left list: a row per Voyager,
	# its number key on the row, and a click on a row follows it.
	var board: SpectatorScoreboard = hud._board
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := hud.get_viewport().get_visible_rect().size
	_check(board != null and board.visible and not ("_list" in hud), "the spectator scoreboard is up and the top-left list is gone")
	# On screen: a small window shrinks the panels, and the margin with them.
	var at := board.get_global_rect()
	var board_bottom := at.end.y
	_check(absf(board_bottom - (vp.y - 8.0 * hud._panels.scale.y)) < 1.0 and absf(at.get_center().x - vp.x / 2.0) < 1.0,
		"it sits centered along the bottom of the screen (bottom %.0f of %.0f)" % [board_bottom, vp.y])
	_check(board._row_hits.size() == hud._order.size() and hud._order.size() > 0,
		"one row per Voyager (%d of %d)" % [board._row_hits.size(), hud._order.size()])
	_check(SpectatorScoreboard.key_label(0) == "1" and SpectatorScoreboard.key_label(9) == "0", "rows show their number keys (1 ... 0)")
	if hud._order.size() >= 3:
		var pick = hud._order[2]
		var rect: Rect2 = Rect2()
		for h in board._row_hits:
			if h[1] == pick:
				rect = h[0]
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = rect.get_center()
		board._gui_input(click)
		_check(hud.following == pick, "clicking a row follows that Voyager (%s)" % SpectatorHud._name_of(pick))
		hud._unhandled_input(_key(KEY_SPACE))
	_check(hud._help.text.contains("Ctrl+Shift+Wheel") and hud._help.text.begins_with("1-0"), "the help line lists the spectator keys")
	# The referee's Spectator Delay box sits just above the minimap, on screen.
	var banners := world.find_children("*", "PauseBanner", false, false)
	var delay_box: Control = null
	if not banners.is_empty():
		for ch in banners[0].get_children():
			if ch is HBoxContainer:
				delay_box = ch
	_check(delay_box != null and delay_box.offset_bottom < 0.0 and delay_box.offset_top < delay_box.offset_bottom
		and delay_box.offset_bottom <= -PauseBanner.minimap_top(),
		"the Spectator Delay box sits above the minimap (%s)" % (str(delay_box.offset_top) + ".." + str(delay_box.offset_bottom) if delay_box != null else "missing"))
	# Ctrl+Shift+wheel zooms past the plain wheel's range.
	var z0 := cam.zoom
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.ctrl_pressed = true
	wheel.shift_pressed = true
	for i in 30:
		cam._unhandled_input(wheel)
	_check(cam.zoom > CameraRig.ZOOM_RANGE.y, "Ctrl+Shift+wheel zooms the spectator camera out past the wheel's limit (%.2f, was %.2f)" % [cam.zoom, z0])
	cam.zoom = z0

	var t0 := Game.match_time
	await get_tree().create_timer(1.5).timeout
	_check(Game.match_time > t0 and Game.match_time > 1.0, "the match clock comes from the server (%.1f s)" % Game.match_time)
	if _stay > 0.0:
		await get_tree().create_timer(_stay).timeout
	hud.set_hud_hidden(true)
	hud._on_match_ended(Game.TEAM_BLUE)
	await get_tree().process_frame
	_check(hud._post_game.is_visible_in_tree(), "a match ending with the HUD hidden still shows results")
	_check(hud._post_game.in_summary() and not hud.visible, "on the Summary")
	hud.set_hud_hidden(false)
	_check(not hud.visible, "which the HUD stays out of")
	hud._post_game.open_tab("Scoreboard")
	_check(hud.visible, "until another tab opens")
	Input.action_press("spectate_scoreboard")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(hud._scores.is_visible_in_tree() and not hud._post_game.is_visible_in_tree(), "holding the scoreboard key shows scores over results")
	var field := LineEdit.new()
	hud.add_child(field)
	field.grab_focus()
	await get_tree().process_frame
	_check(not hud._scores.is_visible_in_tree() and hud._post_game.is_visible_in_tree(), "scoreboard input leaves results visible while editing text")
	Input.action_release("spectate_scoreboard")
	field.queue_free()
	_finish()


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	return e


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return cond.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
