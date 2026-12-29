extends Node

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	var lobby := {"referee": true, "in_match": true, "comp": {"draft": "tournament"}}
	check(RefereeReplay.eligible(lobby, true, false), "a tournament referee spectator can rewind")
	check(not RefereeReplay.eligible(lobby, false, false) and not RefereeReplay.eligible(lobby, true, true), "a seated player or offline replay has no channel")
	lobby.referee = false
	check(not RefereeReplay.eligible(lobby, true, false), "a regular watcher has no channel")
	var panel := RefereeReplay.new()
	add_child(panel)
	var frame := Image.create_empty(8, 8, false, Image.FORMAT_RGB8)
	frame.fill(Color.RED)
	var red := frame.save_jpg_to_buffer()
	frame.fill(Color.BLUE)
	panel._remember(0, 0.0, red)
	panel._remember(1000, 1.0, red)
	panel._encode(frame, 11000, 11.0)
	panel.open_clip()
	check(panel._clip.size() == 2 and panel._index == 0, "rewind starts on the oldest retained frame")
	panel._scrub(11000)
	check(not panel._playing and panel._index == 1 and panel._clock.text == "0:11", "scrubbing pauses on the chosen match time")
	panel._encode(frame, 22000, 22.0)
	panel._finish_encode()
	check(panel._history.size() == 1 and panel._clip.size() == 2, "new live samples leave the playing clip intact")
	panel._toggle_play()
	panel._process(1.0)
	check(panel._playing and panel._cursor_ms == 2000 and not Game.paused, "playback advances locally")
	panel.close_clip()
	check(panel._clip.is_empty() and panel._picture.texture == null and not panel._panel.visible, "return to live releases the clip")

	panel._encode(frame, 23000, 23.0)
	panel._discard()
	panel._finish_encode()
	check(panel._history.is_empty(), "a pending frame cannot survive losing referee access")

	var lobby_server := DedicatedServer.new()
	var row := PauseBanner.make_delay_control(lobby_server)
	add_child(row)
	MatchLoading._cut_outside_signals(row)
	row.get_child(1).free()
	check(lobby_server.lobby_received.get_connections().is_empty(), "the delay control disconnects before its row is freed")
	row.free()
	lobby_server.free()

	if DisplayServer.get_name() != "headless":
		var camera := Camera3D.new()
		add_child(camera)
		camera.current = true
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		mesh.position.z = -3.0
		add_child(mesh)
		panel._history.clear()
		await get_tree().create_timer(1.5).timeout
		check(panel._history.size() >= 2, "secondary viewport captured the live camera")
		if panel._history.size() >= 2:
			panel.open_clip()
			var captured := Image.new()
			captured.load_jpg_from_buffer(panel._clip.back().jpg)
			check(captured.get_pixel(captured.get_width()/2, captured.get_height()/2) != captured.get_pixel(2, 2), "recorded frames contain the live world geometry")
			panel.close_clip()

	var path := "user://referee-test-%d.rrep" % Time.get_ticks_usec()
	var log := PlayerOrderLog.new()
	check(log.open(path, {"protocol": 1, "map": "prime", "started_at": "test"}, "cup:GF"), "open an order sidecar")
	var target := Node.new()
	target.set_meta("net_id", 14)
	log.sample_visibility({0: []}, {14: target})
	log.sample_visibility({0: [target]}, {14: target})
	log.record(3, 0, 2, "attack", {"target_id": 14}, 2.0, true)
	log.record(3, 0, 2, "move", {"pos": Vector2(1, -4)}, 2.0)
	log.close()
	var rows := FileAccess.get_file_as_string(log.path).strip_edges().split("\n")
	var header: Dictionary = JSON.parse_string(rows[0])
	var attack: Dictionary = JSON.parse_string(rows[1])
	var move: Dictionary = JSON.parse_string(rows[2])
	check(header.version == 1 and header.replay == path.get_file() and header.event_match == "cup:GF", "versioned log identifies its replay and match")
	check(attack.target_visible and attack.target_visible_ms >= 0 and attack.args.target_id == 14, "server-sampled target visibility accompanies an explicit attack")
	check(move.seq == 2 and move.t_ms >= attack.t_ms and move.match_s == 2 and move.peer == 3 and move.team == 0 and move.seat == 2 and move.args.pos == [1.0, -4.0], "order identity, sequence, clocks and ground coordinates round-trip")
	check(not ReplayShare.valid_name(log.path.get_file()), "the order log is private to the server")
	DirAccess.remove_absolute(log.path)
	_check_prune()
	await _check_match_replay()
	target.free()
	print("%d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)


func _check_match_replay() -> void:
	var dir := "user://referee-stream-%d" % Time.get_ticks_usec()
	var rec := ReplayRecorder.new()
	check(rec.open(dir, {"map": "prime"}), "open in-progress tournament recording")
	rec.enable_seeking()
	var server := DedicatedServer.new()
	server.is_server = true
	server.phase = DedicatedServer.PHASE_MATCH
	server.world = self
	server.replay_keep = 0
	server._rec = rec
	server.comp.draft_format = Competition.FORMAT_TOURNAMENT
	server._referees[2] = true
	server._peers[2] = {}
	server._spectators[3] = {"welcomed": true}
	server._spectators[4] = {"welcomed": true}
	server._referees[4] = true
	check(not server._can_review(2) and not server._can_review(3), "players with admin credentials and ordinary spectators receive nothing")
	server.comp.paused = true
	check(server._can_review(4), "spectating referee can review while paused")
	server.comp.paused = false
	check(server._can_review(4), "review remains available after resume")
	var row := [7, 100, 200, 0, 90, 100, 1, 0, 0, 0, 0, 0]
	rec.add(&"_spawn", [[{"id": 7, "team": 1, "kind": "champion", "name": "Roche"}]])
	rec.add(&"_snapshot", [1, DedicatedServer._pack_row(row, DedicatedServer.ROW_ALL)])
	var early := RefereeTimeline.new()
	check(early.load_chunk(rec.chunk_at(0.0)), "open before the first five-second flush")
	rec._t0 -= 5100
	rec.add(&"_watch", [{"match_time": 5.1}])
	rec._t0 -= 1000
	row[4] = 42
	rec.add(&"_snapshot", [2, DedicatedServer._pack_row(row, 8)])
	rec._t0 -= 1000
	rec.add(&"_watch", [{"match_time": 7.1}])
	var first := rec.chunk_at(1)
	var tail := rec.chunk_at(6.5)
	check(rec.chunk_at(-1).is_empty() and rec.chunk_at(INF).is_empty() and rec.chunk_at(100).is_empty(), "reject invalid recording ranges")
	var view := RefereeTimeline.new()
	check(view.load_chunk(tail), "read the unflushed tail")
	view.seek(6.5)
	check(view.rows.has(7) and view.rows[7][4] == 42 and view.rows[7][5] == 100 and view.units[7].name == "Roche", "seek directly into a delta chunk with spawn and unchanged fields")
	view.seek(5.5)
	check(view.rows.has(7) and view.rows[7][4] == 90, "backward seek restores the checkpoint")
	check(view.load_chunk(first), "read the first flushed block while recording")
	view.seek(1)
	check(view.rows.has(7) and view.rows[7][4] == 90, "rewind across the chunk boundary")
	var client := DedicatedServer.new()
	client.spectating = true
	client.lobby = {"referee": true, "in_match": true, "comp": {"draft": "tournament"}}
	client.known_units[99] = {}
	var panel := RefereeMatchReplay.new()
	panel.net = client
	panel._retry_at = Time.get_ticks_msec() + 10000
	add_child(panel)
	panel._request = 12
	panel._requested_at = 0.0
	client._review_chunk(12, rec.duration, first)
	var paused := Game.paused
	Game.paused = true
	panel._process(1.0)
	check(panel._cursor == 1.0 and Game.paused, "playback advances during a live pause")
	panel._scrub(6.5)
	panel._request = 13
	panel._requested_at = 6.5
	client._review_chunk(12, rec.duration, first)
	client._review_chunk(13, rec.duration, tail)
	check(not panel._playing and panel.timeline.rows.has(7) and panel.timeline.rows[7][4] == 42, "scrub pauses and stale responses cannot replace the requested chunk")
	Game.paused = false
	panel._toggle_play()
	panel._process(0.1)
	check(panel._cursor > 6.5 and not Game.paused, "playback continues when unpaused")
	panel.close()
	check(panel.timeline.rows.is_empty() and not panel.visible and client.known_units.has(99), "return to live drops replay data without resetting the live view")
	Game.paused = paused
	await _check_transport(server, client)
	client.free()
	server._rec = null
	rec.close()
	check(ReplayRecorder.load_file(rec.path).messages.size() == 5, "ordinary offline playback retains the original messages")
	DirAccess.remove_absolute(rec.path)
	DirAccess.remove_absolute(dir)
	server.free()


# Use two local multiplayer branches to exercise the real RPC sender gate.
func _check_transport(server: DedicatedServer, client: DedicatedServer) -> void:
	var host := ENetMultiplayerPeer.new()
	host.set_bind_ip("127.0.0.1")
	var port := 0  # Ephemeral loopback port unless the runner assigned one.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = arg.get_slice("=", 1).to_int()
	if DedicatedServer.open_server(host, port, 1) != OK:
		check(false, "open replay test server")
		return
	var guest := ENetMultiplayerPeer.new()
	if DedicatedServer.open_client(guest, "127.0.0.1", host.host.get_local_port()) != OK:
		check(false, "open replay test client")
		host.close()
		return
	var branches := []
	for endpoint in [server, client]:
		var branch := Node.new()
		branch.name = "Host" if endpoint == server else "Guest"
		add_child(branch)
		branches.append(branch)
		var api := SceneMultiplayer.new()
		get_tree().set_multiplayer(api, branch.get_path())
		api.multiplayer_peer = host if endpoint == server else guest
		endpoint.name = "Relay"
		branch.add_child(endpoint)
		endpoint.set_process(false)
	var until := Time.get_ticks_msec() + 3000
	while server.multiplayer.get_peers().is_empty() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	var peer := guest.get_unique_id()
	var received := []
	client.referee_chunk.connect(func(n, _length, _bytes): received.append(n))
	if not server.multiplayer.get_peers().is_empty():
		server._spectators[peer] = {"tokens": 10.0, "welcomed": true}
		server._leader = peer
		server._referees.clear()
		client.rpc_review_chunk.rpc_id(1, 41, 1.0)
		await get_tree().create_timer(0.15).timeout
		server._referees[peer] = true
		server._peers[peer] = {"tokens": 10.0}
		client.rpc_review_chunk.rpc_id(1, 42, 1.0)
		await get_tree().create_timer(0.15).timeout
		server._peers.erase(peer)
		server.comp.paused = true
		client.rpc_review_chunk.rpc_id(1, 43, 1.0)
		client.rpc_review_chunk.rpc_id(1, 44, 1.0)
		await get_tree().create_timer(0.4).timeout
		check(received == [43], "only the authenticated spectator receives a response and bursts are bounded")
		server.comp.paused = false
		var hud := RefereeReplay.new()
		hud.net = client
		add_child(hud)
		check(hud.full_button.focus_mode == Control.FOCUS_NONE and hud.replay_button.focus_mode == Control.FOCUS_NONE, "replay openers leave Space for free camera")
		var recording := server._rec
		server._rec = null
		hud.full_button.pressed.emit()
		await get_tree().create_timer(0.4).timeout
		check(hud._full._failed and hud._full._toggle.text == "Retry" and hud._full._status.text == "Recording unavailable", "missing recording reaches the retry state")
		server._rec = recording
		hud._full._toggle.pressed.emit()
		await get_tree().create_timer(0.4).timeout
		check(is_instance_valid(hud._full) and hud._full.timeline.rows.has(7), "live referee opens a server recording through the HUD")
		if is_instance_valid(hud._full):
			var drag := InputEventMouseMotion.new()
			drag.button_mask = MOUSE_BUTTON_MASK_LEFT
			drag.relative = Vector2(12, 4)
			hud._full._camera_input(drag)
			check(hud._full._center != Vector2.ZERO, "the replay camera pans independently")
			_check_live_camera(hud._full)
		client.replay_reset.emit()
		await get_tree().process_frame
		check(not is_instance_valid(hud._full), "match change clears the old recording")
		hud.full_button.pressed.emit()
		client.lobby.referee = false
		client.lobby_received.emit(client.lobby)
		await get_tree().process_frame
		check(not is_instance_valid(hud._full), "revoking the role immediately destroys playback")
		hud.queue_free()
	else:
		check(false, "connect replay test peers")
	guest.close()
	host.close()
	for branch in branches:
		branch.remove_child(branch.get_child(0))
		get_tree().set_multiplayer(null, branch.get_path())
		branch.queue_free()


func _check_live_camera(replay: RefereeMatchReplay) -> void:
	var live := SpectatorHud.new()
	var cam := CameraRig.new()
	cam.key_pan = true
	cam.locked = false
	add_child(cam)
	add_child(live)
	live.cam = cam
	live.set_director(true)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = replay._map.size * 0.5
	var live_zoom := cam.zoom
	var replay_zoom := replay._zoom
	replay._camera_input(wheel)
	cam._unhandled_input(wheel)
	check(replay._zoom > replay_zoom and cam.zoom == live_zoom, "wheel zooms the replay map only")
	wheel.ctrl_pressed = true
	wheel.shift_pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	cam._unhandled_input(wheel)
	check(cam.zoom == live_zoom, "modified wheel cannot zoom the live camera under replay")
	var before := cam._focus
	Input.action_press("spectate_pan_up")
	Input.action_press("spectate_scoreboard")
	live._process(0.0)
	cam._process(0.1)
	check(live.director and not live._scores.visible, "replay blocks held spectator shortcuts without cancelling director")
	check(cam._focus == before, "replay keeps the live free camera still during key and edge pan")
	Input.action_release("spectate_pan_up")
	Input.action_release("spectate_scoreboard")
	live.free()
	cam.free()


func _check_prune() -> void:
	var dir := "user://referee-prune-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var names := ["replay_2026-12-01", "replay_2026-12-02"]
	for stem in names:
		for ext in [".rrep", ".orders.jsonl", ".integrity.json"]:
			var file := FileAccess.open(dir.path_join(stem + ext), FileAccess.WRITE)
			file.store_line("retention fixture")
			file.close()
	var server := DedicatedServer.new()
	server.replay_dir = dir
	server.replay_keep = 1
	server._prune_replays()
	var left := DirAccess.get_files_at(dir)
	check(left.size() == 3 and left.has(names[1] + ".rrep") and left.has(names[1] + ".orders.jsonl") and left.has(names[1] + ".integrity.json"), "pruning deletes old orders and reports with their replay")
	for path in left:
		DirAccess.remove_absolute(dir.path_join(path))
	DirAccess.remove_absolute(dir)
	server.free()
