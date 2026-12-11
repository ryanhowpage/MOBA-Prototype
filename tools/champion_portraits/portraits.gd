extends Node
## Draws a square head-and-shoulders portrait of every champion from its
## in-game model into art/portraits/<champion file>.png (data/flashpoint.tres
## gives flashpoint.png), over a backdrop in the Voyager's own color. Used by
## the cards and bot dropdowns on champion select, the HUD ally portraits and
## the off-screen arrows. Re-run after adding a champion
## or changing a model. Needs a display, not --headless:
##   godot --path . res://tools/champion_portraits/portraits.tscn
## then `godot --headless --path . --import` so Godot picks up new files.
## Add `-- only=epoch,lagrange` to redraw just those champions.
## A champion without a portrait still works: ChampionIcons draws a badge.
## PORTRAITS_ONLY=bivouac,flashpoint (data file names) redraws just those.
## Broadcast headshots (the larger copies the stream draft overlay shows on
## pick and ban cards) come from the same camera at 256 px:
##   godot --path . res://tools/champion_portraits/portraits.tscn -- broadcast
## which writes art/portraits_broadcast/<champion file>.png. Every Voyager
## needs both; tests/portraits_smoke.gd fails when one is missing.

const OUT_DIR := "res://art/portraits/"
const SIZE := 128
const BROADCAST_DIR := "res://art/portraits_broadcast/"
const BROADCAST_SIZE := 256

var _out_dir := OUT_DIR
var _size := SIZE
## Neutral rim color, so a portrait reads the same on any team's row.
const RIM := Color(0.62, 0.66, 0.78)

var _vp: SubViewport
var _cam: Camera3D


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_cmdline_user_args().has("broadcast"):
		_out_dir = BROADCAST_DIR
		_size = BROADCAST_SIZE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	_vp = SubViewport.new()
	_vp.size = Vector2i(_size * 2, _size * 2)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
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

	var only := OS.get_environment("PORTRAITS_ONLY").split(",", false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.substr(5).split(",")
	var count := 0
	for d in ChampionSelect.find_champions():
		if not only.is_empty() and not only.has(d.resource_path.get_file().get_basename()):
			continue
		var m: ChampionModel = ChampionModel.create(d, RIM)
		if m == null:
			print("skip ", d.display_name, " (no model)")
			continue
		_vp.add_child(m)
		m.rotation_degrees.y = 24.0
		m.update_state(0.0, 0.0, 1.0, false, false)
		_frame(m)
		for f in 4:
			await RenderingServer.frame_post_draw
		var shot := _vp.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		var img := _backdrop(d.color_tint, shot.get_width())
		img.blend_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i.ZERO)
		img.resize(_size, _size, Image.INTERPOLATE_LANCZOS)
		var file: String = d.resource_path.get_file().get_basename() + ".png"
		img.save_png(ProjectSettings.globalize_path(_out_dir + file))
		print("saved ", file)
		count += 1
		m.queue_free()
		await get_tree().process_frame
	print("%d portrait(s)" % count)
	get_tree().quit()


## Points the camera at the model's head and shoulders. Models with a head
## pivot frame about three head-heights around it; models without one (orbs,
## walkers) frame the top half of the body.
func _frame(m: ChampionModel) -> void:
	var box := _bounds(m, m.transform)
	var top := box.end.y
	var height := maxf(top - maxf(box.position.y, 0.0), 1.0)
	var focus: Vector3
	var span: float
	var head_box := AABB()
	if m.head != null:
		head_box = _bounds(m.head, m.head.global_transform)
	# Wide, low bodies (Geyser's crawler) set portrait_span to frame the whole
	# shell from a little above instead of a head-and-shoulders crop.
	var wide = m.get("portrait_span")
	if wide != null:
		span = float(wide)
		focus = Vector3(box.get_center().x, top - span * 0.4, box.get_center().z)
		var d := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + span * 0.35
		_cam.position = focus + Vector3(0, d * 0.45, d)
		_cam.look_at(focus)
		return
	if head_box.size.y > 0.05:
		var hs := maxf(head_box.size.y, maxf(head_box.size.x, head_box.size.z))
		# About three head-heights: head in the upper third, shoulders below.
		span = clampf(hs * 3.2, 0.75, 1.15)
		var hc := head_box.get_center()
		focus = Vector3(hc.x, hc.y - span * 0.1, hc.z)
	else:
		span = clampf(height * 0.6, 0.9, 1.5)
		focus = Vector3(box.get_center().x, top - span * 0.46, box.get_center().z)
	# Distance from the face, not from the far side of a long weapon or shield.
	var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + span * 0.35
	_cam.position = focus + Vector3(0, dist * 0.1, dist)
	_cam.look_at(focus)


## A dark backdrop lit from the upper left in `tint`, with a thin frame.
func _backdrop(tint: Color, n: int) -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var base := DarkRelay.HULL.darkened(0.35)
	var glow := tint.darkened(0.35)
	var c := Vector2(n * 0.38, n * 0.3)
	for y in n:
		for x in n:
			var t := clampf(1.0 - Vector2(x, y).distance_to(c) / (n * 0.85), 0.0, 1.0)
			var px := base.lerp(glow, t * t * 0.75)
			if x < 2 or y < 2 or x >= n - 2 or y >= n - 2:
				px = tint.darkened(0.2)
			img.set_pixel(x, y, px)
	return img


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
