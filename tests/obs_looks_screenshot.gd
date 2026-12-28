extends Node
## Pictures of what the Relay Spectator draws for its OBS scenes, with the boxes
## for the casters' cameras (core/obs_looks.gd). Needs a display:
##   godot --path . --resolution 1920x1080 res://tests/obs_looks_screenshot.tscn -- --shots=FOLDER --spectator
## saves the draft boards, the standings and the home screen. With --port=N, and a server with
## nobody on it there, it saves the match and the replay's band instead.
## The files are named after the scenes, so tests/obs_link_smoke.gd can show them
## in a real OBS (--picture=FOLDER).

var _shots := "user://"
var _link: ObsLink


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	# As if OBS had the scenes open. The link itself stays off.
	_link = ObsLink.instance(get_tree())
	_link.on = false
	_link._ws = WebSocketPeer.new()
	_link.collection = ObsLink.COLLECTION
	_link.scene = ObsLink.MATCH
	if port > 0:
		await _match(port)
	else:
		await _boards()
	get_tree().quit()


func _cameras(count: int, three := false) -> void:
	for s: String in [ObsLink.DRAFT, ObsLink.MATCH, ObsLink.STANDINGS]:
		var list := []
		for i in mini(count, ObsLooks.boxes(s, count, three).size()):
			list.append({"box": ObsLooks.boxes(s, count, three)[i], "name": ["Ana Example", "Ben Example"][i], "who": i})
		_link._shown[s] = list


func _boards() -> void:
	await _draft("Draft", 2, 5, 2)
	await _draft("draft_one_camera", 2, 5, 1)
	await _draft("draft_no_camera", 2, 5, 0)
	await _draft("draft_delta", 3, 3, 2)
	var pages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/event_pages/pages.json"))
	var feed := EventFeed.instance(get_tree())
	var board := StandingsBoard.new()
	board.feed = feed
	add_child(board)
	BroadcastGraphics.fit(board, get_viewport().get_visible_rect().size)
	_cameras(2)
	feed.take(pages.round3_done)
	await _shot("Standings")
	_cameras(1)
	feed.data = {}
	feed.take(pages.upper_final_done)
	feed.last_done = "UF"
	await _shot("standings_bracket")
	board.free()
	_link.on = true
	_link.set_process(false)
	_link.has_cameras = true
	_link.ready_to_switch = true
	_link.webcam_list = [["Desk Cam", "a"], ["Side Cam", "b"]]
	_link.webcams = ["a", ""]
	_link.casters = ["Ana Example", ""]
	_link.note = "Linked. On Waiting"
	var home: Node = load(SpectatorApp.HOME_SCENE).instantiate()
	add_child(home)
	await _shot("home")


func _draft(file: String, teams: int, size: int, cameras: int) -> void:
	var pool := ChampionSelect.find_champions()
	var d := Draft.new()
	d.tournament = true
	d.setup(load("res://data/draft_rules.tres"), teams, size, pool, 0, 1234)
	for t in teams:
		for i in size:
			d.set_human(t, i, true, 10 + t * 5 + i, "Player %d" % (t * size + i + 1))
	d.start()
	var next := 0
	for i in 9:
		var open: Array = d.state_for(-1).active
		if open.is_empty():
			break
		while next < pool.size() and d.lock(open[0][0], open[0][1], pool[next]) != "":
			next += 1
	var board := BroadcastDraft.new()
	var state := d.state_for(-1)
	if teams == 2:
		state["team_locks"] = [pool.slice(20, 25).map(func(c: ChampionData) -> String: return c.resource_path),
			pool.slice(30, 35).map(func(c: ChampionData) -> String: return c.resource_path)]
	board.comp = {"team_names": ["Deep Field", "Red Shift", "Green Static"].slice(0, teams), "series": 3 if teams == 2 else 1, "games": 1, "series_wins": [1, 0, 0]}
	board.subtitle = "Upper Final"
	add_child(board)
	board.set_state(state)
	_cameras(cameras, teams > 2)
	await _shot(file)
	board.free()


func _match(port: int) -> void:
	# Without a graphics card a full picture takes long enough to lose the server.
	get_tree().root.scaling_3d_scale = 0.3
	RenderingServer.render_loop_enabled = false
	var net := DedicatedServer.instance(get_tree())
	net.want_spectate = true
	net.start_client("127.0.0.1", port)
	while not net.lobby.get("can_watch_bots", false):
		await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	net.welcomed.connect(func(_id: int, _team: int) -> void:
		get_tree().change_scene_to_file.call_deferred("res://net/client.tscn"), CONNECT_ONE_SHOT)
	net.send_start()
	var hud: SpectatorHud = null
	while hud == null or hud.replay == null or not hud.replay.ready_to_play() or hud.voyagers().size() < 2:
		var found := get_tree().root.find_children("*", "CanvasLayer", true, false).filter(func(n: Node) -> bool: return n is SpectatorHud)
		hud = found[0] if not found.is_empty() else null
		await get_tree().process_frame
	hud.control.hide()
	net.lobby["comp"] = {"team_names": ["Deep Field", "Red Shift", "Green Static"].slice(0, Game.teams().size()), "series": 3, "series_wins": [1, 0, 0], "games": 1}
	hud.set_follow(hud.voyagers()[1])
	_cameras(1)
	await get_tree().create_timer(14.0).timeout
	await _shot("Match")
	hud.graphics.press("team")
	await get_tree().create_timer(0.6).timeout
	await _shot("match_team_stats")
	hud.graphics.take_down()
	hud.replay.play_recent()
	hud.replay.set_process(false)
	# Step the band by hand: frames are slow without a graphics card.
	for at in [0.25, 0.5]:
		hud.replay._wipe = at
		hud.replay._band.queue_redraw()
		await _shot("band_%d" % (at * 100))
	hud.replay.set_process(true)
	while hud.replay._landing >= 0.0:
		await get_tree().process_frame
	hud.replay.set_process(false)
	hud.replay._veil.modulate.a = 0.0
	hud.replay._still = null
	hud.replay._wipe = 0.75
	hud.replay._band.show()
	hud.replay._band.queue_redraw()
	await _shot("band_75")
	hud.replay._wipe = 1.0
	hud.replay._band.hide()
	hud.replay._art.show()
	await _shot("Replay")


func _shot(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(_shots.path_join(file + ".png"))
	print("saved ", file)
