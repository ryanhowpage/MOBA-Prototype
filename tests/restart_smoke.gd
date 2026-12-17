extends Node
## Smoke test for the end of an online match, the return to the lobby and the
## next draft. Start the test server (its match ends 12 s after the draft),
## then run this:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7802 --end-after=12 --quick-draft &
##   godot --headless --path . res://tests/restart_smoke.tscn -- --port=7802
## It joins, drafts through the lobby screen into the online match, and
## checks: the post-game screen shows the server's stats and MVP, the client goes back to the lobby,
## the next draft opens a new match with our champion, and the kill feed
## code path (Game.unit_died on puppets) pays no rewards on the client.

var _failures := 0
var _net: DedicatedServer
var _pilot: DraftAutopilot


func _ready() -> void:
	_begin.call_deferred()


func _check_spire_confirmation() -> void:
	var pilot := DraftAutopilot.new()
	var session := DedicatedServer.new()
	pilot.net = session
	session.lobby = {"team": 1, "seat": 0}
	var assigned := "res://data/regolith.tres"
	var state := {"spire": true, "teams": [[{"pick": pilot.champion}], [{"pick": assigned}]],
		"options": [], "confirmed": true, "phase": Draft.PHASE_PICK}
	pilot._on_draft(state)
	_check(pilot.locked == assigned, "a confirmed personal seat is recorded with no offers left")
	pilot.locked = ""
	state.confirmed = false
	state.phase = Draft.PHASE_FINAL
	pilot._on_draft(state)
	_check(pilot.locked == assigned, "a final snapshot records the timed-out seat pick")
	pilot.free()
	session.free()


func _begin() -> void:
	_check_spire_confirmation()
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var port := 7802
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(tree)
	_pilot = DraftAutopilot.new()
	var pilot := _pilot
	pilot.net = _net
	pilot.champion = "res://data/regolith.tres"
	add_child(pilot)
	# Open the lobby screen like the menu does; it opens the match itself.
	_net.lobby_received.connect(func(_i):
		if not tree.current_scene is LobbyScreen and not tree.current_scene is ClientWorld:
			tree.change_scene_to_file("res://net/lobby.tscn"), CONNECT_ONE_SHOT)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await _wait(0.1)
		t += 0.1
	return cond.call()


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var tree := get_tree()
	var ok: bool = await _until(func() -> bool:
		return tree.current_scene is ClientWorld and tree.current_scene.player != null, 60.0)
	_check(ok, "the online match opens with our Voyager")
	if not ok:
		_finish()
		return
	var first_world = tree.current_scene
	var first_world_id: int = first_world.get_instance_id()
	await _wait(1.0)  # the roster (every champion) arrives once a second
	var first_id := _net.my_champ_id

	# Kill-feed path: replaying a death on puppets must not pay anyone.
	var me: Champion = first_world.player
	var gold := me.gold
	var victim = null
	for u in Game.units:
		if u.is_champion and u.team != me.team:
			victim = u
	_check(victim != null, "enemy Voyagers are known (hidden in the fog)")
	if victim != null:
		Game.unit_died.emit(victim, me)
		_check(me.gold == gold, "a replayed kill pays no gold on the client")

	var over: bool = await _until(func() -> bool: return Game.game_over, 20.0)
	_check(over, "the server's match-over reaches the client")
	if over:
		var hud: Hud = tree.current_scene._hud
		var pg: PostGameScreen = hud._post_game
		_check(pg != null and pg.visible, "the post-game screen shows")
		if pg != null:
			var expect := 2 * int(_net.lobby.get("team_size", 1))
			_check(pg.rows.size() == expect and pg.rows == _net.final_stats, "it lists the server's stats for every Voyager (%d of %d)" % [pg.rows.size(), expect])
			_check(not MatchStats.mvp_of(pg.rows).is_empty(), "the server named an MVP: " + str(MatchStats.mvp_of(pg.rows).get("name", "")))
			_check(pg.next_draft_in > 0.0, "it counts down to the next draft (%.0f s)" % pg.next_draft_in)
			var mine := pg.rows.filter(func(r) -> bool: return int(r.id) == _net.my_champ_id)
			_check(mine.size() == 1, "our own row is marked")
	var lobby: bool = await _until(func() -> bool: return tree.current_scene is LobbyScreen, 20.0)
	_check(lobby, "after the results the client goes back to the lobby")
	var next: bool = await _until(func() -> bool:
		var s = tree.current_scene
		return s is ClientWorld and s.get_instance_id() != first_world_id and s.player != null, 60.0)
	_check(next, "the next draft opens a new match with our Voyager")
	if next:
		_check(not Game.game_over, "the new match is running")
		_check(tree.current_scene.player.data.resource_path == _pilot.locked, "we play the Voyager we locked in the new draft")
		_check(_net.my_champ_id != first_id, "the server gave us a fresh Voyager (id %d -> %d)" % [first_id, _net.my_champ_id])
	_finish()
