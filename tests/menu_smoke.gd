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

var _port := 7801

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
	var top_labels := PackedStringArray()
	for b in menu._main_box.find_children("*", "Button", true, false):
		if not b.text.is_empty():
			top_labels.append(b.text)
	_check(top_labels == PackedStringArray(["Play", "Collection", "Shop", "Patch Notes", "Settings", "Feedback", "Quit"]), "main menu has seven labeled actions in order")
	menu._play_button.pressed.emit()
	var tutorial_label := "Tutorial ✓" if PlayerProfile.tutorial_done() else "Tutorial"
	_check(menu._play_box.get_children().filter(func(b): return b.visible).map(func(b): return b.text) == ["Play Vs Bots", "Online", "Practice Range", tutorial_label, "Back"], "Play offers bot matches, online play, practice, the tutorial and Back while ranked is off")
	menu._play_box.get_child(1).pressed.emit()
	menu._direct_toggle.button_pressed = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			_port = int(arg.trim_prefix("--port="))
	menu._port.value = _port
	menu._name.text = "MenuSmoke"
	menu._on_host()
	_check(menu._net.hosted_pid > 0, "host startup begins before Back")
	menu._leave_join()
	await _wait(1.2)
	_check(menu._play_box.visible and menu._connect_left < 0.0 and menu._host_wait_left < 0.0 and not menu._net.is_client(), "Back cancels the delayed host connection")
	menu._show_join()
	menu._on_host()
	var net: DedicatedServer = DedicatedServer.instance(get_tree())
	_check(net.hosted_pid > 0, "Host game starts a server process (pid %d)" % net.hosted_pid)
	var pid := net.hosted_pid
	var pilot := DraftAutopilot.new()
	pilot.net = net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	# Host Game waits up to HOST_START_TIMEOUT for a slow server to boot.
	var in_lobby: bool = await _until(func() -> bool: return get_tree().current_scene is LobbyScreen, 60.0)
	_check(in_lobby, "the lobby opens after joining our hosted server")
	if not in_lobby:
		_finish()
		return
	var lobby: LobbyScreen = get_tree().current_scene
	var drafting: bool = await _until(func() -> bool: return lobby._phase() == DedicatedServer.PHASE_DRAFT, 15.0)
	_check(drafting, "the online pick grid enters the draft")
	if drafting:
		var path := "res://data/flashpoint.tres"
		lobby._choose(path)
		_check(lobby._selected == path, "clicking a draft tile selects it")
		lobby._filter.search.text = "no matching voyager"
		lobby._filter.search.text_changed.emit(lobby._filter.search.text)
		_check(lobby._filter.empty.visible and lobby._selected != "", "an empty filter says so and keeps your Voyager")
		lobby._filter.search.text = "fLaShPoInT"
		lobby._filter.search.text_changed.emit(lobby._filter.search.text)
		_check(lobby._voyagers.by_path[path].visible and not lobby._filter.empty.visible, "online draft search restores the matching card")
	var in_match: bool = await _until(func() -> bool: return get_tree().current_scene is ClientWorld, 90.0)
	_check(in_match, "after the draft the online match opens")
	if in_match:
		var world: ClientWorld = get_tree().current_scene
		var ready: bool = await _until(func() -> bool: return world.player != null, 5.0)
		_check(ready and Game.player == world.player, "our Voyager is in the match")
		world._back_to_menu("")
		var back: bool = await _until(func() -> bool: return get_tree().current_scene is MainMenu, 5.0)
		_check(back, "leaving returns to the main menu")
		await _wait(0.5)
		var probe := ENetMultiplayerPeer.new()
		var port_free := DedicatedServer.open_server(probe, _port, 1) == OK
		probe.close()
		_check(net.hosted_pid == 0 and port_free, "the hosted server is stopped (port %d is free again, was pid %d)" % [_port, pid])
		_check(not net.is_client(), "we are disconnected")

	menu = get_tree().current_scene
	if menu is MainMenu:
		# The grid assertions below exercise Relay Prime; Spire opens a separate offer pool.
		menu._select_single_map(MatchSetup.MAP_PRIME)
		menu._on_single_player()
		var offline: bool = await _until(func() -> bool:
			var s = get_tree().current_scene
			return s != null and s.get_node_or_null("ChampionSelect") != null or (s != null and _has_select(s)), 5.0)
		_check(offline, "Single player opens the offline Voyager select")
		if offline:
			for child in get_tree().current_scene.get_children():
				if child is ChampionSelect:
					var pick: ChampionSelect = child
					pick._filter.search.text = "sH"
					pick._filter._toggle("Melee")
					var shown := []
					for i in pick._voyagers.tiles.size():
						if pick._voyagers.tiles[i].visible:
							var d: ChampionData = pick._champions[i]
							shown.append(d.display_name)
							_check(d.attack_range < 3.0 and d.display_name.containsn("sh"), "combined filters match " + d.display_name)
					_check("Shear" in shown, "search finds Shear")
					var dual := ChampionData.new()
					dual.display_name = "Test"
					dual.secondary_class = "Warden"
					pick._filter.search.clear()
					pick._filter.clear()
					pick._filter._toggle("Warden")
					_check(pick._filter.matches(dual), "category includes a secondary class")
					pick._filter.clear()
					pick._filter._toggle("Melee")
					var visible_indices := []
					for i in pick._voyagers.tiles.size():
						if pick._voyagers.tiles[i].visible:
							visible_indices.append(i)
					var next: int = visible_indices[(visible_indices.find(pick._selected) + 1) % visible_indices.size()]
					var right := InputEventKey.new()
					right.physical_keycode = KEY_RIGHT
					right.pressed = true
					pick._unhandled_input(right)
					_check(pick._selected == next, "right arrow steps to the next visible Voyager")
					pick._filter.search.text = "no matching voyager"
					pick._filter.search.text_changed.emit(pick._filter.search.text)
					_check(pick._filter.empty.visible and not pick._start.disabled, "an empty offline search keeps your Voyager")
	_finish()


func _has_select(n: Node) -> bool:
	for c in n.get_children():
		if c is ChampionSelect:
			return true
	return false
