extends Node
## Smoke test for the end of an online match and the server's next match.
## Start the test server (its match ends after 12 s), then run this:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7802 --end-after=12 &
##   godot --headless --path . res://tests/restart_smoke.tscn -- --port=7802
## It joins, opens the online match as the current scene (like the menu
## does), and checks: the match-over banner shows, the server's next match
## welcomes us again, the scene reloads with our champion, and the kill feed
## code path (Game.unit_died on puppets) pays no rewards on the client.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var port := 7802
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(tree)
	_net.lobby_received.connect(func(_i): _net.send_pick("res://data/gravel.tres"))
	_net.welcomed.connect(func(_c, _t):
		if not tree.current_scene is ClientWorld:
			tree.change_scene_to_file("res://net/client.tscn"), CONNECT_ONE_SHOT)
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
		return tree.current_scene is ClientWorld and tree.current_scene.player != null, 10.0)
	_check(ok, "the online match opens with our champion")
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
	_check(victim != null, "enemy champions are known (hidden in the fog)")
	if victim != null:
		Game.unit_died.emit(victim, me)
		_check(me.gold == gold, "a replayed kill pays no gold on the client")

	var over: bool = await _until(func() -> bool: return Game.game_over, 20.0)
	_check(over, "the server's match-over reaches the client")
	if over:
		var hud: Hud = tree.current_scene._hud
		_check(hud._banner.visible and "Next match" in hud._banner.text, "the banner says the next match is coming: " + hud._banner.text.replace("\n", " / "))
	var next: bool = await _until(func() -> bool:
		var s = tree.current_scene
		return s is ClientWorld and s.get_instance_id() != first_world_id and s.player != null, 20.0)
	_check(next, "the next match reloads the scene with our champion")
	if next:
		_check(not Game.game_over, "the new match is running")
		_check(tree.current_scene.player.data.resource_path == "res://data/gravel.tres", "we keep our pick in the next match")
		_check(_net.my_champ_id != first_id, "the server gave us a fresh champion (id %d -> %d)" % [first_id, _net.my_champ_id])
	_finish()
