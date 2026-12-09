class_name MatchLoading
extends CanvasLayer
## One overlay for the scene transfer and the build stages. The overlay can
## render while its match subtree is disabled during construction.

const TIPS := ["Hold Space To Center The Camera On Your Voyager.", "Use The Minimap To Watch Other Lanes.", "Open The Scoreboard To Inspect Both Teams."]
const FX := [preload("res://visuals/shaders/fx_ring.gdshader"), preload("res://visuals/shaders/fx_beam.gdshader"), preload("res://visuals/shaders/fx_ground.gdshader")]
var bar := ProgressBar.new()
var stage := Label.new()
var title := Label.new()
var teams := VBoxContainer.new()
var tip := Label.new()
var tip_index := 0
var elapsed := 0.0

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color("#101825")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 500
	col.add_theme_constant_override("separation", 12)
	center.add_child(col)
	title.add_theme_font_size_override("font_size", 30)
	for control in [title, teams, stage, bar, tip]:
		col.add_child(control)
	tip.text = TIPS[tip_index]

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 4.0:
		elapsed = 0.0
		tip_index = (tip_index + 1) % TIPS.size()
		tip.text = TIPS[tip_index]

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func lineups(rows: Array) -> void:
	for i in rows.size():
		var row := HBoxContainer.new()
		teams.add_child(row)
		var label := Label.new()
		label.text = "Team %d" % (i + 1)
		row.add_child(label)
		for voyager in rows[i]:
			if voyager is ChampionData:
				var portrait := TextureRect.new()
				portrait.texture = AbilityIcons.portrait(voyager)
				portrait.tooltip_text = voyager.display_name
				portrait.custom_minimum_size = Vector2(44, 44)
				portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				row.add_child(portrait)

func step(value: float, caption: String) -> void:
	bar.value = value
	stage.text = caption
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await get_tree().process_frame

func warm(rows: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.own_world_3d = true
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.position = Vector3(0, 2, 5)
	cam.look_at(Vector3.UP)
	var seen := {}
	for row in rows:
		for data in row:
			if data is ChampionData and not seen.has(data):
				seen[data] = true
				var model := ChampionModel.create(data, Color.WHITE)
				if model:
					vp.add_child(model)
					vp.render_target_update_mode = SubViewport.UPDATE_ONCE
					await step(75 + mini(seen.size(), 15), "Preparing Voyager Models")
					model.free()
	for shader in FX:
		var fx := MeshInstance3D.new()
		fx.mesh = SphereMesh.new()
		var mat := ShaderMaterial.new()
		mat.shader = shader
		fx.material_override = mat
		vp.add_child(fx)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await step(95, "Preparing Effects")
	vp.queue_free()

static func change(host: Node, path: String, caption: String) -> void:
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	if host.has_meta("loading_path") and host.get_meta("loading_path") == path:
		return
	host.set_meta("loading_path", path)
	var screen := MatchLoading.new()
	host.add_child(screen)
	screen.title.text = caption
	await screen.step(0, "Loading Scene")
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	var err := ResourceLoader.load_threaded_request(path, "PackedScene")
	if err == OK:
		var progress := []
		while ResourceLoader.load_threaded_get_status(path, progress) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			screen.bar.value = float(progress[0]) * 100.0 if not progress.is_empty() else 0.0
			await host.get_tree().process_frame
			if not is_instance_valid(host) or not host.is_inside_tree():
				return
		if host.get_meta("loading_path") == path and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			err = host.get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(path))
			if err == OK:
				screen.queue_free()
				return
	if host.get_meta("loading_path") == path:
		host.remove_meta("loading_path")
		push_error("Could not open %s" % path)
	screen.queue_free()
