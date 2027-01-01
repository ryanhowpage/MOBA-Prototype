extends Node
## Measures what the 3D main menu and the large Voyager in Voyager select cost, for
## before/after comparisons of menu performance work. Needs a display
## (xvfb-run works):
##   godot --path . --resolution 1920x1080 res://tests/menu_perf_bench.tscn -- /tmp/bench
## With "flights" after the folder it measures the camera's flights between
## screens instead of Voyager select.
## Prints BENCH lines: menu first-open time, steady frame time, draw calls,
## primitives, video memory; then the same for Voyager select with the
## large Voyager. Saves menu_frozen and select_frozen screenshots (fixed Voyagers,
## camera and seed) into the folder so two builds can be diffed. Not a CI
## test (timings depend on the machine); it never fails.

const FIRST := "res://data/astronaut.tres"
var _dir := "user://bench"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _mb(monitor: Performance.Monitor) -> float:
	return Performance.get_monitor(monitor) / 1048576.0


func _vram() -> String:
	return "vram %.1f MB (textures %.1f, buffers %.1f)" % [_mb(Performance.RENDER_VIDEO_MEM_USED),
		_mb(Performance.RENDER_TEXTURE_MEM_USED), _mb(Performance.RENDER_BUFFER_MEM_USED)]


## Average wall-clock ms per frame over `n` frames, plus the slowest one.
func _frame_ms(n: int) -> Vector2:
	var last := Time.get_ticks_usec()
	var total := 0.0
	var worst := 0.0
	for i in n:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		total += ms
		worst = maxf(worst, ms)
	return Vector2(total / n, worst)


func _info(label: String) -> void:
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var objects := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var ft := await _frame_ms(90)
	print("BENCH %s: %d draw calls, %d objects, %d primitives, frame %.1f ms avg (%.1f worst), %s" % [
		label, calls, objects, prims, ft.x, ft.y, _vram()])


## With "probe" after --, switches parts of the scene off one at a time and
## prints the memory and frame time after each, to see what costs what.
func _probe(scene: Node) -> void:
	var steps := [
		["sun shadow off", func() -> void: scene._sun.shadow_enabled = false],
		["glow off", func() -> void: scene._world.get_child(0).environment.glow_enabled = false],
		["fog off", func() -> void: scene._world.get_child(0).environment.fog_enabled = false],
		["flanks hidden", func() -> void:
			for m in scene._flanks: m.visible = false],
		["hero hidden", func() -> void: scene._hero_pivot.visible = false],
		["drones hidden", func() -> void:
			for d in scene._drones: d.visible = false],
		["sky off", func() -> void:
			var env: Environment = scene._world.get_child(0).environment
			env.background_mode = Environment.BG_COLOR
			env.background_color = DarkRelay.VOID],
		["deck hidden", func() -> void:
			for c in scene._world.get_children():
				if c is MeshInstance3D and c.mesh is PlaneMesh: c.visible = false],
		["gate hidden", func() -> void:
			for c in scene._world.get_children():
				if c is Node3D and c.position.is_equal_approx(MenuScene3D.GATE_POS): c.visible = false],
		["world hidden", func() -> void: scene._world.visible = false],
	]
	for st in steps:
		st[1].call()
		await _frames(5)
		var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var ft := await _frame_ms(20)
		print("BENCH probe %s: %d calls, %d prims, frame %.1f ms, %s" % [st[0], calls, prims, ft.x, _vram()])


## Every flight of the menu's camera: frame times on the way, and how long until
## the screen has fully come in. The first round builds each screen, the second
## finds them built.
func _flights(menu: MainMenu) -> void:
	await get_tree().create_timer(3.0).timeout
	await _info("menu with every room built")
	for lap in 2:
		for to: StringName in [&"collection", &"shop", &"home", &"play", &"home"]:
			var start := Time.get_ticks_usec()
			menu._on_bar(to)
			var opened := (Time.get_ticks_usec() - start) / 1000.0
			var last := Time.get_ticks_usec()
			var times: Array[float] = []
			while menu._coming != null or menu._shown.modulate.a < 1.0 or (menu._art.visible and menu._art.flying()):
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				last = now
			var first := times[0]
			var rest := times.slice(1)
			rest.sort()
			print("BENCH flight %d to %s: opening %.1f ms, first frame %.1f, then %d frames, average %.2f, 99th %.2f, worst %.2f, in place after %.0f ms" % [
				lap + 1, to, opened, first, rest.size(), rest.reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) / rest.size(),
				rest[int(rest.size() * 0.99)], rest[-1], (last - start) / 1000.0])
			await get_tree().create_timer(0.6).timeout


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file, sz.x, sz.y]))


func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	var placeholder := Node.new()
	tree.root.add_child(placeholder)
	tree.current_scene = placeholder
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Display.menu_background = Display.MENU_BG_CLIPS if "clips" in OS.get_cmdline_user_args() else Display.MENU_BG_3D
	MenuSpaceFX.intro_played = true
	Game.picked_champion = load(FIRST)
	await _frames(5)
	print("BENCH boot: %s" % _vram())
	if "timing" in OS.get_cmdline_user_args():
		var t := Time.get_ticks_usec()
		var probe_m := ChampionModel.create(load(FIRST), Color.BLUE)
		print("BENCH time model create (cold): %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
		var m2 := ChampionModel.create(load("res://data/keel.tres"), Color.BLUE)
		print("BENCH time 2nd model create: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
		var g := NpcModels.relay_gate()
		print("BENCH time relay gate: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
		var dr := NpcModels.salvage_drone(false)
		print("BENCH time drone: %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
		t = Time.get_ticks_usec()
		var paths := MenuScene3D._voyager_paths()
		print("BENCH time voyager paths: %.0f ms (%d)" % [(Time.get_ticks_usec() - t) / 1000.0, paths.size()])
		for n in [probe_m, m2, g, dr]:
			n.free()
	seed(20261220)
	var t0 := Time.get_ticks_usec()
	tree.change_scene_to_file("res://menu.tscn")
	await tree.scene_changed
	print("BENCH menu built (load + ready): %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await RenderingServer.frame_post_draw
	print("BENCH menu first open: %.0f ms to first drawn frame" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var menu := tree.current_scene as MainMenu
	var scene := menu.get_node_or_null("MenuScene") if menu else null
	await _shot("menu_first_frame")
	var veil = scene.get("_veil") if scene != null else null
	if veil != null:
		while veil.visible and veil.color.a > 0.99:
			await RenderingServer.frame_post_draw
		print("BENCH menu 3D scene starts fading in: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await _frames(30)
	await _info("menu")
	if "probe" in OS.get_cmdline_user_args() and scene != null:
		await _probe(scene)
		get_tree().quit(0)
		return
	if "flights" in OS.get_cmdline_user_args() and scene != null:
		await _flights(menu)
		get_tree().quit(0)
		return
	if scene != null:
		# Freeze one moment for a screenshot that two builds can diff.
		scene.set_process(false)
		scene._time = 12.0
		scene._look = Vector2.ZERO
		scene._process(0.0)
		await _frames(3)
		await _shot("menu_frozen")
		scene.set_process(true)

	# Voyager select (offline) with its large Voyager.
	Game.picked_team_size = 0
	Game.picked_champion = null
	t0 = Time.get_ticks_usec()
	tree.change_scene_to_file("res://main.tscn")
	var found := []
	for i in 400:
		await RenderingServer.frame_post_draw
		found = tree.root.find_children("*", "ChampionSelect", true, false)
		if not found.is_empty():
			break
	print("BENCH select first drawn: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if not found.is_empty():
		var ped0: VoyagerHero = found[0]._stage.hero
		for i in 400:
			if ped0._drawn > 1:
				break
			await RenderingServer.frame_post_draw
		print("BENCH select large Voyager starts fading in: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await _frames(20)
	if found.is_empty():
		print("BENCH select: not found")
		get_tree().quit(0)
		return
	var select: ChampionSelect = found[0]
	await _info("select")
	var picks := 0
	t0 = Time.get_ticks_usec()
	for i in range(1, mini(9, select._champions.size())):
		select._select(i)
		await get_tree().process_frame
		picks += 1
	print("BENCH select: %.1f ms per new pick (%d picks)" % [(Time.get_ticks_usec() - t0) / 1000.0 / maxi(picks, 1), picks])
	var idx := select._champions.find(load(FIRST))
	select._select(maxi(idx, 0))
	await _frames(10)
	var hero: VoyagerHero = select._stage.hero
	hero.set_process(false)
	hero._time = 2.0
	hero._arrive = 1.0
	hero._process(0.0)
	await _frames(3)
	await _shot("select_frozen")
	print("BENCH large Voyager viewport %s msaa %d" % [hero._viewport.size, hero._viewport.msaa_3d])
	# Back to the menu: the second open reuses compiled shaders.
	t0 = Time.get_ticks_usec()
	tree.change_scene_to_file("res://menu.tscn")
	await tree.scene_changed
	await RenderingServer.frame_post_draw
	print("BENCH menu second open: %.0f ms to first drawn frame" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await _frames(10)
	print("BENCH after leaving select: %s" % _vram())
	get_tree().quit(0)
