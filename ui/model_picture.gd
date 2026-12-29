class_name ModelPicture
extends SubViewport
## One of the game's own models as a picture for the How It Works graphics
## (ui/how_it_works_board.gd, ui/stats_band.gd), lit like a studio shot over
## nothing. The real model in the real team color, so it never goes out of
## date. The models have idle animation, so update only while sampled.

const SIDE := 560
const FOV := 28.0
const VIEW := Vector3(0.55, 0.42, 1.0)
## The Recon Satellite's panels are flat: seen from higher up.
const VIEWS := {"recon_satellite": Vector3(0.5, 0.95, 0.9)}

var _model: Node3D
var _cam := Camera3D.new()


## The picture of `what` for `host`, made on first use: "tower" and "ruin", an
## Ordnance id, "jammer" or "drone".
static func of(host: Node, what: String, color := DarkRelay.SIGNAL) -> Texture2D:
	var id := "Picture_%s_%s" % [what, color.to_html(false)]
	var found: ModelPicture = host.get_node_or_null(id)
	if found == null:
		found = ModelPicture.new()
		found.name = id
		found._model = _make(what, color)
		found._cam.set_meta("view", VIEWS.get(what, VIEW))
		host.add_child(found)
	return found.get_texture()


static func _make(what: String, color: Color) -> Node3D:
	match what:
		"tower":
			var m := StructureModels.tower(color)
			StructureModels.finish(m, "tower", color)
			return m
		"ruin":
			return NpcModels.tower_ruin("destroyed")
		"jammer":
			return JammerModel.build(color, 0.01)
		"drone":
			return NpcModels.salvage_drone(true)
		"recon_satellite":
			return CalldownFx.satellite_model()
		"supply_pod":
			return CalldownFx.pod_model(CalldownFx.POD, false)
	return CalldownFx.walker_model(color)


func _init() -> void:
	size = Vector2i(SIDE, SIDE)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE


func _ready() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 150, 0)
	rim.light_color = Color(0.6, 0.75, 1.0)
	add_child(rim)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.78, 0.95)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_cam.fov = FOV
	add_child(_cam)
	add_child(_model)
	_frame()
	size_changed.connect(_redraw)
	if get_parent() is CanvasItem:
		get_parent().visibility_changed.connect(_redraw)
	_redraw()


func _redraw() -> void:
	var host := get_parent() as CanvasItem
	render_target_update_mode = UPDATE_WHEN_VISIBLE if host == null or host.is_visible_in_tree() else UPDATE_DISABLED


## Points the camera so the whole model just fits, centered as it is seen.
func _frame() -> void:
	var toward := Vector3(_cam.get_meta("view")).normalized()
	var turn := Basis.looking_at(-toward).inverse()
	var seen := AABB()
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		var b := m.global_transform * m.get_aabb()
		# Light shafts and ground rings aren't the model.
		if m.mesh == null or not m.is_visible_in_tree() or b.size.length() > 14.0:
			continue
		var box := (Transform3D(turn, Vector3.ZERO) * m.global_transform) * m.get_aabb()
		seen = box if seen.size == Vector3.ZERO else seen.merge(box)
	var at := turn.inverse() * seen.get_center()
	var away := maxf(maxf(seen.size.x, seen.size.y) / 2.0, 0.5) / tan(deg_to_rad(FOV / 2.0)) * 1.04 + seen.size.z / 2.0
	_cam.look_at_from_position(at + toward * away, at)
