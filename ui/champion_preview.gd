class_name ChampionPreview
extends SubViewportContainer
## A small 3D stage that shows one champion's model (entities/models/) turning
## slowly on a glowing pad in its idle animation. Used by champion select and
## the online draft to show the champion under the mouse.
##
## Call show_champion(data) to change who stands on the pad (null clears it).
## Presentation only: the model is built from the champion's data and lives in
## the preview's own 3D world, so it never touches a match.

## Degrees per second the model turns.
const TURN_SPEED := 32.0
## Seconds between the little attack and cast flourishes.
const FLOURISH_EVERY := 3.5

## Team color for the model's glowing edges.
var team_color := Color(0.3, 0.55, 1.0)

var _viewport: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _pad: MeshInstance3D
var _model: ChampionModel
var _data: ChampionData
var _skin := ""
var _flourish := 0.0
var _flourish_count := 0


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_viewport)
	_stage = Node3D.new()
	_viewport.add_child(_stage)
	_build_stage()


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	VoyagerFinish.reflect(env)
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, -35, 0)
	key.light_color = Color(0.82, 0.86, 1.0)
	key.light_energy = 1.0
	_stage.add_child(key)
	# Cool back light so dark hulls keep an outline against the screen.
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_color = DarkRelay.NEBULA.lightened(0.3)
	rim.light_energy = 0.8
	_stage.add_child(rim)

	# The pad: a dark disc with a glowing ring in the team color.
	_pad = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.05
	disc.height = 0.08
	disc.radial_segments = 40
	_pad.mesh = disc
	_pad.material_override = DarkRelay.hull_mat()
	_pad.position.y = -0.04
	_stage.add_child(_pad)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.98
	tm.outer_radius = 1.04
	tm.rings = 48
	tm.ring_segments = 6
	ring.mesh = tm
	ring.material_override = DarkRelay.glow_mat(team_color, 2.0)
	ring.position.y = 0.04
	_pad.add_child(ring)

	_cam = Camera3D.new()
	_cam.fov = 32.0
	_stage.add_child(_cam)
	_cam.current = true


## Puts `data`'s model on the pad, or clears it when `data` is null or the
## champion has no model script. `skin` is the look it wears ("" for the default).
func show_champion(data: ChampionData, skin := "") -> void:
	if data == _data and skin == _skin and (data == null or _model != null):
		return
	_data = data
	_skin = skin
	if _model != null:
		_model.queue_free()
		_model = null
	if data == null:
		return
	_model = ChampionModel.create(data, team_color, skin)
	if _model == null:
		return
	VoyagerFinish.close_up(_model)
	_stage.add_child(_model)
	_model.rotation_degrees.y = 25.0
	_frame_model()
	_flourish = FLOURISH_EVERY * 0.6
	# A cast flourish right away so the new champion arrives with some life.
	_model.on_cast("")


## The champion currently shown (null when empty).
func champion() -> ChampionData:
	return _data


## Fits the camera to the model's size, so a hulking tank and a slim
## marksman both fill the frame.
func _frame_model() -> void:
	var box := _bounds(_model, Transform3D.IDENTITY)
	var height := maxf(box.end.y, 1.6)
	var half_w := maxf(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z)))
	var radius := maxf(half_w, 0.9)
	var r := clampf(radius, 0.9, 2.2)
	_pad.scale = Vector3(r, 1, r)
	# Distance so the taller of height and width fits the vertical FOV.
	var span := maxf(height * 1.1, radius * 1.9)
	var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + radius
	var focus := Vector3(0, height * 0.47, 0)
	_cam.position = focus + Vector3(0, dist * 0.28, dist)
	_cam.look_at(focus)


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


func _process(delta: float) -> void:
	if _model == null or not is_visible_in_tree():
		return
	_model.rotation_degrees.y += TURN_SPEED * delta
	_model.update_state(delta, 0.0, 1.0, false, false)
	_flourish -= delta
	if _flourish <= 0.0:
		_flourish = FLOURISH_EVERY
		_flourish_count += 1
		if _flourish_count % 2 == 0:
			_model.on_cast("")
		else:
			_model.on_attack()
