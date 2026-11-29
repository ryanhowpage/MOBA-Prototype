extends Node
## Smoke test for the main menu's online flow, end to end in one process:
##   godot --headless --path . res://tests/menu_smoke.tscn
## It opens menu.tscn, presses Multiplayer > Host game (which starts a
## dedicated server in the background on port 7801 and joins it), readies up
## in the lobby, drafts, checks the online match opens with our champion, then
## leaves through the same path as Esc > Leave and checks we are back at the
## menu and the hosted server was stopped. Also opens Single player and checks
## the offline champion select appears.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const PORT := 7801

var _failures := 0


func _ready() -> void:
	# Survive scene changes: move to the root, then open the menu.
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	tree.change_scene_to_file("res://menu.tscn")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	var net := get_tree().root.get_node_or_null("DedicatedServer")
	if net != null:
		net.stop_local_server()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Waits until `cond` is true or `timeout` passes. Returns whether it became true.
func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await _wait(0.1)
		t += 0.1
	return cond.call()


func _run() -> void:
	await _wait(0.5)
	var menu = get_tree().current_scene
	_check(menu is MainMenu, "the game opens on the main menu")
	if not menu is MainMenu:
		_finish()
		return
	menu._show_join()
	menu._port.value = PORT
	menu._on_host()
	var net: DedicatedServer = DedicatedServer.instance(get_tree())
	_check(net.hosted_pid > 0, "Host game starts a server process (pid %d)" % net.hosted_pid)
	var pid := net.hosted_pid
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	var in_lobby: bool = await _until(func() -> bool: return get_tree().current_scene is LobbyScreen, 15.0)
	_check(in_lobby, "the lobby opens after joining our hosted server")
	if not in_lobby:
		_finish()
		return
	var in_match: bool = await _until(func() -> bool: return get_tree().current_scene is ClientWorld, 90.0)
	_check(in_match, "after the draft the online match opens")
	if in_match:
		var world: ClientWorld = get_tree().current_scene
		var ready: bool = await _until(func() -> bool: return world.player != null, 5.0)
		_check(ready and Game.player == world.player, "our champion is in the match")
		world._back_to_menu("")
		var back: bool = await _until(func() -> bool: return get_tree().current_scene is MainMenu, 5.0)
		_check(back, "leaving returns to the main menu")
		await _wait(0.5)
		var probe := ENetMultiplayerPeer.new()
		var port_free := probe.create_server(PORT, 1) == OK
		probe.close()
		_check(net.hosted_pid == 0 and port_free, "the hosted server is stopped (port %d is free again, was pid %d)" % [PORT, pid])
		_check(not net.is_client(), "we are disconnected")

	menu = get_tree().current_scene
	if menu is MainMenu:
		menu._on_single_player()
		var offline: bool = await _until(func() -> bool:
			var s = get_tree().current_scene
			return s != null and s.get_node_or_null("ChampionSelect") != null or (s != null and _has_select(s)), 5.0)
		_check(offline, "Single player opens the offline champion select")
	_finish()


func _has_select(n: Node) -> bool:
	for c in n.get_children():
		if c is ChampionSelect:
			return true
	return false
