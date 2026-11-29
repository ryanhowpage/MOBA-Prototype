extends Node
## Draws a square head-and-shoulders portrait of every champion into
## art/portraits/<champion file>.png (data/flashpoint.tres gives flashpoint.png), for
## the champion dropdowns on champion select. Re-run after adding a champion
## or changing a model. Needs a display, not --headless:
##   godot --path . res://tools/champion_portraits/portraits.tscn
## then `godot --headless --path . --import` so Godot picks up new files.
## A champion without a portrait still works: ChampionIcons draws a badge.

const OUT_DIR := "res://art/portraits/"
const SIZE := 128
## Neutral rim color, so a portrait reads the same on any team's row.
const RIM := Color(0.62, 0.66, 0.78)

var _vp: SubViewport
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE * 2, SIZE * 2)
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.HULL.darkened(0.25)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.85)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.light_color = Color(0.85, 0.88, 1.0)
	_vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 150, 0)
	rim.light_color = DarkRelay.NEBULA.lightened(0.3)
	rim.light_energy = 0.9
	_vp.add_child(rim)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_vp.add_child(_cam)
	_cam.current = true

	var count := 0
	for d in ChampionSelect.find_champions():
		var m: ChampionModel = ChampionModel.create(d, RIM)
		if m == null:
			print("skip ", d.display_name, " (no model)")
			continue
		_vp.add_child(m)
		m.rotation_degrees.y = 28.0
		m.update_state(0.0, 0.0, 1.0, false, false)
		var box := _bounds(m, m.transform)
		var top := box.end.y
		var height := maxf(top - maxf(box.position.y, 0.0), 1.0)
		# Frame the top ~80% of the model (head, shoulders and weapon).
		var focus := Vector3(box.get_center().x, top - height * 0.4, box.get_center().z)
		var span := height * 0.88
		var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + maxf(box.size.x, box.size.z) * 0.5
		_cam.position = focus + Vector3(0, dist * 0.12, dist)
		_cam.look_at(focus)
		for f in 4:
			await RenderingServer.frame_post_draw
		var img := _vp.get_texture().get_image()
		img.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		var file: String = d.resource_path.get_file().get_basename() + ".png"
		img.save_png(ProjectSettings.globalize_path(OUT_DIR + file))
		print("saved ", file)
		count += 1
		m.queue_free()
		await get_tree().process_frame
	print("%d portrait(s)" % count)
	get_tree().quit()


func _bounds(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for c in node.get_children():
		if not (c is Node3D):
			continue
		var cxf: Transform3D = xf * (c as Node3D).transform
		var b := _bounds(c, cxf)
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mb: AABB = cxf * (c as MeshInstance3D).mesh.get_aabb()
			b = mb if b.size == Vector3.ZERO else b.merge(mb)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out
