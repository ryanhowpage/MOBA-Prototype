class_name VoyagerPedestal
extends TextureRect
## A small 3D stage for Voyager select: the picked Voyager stands on a lit
## hexagonal pedestal in its idle animation, turning a little from side to
## side, with a light column in its class color behind it. A new pick arrives
## with a ring pulse and a cast flourish. Shared by offline select, the online
## draft and The Spire through the selected-Voyager strip
## (ui/voyager_select_detail.gd).
##
## The stage renders into its own SubViewport at the control's real on-screen
## pixel size (Voyager select scales its whole layer to the window), so the
## model stays sharp at 1080p and 4K and costs little at 720p. It only renders
## while visible. Presentation only: the model lives in the stage's own 3D
## world and never touches a match.
##
## build_plinth() is also used by the main menu's 3D scene (ui/menu_scene_3d.gd).

## Degrees the model turns to either side of facing the camera.
const SWAY_DEGREES := 18.0
## Seconds for one full side-to-side turn.
const SWAY_PERIOD := 9.0
## Seconds between idle flourishes (cast, then attack, alternating).
const FLOURISH_EVERY := 6.5
## Seconds the arrival ring pulse takes.
const PULSE_TIME := 0.7
## Frames the stage draws before it fades in, and the fade's length in seconds.
const REVEAL_FRAMES := 2
const REVEAL_FADE := 0.25

## Fewest milliseconds between two reveal sounds (_play_reveal).
const REVEAL_SOUND_GAP_MS := 220
static var _last_reveal_ms := -100000

## Team color for the model's glowing team strips.
var team_color := Color(0.3, 0.55, 1.0)
## Most pixels the stage draws; a bigger control stretches the picture.
var max_pixels := Vector2i(720, 640)

var _viewport := SubViewport.new()
var _stage := Node3D.new()
var _cam := Camera3D.new()
var _plinth: Node3D
var _accent_mats: Array[StandardMaterial3D] = []
var _beam_mat: ShaderMaterial
var _pulse: MeshInstance3D
var _pulse_t := 1.0
var _model: ChampionModel
var _data: ChampionData
var _skin := ""
var _accent := DarkRelay.UI_LINE
var _time := 0.0
var _flourish := 0.0
var _flourish_count := 0
var _revealed := false


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.size = Vector2i(200, 170)
	# Starts off: _ready turns it on after the screen's first frame (see _reveal).
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	self_modulate.a = 0.0
	add_child(_viewport)
	_viewport.add_child(_stage)
	_build_stage()
	texture = _viewport.get_texture()
	resized.connect(_fit_viewport)
	item_rect_changed.connect(_fit_viewport)


func _enter_tree() -> void:
	# Again if the strip moved the stage before it finished fading in.
	if not _revealed:
		_reveal()


## Voyager select draws its first frame without the stage; the stage starts
## rendering a frame later (its first frame compiles the stage's shaders,
## which can take a moment on a cold shader cache) and fades in once drawn,
## so opening Voyager select never looks hung.
func _reveal() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	for i in REVEAL_FRAMES:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if _revealed:
		return
	_revealed = true
	create_tween().tween_property(self, "self_modulate:a", 1.0, REVEAL_FADE)


func _build_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = DarkRelay.LIGHT_AMBIENT
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	VoyagerFinish.reflect(env)
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -32, 0)
	key.light_color = Color(0.84, 0.88, 1.0)
	key.light_energy = 1.1
	_stage.add_child(key)
	# Cool back light so dark hulls keep an outline against the screen.
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, 155, 0)
	rim.light_color = DarkRelay.NEBULA.lightened(0.35)
	rim.light_energy = 0.9
	_stage.add_child(rim)
	_plinth = build_plinth(_accent, 1.0, _accent_mats)
	_stage.add_child(_plinth)
	var beam := light_column(1.0, 3.6)
	_beam_mat = beam.material_override
	_beam_mat.set_shader_parameter("tint", _accent)
	_stage.add_child(beam)
	_pulse = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.96
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 4
	_pulse.mesh = tm
	var pm := DarkRelay.glow_mat(DarkRelay.SIGNAL, 3.0)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pulse.material_override = pm
	_pulse.position.y = 0.42
	_pulse.visible = false
	_stage.add_child(_pulse)
	_cam.fov = 30.0
	_stage.add_child(_cam)
	_cam.current = true


## A hexagonal two-tier pedestal (dark hull with a chamfered edge, its top
## at y = 0.4 * radius), with glowing seams in `accent`. The accent materials
## are appended to `accent_mats` so the caller can recolor them.
static func build_plinth(accent: Color, radius := 1.0, accent_mats: Array[StandardMaterial3D] = []) -> Node3D:
	var root := Node3D.new()
	root.name = "Plinth"
	var hull := DarkRelay.hull_mat()
	var dark := DarkRelay.hull_mat()
	dark.albedo_color = DarkRelay.VOID.lightened(0.07)
	var tiers := [
		# radius top, radius bottom, height, y center
		[1.25, 1.38, 0.16, 0.08, dark],
		[1.08, 1.2, 0.18, 0.25, hull],
		[0.98, 1.04, 0.06, 0.37, dark],
	]
	for t in tiers:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = t[0] * radius
		c.bottom_radius = t[1] * radius
		c.height = t[2] * radius
		c.radial_segments = 6
		c.rings = 1
		mi.mesh = c
		mi.material_override = t[4]
		mi.position.y = t[3] * radius
		mi.rotation_degrees.y = 30.0
		root.add_child(mi)
	# Glowing seams: one at the edge of each tier, brightest on top.
	var seams := [[1.21, 0.165, 1.2], [1.05, 0.345, 2.0], [0.7, 0.402, 2.6]]
	for s in seams:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = (s[0] - 0.025) * radius
		tm.outer_radius = s[0] * radius
		tm.rings = 6
		tm.ring_segments = 3
		ring.mesh = tm
		var m := DarkRelay.glow_mat(accent, s[2])
		accent_mats.append(m)
		ring.material_override = m
		ring.position.y = s[1] * radius
		ring.rotation_degrees.y = 30.0
		root.add_child(ring)
	# Six short light ribs down the sides, one on each corner.
	for i in 6:
		var a := TAU * i / 6.0
		var rib := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.14, 0.05) * radius
		rib.mesh = b
		var m := DarkRelay.glow_mat(accent, 1.6)
		accent_mats.append(m)
		rib.material_override = m
		rib.position = Vector3(cos(a) * 1.15, 0.25, sin(a) * 1.15) * radius
		root.add_child(rib)
	# The thin glowing seams and ribs are too small to cast a visible shadow.
	for c in root.get_children():
		if c is MeshInstance3D and c.material_override in accent_mats:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# One mesh per material: the plinth never moves apart, so fewer draw calls.
	StaticBatch.merge(root)
	return root


## A soft light column rising from the pedestal, brightest at the base.
static func light_column(radius: float, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius * 0.9
	c.bottom_radius = radius * 0.8
	c.height = height
	c.radial_segments = 24
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = BEAM_SHADER
	mi.material_override = m
	mi.position.y = 0.4 + height * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


const BEAM_SHADER := """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.3, 0.76, 0.97, 1.0);
uniform float strength = 0.22;
varying float h;
void vertex() {
	h = UV.y;
}
void fragment() {
	// Fade with height and toward the silhouette edges, so it reads as a soft
	// volume rather than a tube.
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	float up = pow(h, 3.0);
	float flicker = 0.9 + 0.1 * sin(TIME * 1.7 + h * 9.0);
	// Alpha-blended rather than additive, so it also works over Voyager
	// select's transparent stage.
	ALBEDO = tint.rgb;
	ALPHA = clamp(strength * edge * up * flicker, 0.0, 1.0);
}
"""


## Puts `data`'s model on the pedestal in `accent` light (the class color),
## or clears it when `data` is null or the Voyager has no model. `skin` is the
## look it wears ("" for the default).
func show_voyager(data: ChampionData, accent := DarkRelay.UI_LINE, skin := "") -> void:
	if accent != _accent:
		_accent = accent
		for m in _accent_mats:
			m.albedo_color = accent
			m.emission = accent
		_beam_mat.set_shader_parameter("tint", accent)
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
	_model.position.y = 0.4
	_frame_model()
	_time = 0.0
	_flourish = FLOURISH_EVERY * 0.5
	_pulse_t = 0.0
	_pulse.visible = true
	_model.on_cast("")
	_play_reveal()
	_model.update_state(0.0, 0.0, 1.0, false, false)


## A soft chime and thump as a Voyager arrives on a pedestal on screen. At
## most one every REVEAL_SOUND_GAP_MS across all pedestals, so hovering along
## The Spire's options doesn't chatter.
func _play_reveal() -> void:
	var now := Time.get_ticks_msec()
	if not is_visible_in_tree() or now - _last_reveal_ms < REVEAL_SOUND_GAP_MS:
		return
	_last_reveal_ms = now
	Audio.play_ui("world/pedestal_reveal")


## The Voyager on the pedestal (null when empty).
func voyager() -> ChampionData:
	return _data


## The model on the pedestal, for tests.
func model() -> ChampionModel:
	return _model


## Fits the camera to the model's size, so a hulking tank and a slim
## marksman both fill the frame with the pedestal's top edge in view.
func _frame_model() -> void:
	var box := bounds(_model, Transform3D.IDENTITY)
	var height := clampf(box.end.y, 1.4, 3.0)
	# Width across the screen; depth (a gun held forward) counts for less,
	# since the camera looks along it.
	var half_x := maxf(absf(box.position.x), absf(box.end.x))
	var half_z := maxf(absf(box.position.z), absf(box.end.z))
	var radius := clampf(maxf(half_x, half_z * 0.55), 0.6, 1.6)
	# Wider, never taller: the top stays at y = 0.4 under the model's feet.
	var w := clampf(radius * 1.2, 0.85, 1.25)
	_plinth.scale = Vector3(w, 1.0, w)
	_pulse.scale = _plinth.scale
	var aspect := float(_viewport.size.x) / maxf(_viewport.size.y, 1.0)
	# Frame from just under the pedestal's top edge to above the head.
	var span := maxf(height + 0.42, radius * 2.4 / maxf(aspect, 0.5))
	var dist := span * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) + radius * 0.5
	var focus := Vector3(0, 0.4 + height * 0.5 - 0.12, 0)
	_cam.position = focus + Vector3(0, dist * 0.16, dist)
	_cam.look_at(focus)


## The model's bounding box in `xf` space, from its meshes.
static func bounds(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for c in node.get_children():
		if not (c is Node3D) or not (c as Node3D).visible:
			continue
		var cxf: Transform3D = xf * (c as Node3D).transform
		var b := bounds(c, cxf)
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mb: AABB = cxf * (c as MeshInstance3D).mesh.get_aabb()
			b = mb if b.size == Vector3.ZERO else b.merge(mb)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


## Renders at the control's on-screen pixel size (Voyager select scales its
## layer), capped so a huge window never makes a huge render target.
func _fit_viewport() -> void:
	var k := get_global_transform_with_canvas().get_scale()
	var want := Vector2i((size * k).round().clamp(Vector2(16, 16), Vector2(max_pixels)))
	if want != _viewport.size:
		_viewport.size = want
		if _model != null:
			_frame_model()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_fit_viewport()
	if _pulse_t < 1.0:
		_pulse_t = minf(1.0, _pulse_t + delta / PULSE_TIME)
		var e := 1.0 - pow(1.0 - _pulse_t, 3.0)
		var grow := _plinth.scale.x * (1.0 + e * 0.7)
		_pulse.scale = Vector3(grow, 1.0, grow)
		(_pulse.material_override as StandardMaterial3D).albedo_color.a = 1.0 - _pulse_t
		_pulse.visible = _pulse_t < 1.0
	if _model == null:
		return
	_time += delta
	_model.rotation_degrees.y = 18.0 + SWAY_DEGREES * sin(_time * TAU / SWAY_PERIOD)
	_model.update_state(delta, 0.0, 1.0, false, false)
	_flourish -= delta
	if _flourish <= 0.0:
		_flourish = FLOURISH_EVERY
		_flourish_count += 1
		if _flourish_count % 2 == 1:
			_model.on_cast("")
		else:
			_model.on_attack()
