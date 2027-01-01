extends "res://core/main.gd"
## Records what tools/map_look/bake_light.py needs to work out a map's light:
## the solid shapes (every mesh that casts a shadow, units left out) and two
## pictures from straight above, one of what glows by itself and one in full
## light. Needs a screen (or xvfb), because it draws. Run it again whenever a
## map's layout, look or props change:
##   godot --path . --resolution 1024x1024 res://tools/map_look/light_dump.tscn -- prime /tmp/light
##   python3 -I tools/map_look/bake_light.py /tmp/light prime art/map
## Maps: prime, delta, spire.

const SIZE := 1536


func _process(_d: float) -> void:
	pass


func _physics_process(_d: float) -> void:
	pass


func _unhandled_input(_e: InputEvent) -> void:
	pass


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var map := args[0]
	var out := args[1]
	DirAccess.make_dir_recursive_absolute(out)
	Game.reset()
	Game.world = self
	Game.team_count = MatchSetup.teams_on(map)
	Game.map_id = map
	var half: float = MapLight.HALF[map]
	_build_environment()
	_build_map(3 if map == "delta" else 5, false, map)
	for u in find_children("*", "Unit", true, false):
		(u as Node3D).visible = false
	for a in find_children("*", "MapAtmosphere", true, false):
		(a as Node3D).visible = false  # Its shafts and dust move.
	for b in find_children("*", "BaseLife", true, false):
		(b as Node3D).visible = false  # So do its ships and cranes.
	_shapes(out + "/%s.tris" % map)
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.world_3d = get_viewport().world_3d
	add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.0
	var cam := Camera3D.new()
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = half * 2.0
	cam.far = 200.0
	view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 60, 0), Vector3.ZERO, Vector3.FORWARD)
	cam.make_current()
	var lights := find_children("*", "Light3D", true, false)
	for full in [false, true]:
		for l: Light3D in lights:
			l.visible = full and l is DirectionalLight3D
			l.shadow_enabled = false
		env.ambient_light_energy = 0.6 if full else 0.0
		env.ambient_light_color = Color.WHITE
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s_%s.png" % [out, map, "full" if full else "glow"])
		print("wrote ", map, " full" if full else " glow")
	OS.kill(OS.get_process_id())


## Nine floats a triangle, in world space.
func _shapes(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	var count := 0
	for gi: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not gi.is_visible_in_tree():
			continue
		var places: Array[Transform3D] = [gi.global_transform]
		var mesh: Mesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			places.clear()
			for i in mm.instance_count:
				places.append(gi.global_transform * mm.get_instance_transform(i))
		if mesh == null:
			continue
		var faces := mesh.get_faces()
		for t in places:
			var moved := t * faces
			count += moved.size() / 3
			f.store_buffer(moved.to_byte_array())
	f.close()
	print("wrote ", count, " triangles")
