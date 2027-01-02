class_name VoyagerHero
extends TextureRect
## The chosen Voyager, large and live, in the middle of Voyager select: the
## match model in its idle animation, feet on the backdrop's pad
## (ui/voyager_select_stage.gd draws that). A new choice rises into place with a
## cast flourish, and enter() has it step in and strike a pose as it is locked in.
##
## It renders into its own SubViewport at the control's real pixel size, only
## while on screen. Presentation only: the model lives in its own 3D world and
## never touches a match.

## The entrance is over, or was skipped or cut short by another Voyager.
signal entered

## The entrance, in seconds: it walks in at WALK m/s, slows down over STOP and
## strikes its pose, which plays out over POSE.
const WALK_TIME := 0.42
const STOP := 0.34
const WALK := 3.9
const LAND := WALK_TIME + STOP
const POSE := 1.6
const PULSE := 0.7
## How much further off the camera starts.
const PULL := 0.07
## The picture is this much bigger during the entrance, so a raised weapon or the
## ring on the floor isn't cut off at its edge.
const ROOMIER := 1.25
## Off without a window, so tests go straight on. They may switch it on.
static var entrances := DisplayServer.get_name() != "headless"

## The control's shape: width for each px of height.
const ASPECT := 1400.0 / 1100.0
## The feet stand this share of the height above the control's lower edge.
const FEET := 0.055
const FOV := 26.0
const YAW := 18.0
## Degrees it turns to either side, and seconds for there and back.
const SWAY := 5.0
const SWAY_TIME := 11.0
const FLOURISH_EVERY := 7.0
const ARRIVE := 0.4
const RIM := 1.9
## The sound of the ability it poses with, under the pose, next to how loud it is in a match.
const OWN_SOUND_DB := -12.0
const RISE := 14.0
## Most pixels it renders; a bigger control stretches the picture.
const MOST_PIXELS := Vector2i(1680, 1320)
## It renders this much bigger than it shows, for finer lines and lighter outlines.
const SHARPER := 1.5
## Ambient occlusion fails in a smaller picture.
const LEAST_PIXELS := Vector2i(420, 330)

const LOOK := """
shader_type canvas_item;
// Grays the Voyager and gives it a red edge while it is about to be banned.
uniform float ban = 0.0;
uniform float shown = 0.0;
// The picture reaches past the control by this much, around its middle.
uniform float grow = 1.0;
uniform vec2 box = vec2(0.0);
const int READS = 16;
void vertex() {
	VERTEX += (UV - 0.5) * box * (grow - 1.0);
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (ban > 0.0) {
		float around = 0.0;
		for (int i = 0; i < READS; i++) {
			float a = float(i) * TAU / float(READS);
			vec2 way = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE;
			around += texture(TEXTURE, UV + way * 9.0).a + texture(TEXTURE, UV + way * 22.0).a;
		}
		around = smoothstep(0.0, 1.0, around / float(READS * 2)) * 0.5 * ban;
		float light = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
		vec3 dull = mix(c.rgb, vec3(light), 0.55 * ban) * (1.0 - 0.2 * ban);
		float a = c.a + around * (1.0 - c.a);
		c = vec4(mix(vec3(1.0, 0.24, 0.2), dull, c.a / max(a, 0.001)), a);
	}
	COLOR = vec4(c.rgb, c.a * shown);
}
"""

## Team color for the model's glowing team strips.
var team_color := Color(0.3, 0.55, 1.0)
## How far right of the middle it may reach, as a share of the height: wide
## Voyagers stand back until they fit, so nothing hides behind the panel.
var room := 0.43:
	set(value):
		if not is_equal_approx(room, value):
			room = value
			_frame()
## Where the stage wants it; the arrival moves it a little from there.
var home := Vector2.ZERO:
	set(value):
		home = value
		_place()

var _viewport := SubViewport.new()
var _cam := Camera3D.new()
var _rims: Array[DirectionalLight3D] = []
var _model: ChampionModel
var _data: ChampionData
var _skin := ""
var _time := 0.0
var _flourish := 0.0
var _count := 0
## Seconds into the entrance, or -1.
var _enter := -1.0
var _struck := false
var _pulse := MeshInstance3D.new()
var _beam: MeshInstance3D
var _arrive := 1.0
var _look := ShaderMaterial.new()
## Corners of the model's meshes, for framing it.
var _corners := PackedVector3Array()
## Frames drawn since the model changed: it shows once its first frame is ready.
var _drawn := 0


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = Shader.new()
	_look.shader.code = LOOK
	material = _look
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.size = LEAST_PIXELS
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.52, 0.75)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 0.35
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	VoyagerFinish.reflect(env)
	var world := WorldEnvironment.new()
	world.environment = env
	_viewport.add_child(world)
	var key := _light(Vector3(-38, -38, 0), Color(1, 0.95, 0.88), 1.35)
	key.shadow_enabled = true
	key.shadow_blur = 1.5
	key.directional_shadow_max_distance = 16.0
	_light(Vector3(-8, 40, 0), Color(0.6, 0.66, 0.95), 0.4)
	for yaw in [150.0, -150.0]:
		_rims.append(_light(Vector3(-18, yaw, 0), Color.WHITE, RIM))
	_cam.fov = FOV
	_viewport.add_child(_cam)
	_cam.current = true
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 4
	_pulse.mesh = ring
	_pulse.material_override = DarkRelay.glow_mat(DarkRelay.SIGNAL, 3.0)
	_pulse.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pulse.position.y = 0.03
	_beam = VoyagerPedestal.light_column(1.1, 3.4)
	_beam.position.y = 1.7
	for n in [_pulse, _beam]:
		n.hide()
		_viewport.add_child(n)
	texture = _viewport.get_texture()


func _light(turned: Vector3, color: Color, energy: float) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = turned
	light.light_color = color
	light.light_energy = energy
	_viewport.add_child(light)
	return light


## Stands `data` there wearing `skin` ("" for the default look), or nobody.
func show_voyager(data: ChampionData, skin := "") -> void:
	if data == _data and skin == _skin and (data == null or _model != null):
		return
	end_entrance()
	var changed := data != _data
	_data = data
	_skin = skin
	if _model != null:
		_model.queue_free()
		_model = null
	_corners.clear()
	_drawn = 0
	if data == null:
		_look.set_shader_parameter("shown", 0.0)
		return
	_model = ChampionModel.create(data, team_color, skin)
	if _model == null:
		return
	VoyagerFinish.close_up(_model)
	_viewport.add_child(_model)
	for rim in _rims:
		rim.light_color = data.color_tint.lerp(Color.WHITE, 0.25)
	(_pulse.material_override as StandardMaterial3D).albedo_color = data.color_tint
	(_pulse.material_override as StandardMaterial3D).emission = data.color_tint
	(_beam.material_override as ShaderMaterial).set_shader_parameter("tint", data.color_tint)
	_gather(_model, Transform3D.IDENTITY)
	_frame()
	_time = 0.0
	_flourish = FLOURISH_EVERY * 0.5
	if changed:
		_arrive = 0.0
		_model.on_cast("")
		if is_visible_in_tree():
			Audio.play_ui("world/pedestal_reveal")
	_model.rotation_degrees.y = YAW
	_model.update_state(0.0, 0.0, 1.0, false, false)
	_place()


## Has the Voyager step in from behind and strike its pose. False if it doesn't:
## nobody is there, or entrances are off. `entered` follows when it is over.
func enter() -> bool:
	if _model == null or not entrances or not Display.effect("select_entrances") or not is_visible_in_tree():
		return false
	end_entrance()
	_enter = 0.0
	_struck = false
	_arrive = 1.0
	_model.rotation_degrees.y = YAW
	_model.position = _way_in(0.0)
	_light_up(0.0)
	_place()
	Audio.play_ui("world/voyager_entrance")
	return true


## Opens the camera to `fov`, and wider by as much as the picture is bigger.
func _lens(fov: float) -> void:
	var grow := _grow()
	_cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov * 0.5)) * grow))
	_look.set_shader_parameter("grow", grow)


func _grow() -> float:
	return ROOMIER if entering() else 1.0


func entering() -> bool:
	return _enter >= 0.0


## Ends the entrance at once, with the Voyager on its mark.
func end_entrance() -> void:
	if _enter < 0.0:
		return
	_enter = -1.0
	_pulse.hide()
	_beam.hide()
	_lens(FOV)
	for rim in _rims:
		rim.light_energy = RIM
	if _model != null:
		_model.position = Vector3.ZERO
		_model.cast_key = ""
	_time = 0.0
	_flourish = FLOURISH_EVERY
	_place()
	entered.emit()


## Where it stands `t` seconds into the entrance. It walks the way it faces, so
## its feet stay planted.
func _way_in(t: float) -> Vector3:
	var left := maxf(WALK_TIME - t, 0.0) * WALK
	var slow := clampf((LAND - t) / STOP, 0.0, 1.0)
	left += WALK * STOP * 0.5 * slow * slow
	return Basis(Vector3.UP, deg_to_rad(YAW)) * Vector3(0, 0, -left)


func _walk_speed(t: float) -> float:
	return WALK * clampf((LAND - t) / STOP, 0.0, 1.0)


func _advance_entrance(delta: float) -> void:
	_enter += delta
	_model.position = _way_in(_enter)
	if not _struck and _enter >= LAND - 0.06:
		_struck = true
		_model.on_entrance()
		var id := _data.resource_path.get_file().get_basename()
		var slot := String(ChampionModel.ENTRANCE_KEYS.get(id, "R")).to_lower()
		var own := Audio.skin_sound(_skin, slot, id, -1)
		Audio.play_ui(own if own != "" else "champions/%s_%s" % [id, slot], OWN_SOUND_DB)
	_light_up(_enter)
	if _enter >= LAND + POSE:
		end_entrance()


## The camera, the rim lights, the ring on the floor and the light behind it.
func _light_up(t: float) -> void:
	var near := ChampionModel.ease01(t / (LAND + 0.2))
	_lens(FOV * (1.0 + PULL * (1.0 - near)))
	var hit := t - LAND
	var flash := 0.0 if hit < 0.0 else exp(-hit * 3.5)
	for rim in _rims:
		rim.light_energy = RIM * (1.0 + 1.6 * flash)
	_pulse.visible = hit >= 0.0 and hit < PULSE
	if _pulse.visible:
		var out := 1.0 - pow(1.0 - hit / PULSE, 3.0)
		_pulse.scale = Vector3(0.5 + 0.85 * out, 1.0, 0.5 + 0.85 * out)
		(_pulse.material_override as StandardMaterial3D).albedo_color.a = 1.0 - hit / PULSE
	_beam.visible = hit >= 0.0
	if _beam.visible:
		(_beam.material_override as ShaderMaterial).set_shader_parameter("strength", 0.5 * minf(1.0, hit / 0.08) * ChampionModel.ease01((POSE - hit) / 1.2))


func voyager() -> ChampionData:
	return _data


## The model standing there, for tests.
func model() -> ChampionModel:
	return _model


## The look it wears.
func skin() -> String:
	return _skin


## Fades to the look of a Voyager about to be banned.
func set_banning(on: bool) -> void:
	var now: float = _look.get_shader_parameter("ban") if _look.get_shader_parameter("ban") != null else 0.0
	if is_equal_approx(now, 1.0 if on else 0.0):
		return
	if not is_inside_tree():
		_look.set_shader_parameter("ban", 1.0 if on else 0.0)
		return
	create_tween().tween_method(func(x: float) -> void: _look.set_shader_parameter("ban", x), now, 1.0 if on else 0.0, 0.25)


func _gather(node: Node, xf: Transform3D) -> void:
	for c in node.get_children():
		if not (c is Node3D) or not (c as Node3D).visible:
			continue
		var at: Transform3D = xf * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var box := (c as MeshInstance3D).mesh.get_aabb()
			for i in 8:
				_corners.append(at * box.get_endpoint(i))
		_gather(c, at)


## Fits the camera to the model: feet on the same line for everyone, and no
## wider than `room`.
func _frame() -> void:
	if _model == null or _corners.is_empty():
		return
	var top := 0.0
	var reach := 0.0
	for p in _corners:
		top = maxf(top, p.y)
		reach = maxf(reach, maxf(absf(p.x), absf(p.z) * 0.55))
	top = clampf(top, 1.2, 3.6)
	reach = clampf(reach, 0.6, 1.8)
	var span := maxf(maxf(top, 1.9) * 1.1, reach * 2.1 / ASPECT)
	var slope := tan(deg_to_rad(FOV * 0.5))
	var turned := Basis(Vector3.UP, deg_to_rad(YAW))
	for attempt in 24:
		var away := span * 0.5 / slope + reach * 0.5
		var widest := 0.0
		for p in _corners:
			var q := turned * p
			widest = maxf(widest, q.x / maxf(away - q.z, 0.5))
		if widest * 0.5 / slope <= room:
			break
		span *= 1.03
	var dist := span * 0.5 / slope + reach * 0.5
	var focus := Vector3(0, span * (0.5 - FEET), 0)
	_cam.position = focus + Vector3(0, dist * 0.05, dist)
	_cam.look_at_from_position(_cam.position, focus)


func _place() -> void:
	var t := 1.0 - pow(1.0 - _arrive, 3.0)
	position = home + Vector2(0, RISE * (1.0 - t))
	_look.set_shader_parameter("shown", t * _faded_in() if _drawn > 1 and _model != null else 0.0)


## How much of it shows: it fades in as it starts to walk.
func _faded_in() -> float:
	return 1.0 if _enter < 0.0 else ChampionModel.ease01(_enter / 0.22)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _model == null:
		return
	var k := get_global_transform_with_canvas().get_scale()
	var want := Vector2i(((size * k * SHARPER).clamp(Vector2(LEAST_PIXELS), Vector2(MOST_PIXELS)) * _grow()).round())
	_look.set_shader_parameter("box", size)
	if want != _viewport.size:
		_viewport.size = want
	_drawn += 1
	if _drawn > 1 and _arrive < 1.0:
		_arrive = minf(1.0, _arrive + minf(delta, 0.05) / ARRIVE)
	_place()
	if _enter >= 0.0:
		# A hitch must not eat the steps.
		delta = minf(delta, 0.05)
		_model.update_state(delta, _walk_speed(_enter), 1.0, false, false)
		_advance_entrance(delta)
		return
	_time += delta
	_model.rotation_degrees.y = YAW + SWAY * sin(_time * TAU / SWAY_TIME)
	_model.update_state(delta, 0.0, 1.0, false, false)
	_flourish -= delta
	if _flourish <= 0.0:
		_flourish = FLOURISH_EVERY
		_count += 1
		if _count % 2 == 1:
			_model.on_cast("")
		else:
			_model.on_attack()
