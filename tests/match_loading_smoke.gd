extends Node
## Run headless for UI/roster coverage or with a renderer for first-draw timing.
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1

func _transitions() -> void:
	var host := Node.new()
	add_child(host)
	var failures_seen := []
	var failed := func(message: String): failures_seen.append(message)
	MatchLoading.change(host, "res://net/lobby.tscn", "Lobby", failed)
	MatchLoading.change(host, "res://net/client.tscn", "Match", failed)
	_check(host.get_child_count() == 1 and host.get_child(0).title.text == "Match", "Latest destination uses one overlay")
	MatchLoading.cancel(host)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(host.get_child_count() == 0 and not host.has_meta("scene_loading"), "Canceled transfer stays on its original scene")
	MatchLoading.change(host, "res://missing-loading-test.tscn", "Test Scene", failed)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(failures_seen == ["Could Not Open Test Scene."] and not host.has_meta("scene_loading"), "Failure reports to the host and unlocks retry")
	if DisplayServer.get_name() != "headless":
		var overlay := MatchLoading.new()
		host.add_child(overlay)
		RenderingServer.frame_post_draw.connect(func(): host.remove_child(overlay), CONNECT_ONE_SHOT)
		var completed := await overlay.step(10, "Testing Teardown")
		_check(not completed and not overlay.live(), "Detaching during a rendered step cancels the build")
		overlay.free()
	host.queue_free()
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	menu._show_join()
	menu._on_connected()
	menu._process(MainMenu.CONNECT_TIMEOUT + 0.1)
	_check(menu._status.text.contains("Update Your Client With The Launcher") and not menu._connect.disabled,
		"A silent lobby handshake times out with update guidance and permits retry")
	menu._on_lobby({"phase": DedicatedServer.PHASE_LOBBY})
	menu._on_disconnected()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu.is_inside_tree() and not menu.has_meta("scene_loading") and menu._status.text == "Disconnected From The Server.", "Disconnect cancels a pending lobby transfer and retains its cause")
	menu.queue_free()


func _network_catchup() -> void:
	var net := DedicatedServer.new()
	net._welcome(1, 0)
	net._props({"ruins": []})
	net._notice("First Notice", Color.WHITE)
	net._ping(0, Vector2.ZERO, "Player", "")
	net._watch({"clock": 2})
	var events := net.finish_world_load()
	_check(net.last_props.has("ruins") and net.last_watch_state.get("clock") == 2, "Initial server state survives a delayed world build")
	_check(events.size() == 2 and events[0][0] == &"notice" and events[1][0] == &"ping" and net.finish_world_load().is_empty(), "Loading notices and pings drain in order exactly once")
	net._welcome(2, 0)
	_check(net.last_props.is_empty() and net.last_watch_state.is_empty(), "A new match clears old server state")
	net.free()


func _initial_props_reach_world() -> void:
	var net := DedicatedServer.instance(get_tree())
	net.replaying = true
	net.lobby = {"team_size": 5, "map": MatchSetup.MAP_PRIME}
	net._welcome(1, Game.TEAM_BLUE)
	net._spawn([{"id": 1, "kind": "champion", "team": Game.TEAM_BLUE, "data": "res://data/glass.tres", "x": 0.0, "z": 0.0}])
	net._private({"_seq": 2, "gold": 325})
	net._snapshot(12, PackedByteArray())
	net._props({"ruins": [[1.0, 2.0, 3, false]]})
	var world: ClientWorld = load("res://net/client.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(world._started and world._ruins.size() == 1 and world._ruins[0].flips == 3, "Client world restores a prop received before its handlers were attached")
	_check(world.player != null and world.player.gold != 325 and world._clock >= 12.0, "Public clock catches up while the incomplete private delta waits")
	var whole := net._private_state(world.player)
	whole["_seq"] = 1
	whole["_whole"] = true
	net._private_full(whole)
	_check(world.player.gold == 325, "The first whole private state merges the newer buffered gold delta")
	world.free()
	net.leave()



func _jammer_materials() -> void:
	var jammer := JammerModel.new()
	jammer._build_particles()
	for burst in [jammer._smoke, jammer._sparks]:
		var target = burst.draw_pass_1.material
		var found := false
		for mix in MatchLoading.MAT_MIXES:
			var warm := MatchLoading.mix_material(mix)
			var matches := true
			for key in ["shading_mode", "transparency", "billboard_mode", "billboard_keep_scale",
					"vertex_color_use_as_albedo", "emission_enabled", "blend_mode", "cull_mode", "no_depth_test", "albedo_texture"]:
				if warm.get(key) != target.get(key):
					matches = false
					break
			if matches:
				found = true
				break
		_check(found, "Warm-up covers Jammer " + ("smoke" if burst == jammer._smoke else "sparks"))
	jammer.free()


## The skins the loading screen prepares effects for come from the scoreboard.
func _skins_on_the_scoreboard() -> void:
	var net := DedicatedServer.new()
	var plain := []
	plain.resize(19)
	plain.fill("")
	var dressed := plain.duplicate()
	dressed[18] = "gyre_eye_of_the_storm"
	net.last_roster = [plain, dressed, dressed.duplicate(), plain.slice(0, 18)]
	var screen := MatchLoading.new()
	add_child(screen)
	screen.connection = net
	var worn := screen._skins_worn()
	_check(worn == PackedStringArray(["gyre_eye_of_the_storm"]), "Each skin on the scoreboard is prepared once %s" % [worn])
	var stage := Node3D.new()
	add_child(stage)
	ShaderWarm.skin(stage, worn[0] if not worn.is_empty() else "")
	var paths := stage.get_children().map(func(mi): return mi.material_override.shader.resource_path)
	_check("res://visuals/fx_kits/skins/weather_rain.gdshader" in paths and "res://visuals/skins/cloud.gdshader" in paths,
		"With the effects it shares with other skins")
	stage.free()
	screen.free()
	net.free()
	var good := [1, 0, "res://data/comet.tres"]
	var broken := []
	for full in [null, 5, [5], ["abc"], [null], [[]], [[1]], [[1, 0, 7]], [[1, null, "x"]]]:
		if not ReplayPlayer.scoreboard_in([[0.0, "_roster", [{"full": full}]]]).is_empty():
			broken.append(full)
	_check(broken.is_empty(), "A damaged recording's scoreboard has no broken rows %s" % [broken])
	_check(ReplayPlayer.scoreboard_in([[0.0, "_roster", [{"diff": [[1, 2, 3]]}]], [1.0, "_roster", [{"full": [5, good]}]]]) == [good],
		"and keeps the good ones")


func _utility_effects() -> void:
	var paths := MatchPrefetch.paths([], MatchSetup.MAP_PRIME)
	for id in ["spell", "item"]:
		_check("res://visuals/fx_kits/%s.gd" % id in paths, id + " kit is prefetched")
	var stage := Node3D.new()
	stage.position = MatchLoading.WARM_SPOT
	add_child(stage)
	var seen := {}
	var before := get_tree().get_node_count_in_group("ability_fx")
	MatchLoading._warm_utilities(stage, seen)
	var count := 0
	for file in ResourceLoader.list_directory("res://data/spells"):
		if file.ends_with(".tres"):
			count += 1
			var key := "spell:" + file.get_basename()
			_check(seen.has("form:kit" + key) and FxKit._kits.get(key) != null, "Warmed " + key)
	_check(count > 0, "Found utility spell resources")
	_check(FxKit._kits.get("item:ion_lance") != null, "Warmed item effects")
	var meshes := stage.find_children("*", "GeometryInstance3D", true, false)
	_check(not meshes.is_empty() and meshes.all(func(m): return m.global_position.y > 500.0),
		"Utility previews stay on the loading stage")
	var spell = FxKit._kits.get("spell")
	if spell != null:
		for prop in [spell._mast(), spell._carriage(), spell._charge()]:
			_check(meshes.any(func(m): return m is MeshInstance3D and m.mesh == prop and m.is_visible_in_tree() and m.global_position.distance_to(stage.global_position) < 4.0),
				"Spell hit prop is visible near the warm-up camera")
	stage.free()
	_check(get_tree().get_node_count_in_group("ability_fx") == before, "No utility effects survive the preview")


## The menu asks for every shared effect shader, one a frame, then stops.
func _asked_in_the_menu() -> void:
	ShaderWarm.ahead(get_tree(), true)
	ShaderWarm.ahead(get_tree(), true)
	_check(ShaderWarm._kept.is_empty(), "Nothing is loaded in the menu's own frame")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(ShaderWarm._kept.size() in [1, 2], "The menu asks for one shader a frame (%d)" % ShaderWarm._kept.size())
	for i in ShaderWarm.SHARED.size() + 2:
		await get_tree().process_frame
	_check(ShaderWarm._kept.size() == ShaderWarm.SHARED.size() + 1, "Every shared shader is asked for")
	_check(not get_tree().process_frame.is_connected(ShaderWarm._ask_next), "Asking ends with the last one")

func _run() -> void:
	await _asked_in_the_menu()
	_utility_effects()
	_skins_on_the_scoreboard()
	var previews := Node3D.new()
	add_child(previews)
	var seen := {}
	var geyser: ChampionData = load("res://data/geyser.tres")
	var sound_files := ResourceLoader.list_directory(Audio.SFX_DIR + "champions")
	Audio.warm_voyager_sounds("geyser", geyser.abilities, sound_files)
	_check(Audio._streams.has("champions/geyser_q"), "Geyser cast sound is ready for playback")
	MatchLoading._warm_voyager(previews, geyser, seen, sound_files)
	_check(previews.get_child_count() > 0 and seen.has("airborne"), "Geyser builds effects and knock-up visuals in the preview")
	previews.free()
	_jammer_materials()
	await _transitions()
	_network_catchup()
	if DisplayServer.get_name() == "headless":
		await _initial_props_reach_world()
	var pick: ChampionData = ChampionSelect.find_champions()[0]
	var overlay := MatchLoading.new()
	add_child(overlay)
	overlay.lineups([[pick], [pick]])
	_check(overlay.cards.seats.size() == 2, "Both team lineups are shown")
	var seat: LoadingCards.Seat = overlay.cards.seats[0][0]
	_check(seat.picture.image != null and seat.tooltip_text == pick.display_name, "Portrait identifies its Voyager")
	var old_tip := overlay.tip.text
	overlay._process(4.1)
	_check(overlay.tip.text != old_tip, "Tip rotates during loading")
	await overlay.step(50, "Building Map")
	_check(overlay.bar.value == 50 and overlay.stage.text == "Building Map", "Build phase sets progress")
	overlay.free()
	Game.picked_champion = null
	Game.picked_team_size = 5
	var world := preload("res://core/main.gd").new()
	add_child(world)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	var select := world.get_child(0) as ChampionSelect
	var start := Time.get_ticks_usec()
	select.confirmed.emit(pick, 5)
	if DisplayServer.get_name() != "headless":
		_check(not world._started, "Loading overlay precedes the map build")
		await RenderingServer.frame_post_draw
		print("FIRST_DRAW_MS ", (Time.get_ticks_usec() - start) / 1000.0)
		while not world._started:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("WORLD_DRAW_MS ", (Time.get_ticks_usec() - start) / 1000.0)
	_check(world._started and Game.map_id == MatchSetup.MAP_PRIME, "Relay Prime starts")
	_check(Game.player != null and Game.player.can_process(), "Gameplay resumes after loading")
	_match_start_warm(pick)
	get_tree().quit(1 if failures else 0)


## What the loading screen builds so the first match seconds draw nothing
## new: minions and jungle monsters with their match materials, the base
## teleport marker, a Voyager's teleport channel and its x-ray look.
func _match_start_warm(pick: ChampionData) -> void:
	var root := Node3D.new()
	add_child(root)
	MatchLoading._warm_npcs(root)
	var creeps := root.get_children().filter(func(n): return n.get_node_or_null("CreepAnim") != null)
	_check(creeps.size() == 3 * NpcModels.CREEP_LOOKS.size() * Game.teams().size(), "Warm-up builds every minion kind in every look for each team")
	_check(root.get_child_count() > creeps.size() + 1, "Warm-up builds this map's jungle monsters")
	_check(root.get_children().any(func(n): return n is TeleportMarker), "Warm-up shows a base teleport marker")
	var unmarked := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.find_parent("TeleportMarker") != null:
			continue
		var mats := [mi.material_override]
		if mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				mats.append(mi.get_surface_override_material(i))
		for m in mats:
			if m is StandardMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
					and m.stencil_mode != BaseMaterial3D.STENCIL_MODE_CUSTOM:
				unmarked += 1
	_check(unmarked == 0, "Warm-up minions and monsters write the x-ray stencil like match units")
	root.free()
	var stage := Node3D.new()
	add_child(stage)
	MatchLoading._warm_channel(stage, Game.player.data)
	var channel := stage.get_node_or_null("RecallFx") as RecallFx
	_check(channel != null and channel.showing() and channel.teleporting(), "Warm-up shows the Voyager's teleport channel")
	var model := ChampionModel.create(pick, Color.WHITE)
	stage.add_child(model)
	MatchLoading._warm_xray(model)
	var meshes := model.find_children("*", "MeshInstance3D", true, false).filter(func(mi): return mi.layers != 0)
	_check(not meshes.is_empty() and meshes.all(func(mi): return mi.material_overlay is ShaderMaterial),
		"Warm-up Voyager wears the see-through-walls overlay")
	# The headless dummy renderer reports null materials when these go in
	# one batch or with the overlay still on (the real renderer doesn't).
	for mi in meshes:
		mi.material_overlay = null
	channel.free()
	model.free()
	stage.free()
