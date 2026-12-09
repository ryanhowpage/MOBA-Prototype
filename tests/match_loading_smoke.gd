extends Node
## Run headless for UI/roster coverage or with a renderer for first-draw timing.
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1

func _run() -> void:
	var pick: ChampionData = ChampionSelect.find_champions()[0]
	var overlay := MatchLoading.new()
	add_child(overlay)
	overlay.lineups([[pick], [pick]])
	_check(overlay.teams.get_child_count() == 2, "Both team lineups are shown")
	var icon := overlay.teams.get_child(0).get_child(1) as TextureRect
	_check(icon.texture != null and icon.tooltip_text == pick.display_name, "Portrait identifies its Voyager")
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
	get_tree().quit(1 if failures else 0)
