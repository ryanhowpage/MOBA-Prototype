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
	var blue := frame.save_jpg_to_buffer()
	panel._remember(0, 0.0, red)
	panel._remember(1000, 1.0, red)
	panel._remember(11000, 11.0, blue)
	panel.open_clip()
	check(panel._clip.size() == 2 and panel._index == 0, "rewind starts on the oldest retained frame")
	panel._scrub(11000)
	check(not panel._playing and panel._index == 1 and panel._clock.text == "0:11", "scrubbing pauses on the chosen match time")
	panel._remember(22000, 22.0, blue)
	check(panel._history.size() == 1 and panel._clip.size() == 2, "new live samples leave the playing clip intact")
	panel._toggle_play()
	panel._process(1.0)
	check(panel._playing and panel._cursor_ms == 2000 and not Game.paused, "playback advances locally")
	panel.close_clip()
	check(panel._clip.is_empty() and panel._picture.texture == null and not panel._panel.visible, "return to live releases the clip")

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
	target.free()
	print("%d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)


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
