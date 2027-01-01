class_name SkinStage
extends Control
## A skin standing in its place: the beach for High Tide, a toy shop for Toy
## Shop and so on. Every skin set has one place, skins without a set stand in
## the ship's dock, and outdoor places also come at sunset and at night, so a
## new skin in a set needs no work of its own.
##
## The place is a picture drawn ahead of time (tools/skin_places), so it costs
## next to nothing. Only the Voyager is 3D: it renders over the picture through
## the same camera, in the place's own light, with its shadow on the ground.
## Presentation only: the model lives in the stage's own 3D world.

## The camera every place was drawn through.
const FOV := 30.0
const EYE := Vector3(-1.35, 1.45, 6.4)
const LOOK := Vector3(-1.35, 1.22, 0.0)
const PLATE := Vector2(2560, 1080)
const DIR := "res://art/skin_places/"
const DATA := "res://data/skin_places.json"
const DOCK := "dock"
## How much of the space a Voyager fills, in meters.
const TALLEST := 2.25
const WIDEST := 2.7
const SWAY_DEGREES := 14.0
const SWAY_PERIOD := 9.0
const FLOURISH_EVERY := 7.0
const FADE := 0.35
const NEAR := 0.1
## Clear ground that only takes the Voyager's shadow.
const SHADOW := """
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
void fragment() {
	ALBEDO = vec3(0.02, 0.025, 0.07);
	ALPHA = 0.0;
}
void light() {
	ALPHA = max(ALPHA, 0.6 * (1.0 - ATTENUATION));
}
"""

## Draws only the edge of the Voyager until `seen` is 1. The shadow on the
## ground is never this opaque, so it stays out of it.
const OUTLINE := """
shader_type canvas_item;
uniform vec4 line : source_color = vec4(1.0);
uniform float seen = 1.0;
uniform float wide = 2.0;
void fragment() {
	vec4 full = texture(TEXTURE, UV);
	float body = smoothstep(0.62, 0.8, full.a);
	float around = 1.0;
	for (int i = 0; i < 12; i++) {
		float a = float(i) * 0.5236;
		around = min(around, smoothstep(0.62, 0.8, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * wide).a));
	}
	float edge = body * (1.0 - around);
	COLOR = mix(vec4(line.rgb, edge * line.a), full, seen);
}
"""

static var _data := {}

## Where the Voyager stands across the stage, 0 to 1.
var stand := 0.68:
	set(value):
		stand = value
		_fit()
## Bigger than 1 comes closer, to the height `hold` (meters above the ground).
var zoom := 1.0:
	set(value):
		zoom = value
		_fit()
var hold := 0.0:
	set(value):
		hold = value
		_fit()
## 1 shows everything. Below that the place is dark and the Voyager fades to
## its outline in `outline` (ui/unlock_reveal.gd).
var seen := 1.0:
	set(value):
		if is_equal_approx(value, seen):
			return
		seen = value
		if seen < 1.0 and _view.material == null:
			var shader := Shader.new()
			shader.code = OUTLINE
			var mat := ShaderMaterial.new()
			mat.shader = shader
			_view.material = mat
		if seen >= 1.0:
			_view.material = null
		else:
			_view.material.set_shader_parameter("seen", seen)
			_view.material.set_shader_parameter("line", outline)
			_view.material.set_shader_parameter("wide", maxf(1.5, _viewport.size.y / 360.0))
		_air.modulate.a = seen
		queue_redraw()
var outline := Color.WHITE
var team_color := Color(0.62, 0.66, 0.78)
## Most pixels the model is drawn with; a bigger stage stretches it.
var max_pixels := Vector2i(1920, 1080)

var _plate: Texture2D
var _old_plate: Texture2D
var _fade := 1.0
var _look := ""
var _waiting := ""
var _place := Rect2()
var _viewport := SubViewport.new()
var _view := TextureRect.new()
var _air := Air.new()
var _env := Environment.new()
var _key := DirectionalLight3D.new()
var _rims: Array[DirectionalLight3D] = []
var _cam := Camera3D.new()
var _model: ChampionModel
var _voyager: ChampionData
var _skin := ""
var _time := 0.0
var _flourish := 0.0
var _flourishes := 0


static func _catalog() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data


## The picture a skin stands in, or a Voyager's default look for any other id:
## the place of its set, at its time of day.
static func look_of(skin: String) -> String:
	var data := _catalog()
	var place: String = data.sets.get(str(VoyagerSkins.every_entry(skin).get("set", "")), DOCK)
	if not data.looks.has(place + "_night"):
		return place
	var mood: String = data.moods.get(skin, ["", "", "_sunset", "_night"][skin.md5_text().right(1).hex_to_int() & 3])
	return place + mood


## The small picture of a skin in its place, for cards, or of a Voyager's
## default look for its id. One without a picture yet shows its loading art.
static func card_path(skin: String) -> String:
	var path := DIR + "cards/" + skin + ".jpg"
	return path if ResourceLoader.exists(path) else AbilityIcons.SPLASH_DIR + ("skins/" if VoyagerSkins.every().has(skin) else "") + skin + ".jpg"


## The size that fits a model with these bounds on the stage.
static func scale_for(bounds: AABB) -> float:
	return minf(TALLEST / maxf(bounds.end.y, 0.8), WIDEST / maxf(bounds.size.x, 0.5))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_view.texture = _viewport.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.add_child(_viewport)
	add_child(_view)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_air)
	_build()
	resized.connect(_fit)


func _ready() -> void:
	_fit()


func _build() -> void:
	_env.background_mode = Environment.BG_CLEAR_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_hdr_threshold = 1.0
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	VoyagerFinish.reflect(_env)
	var world := WorldEnvironment.new()
	world.environment = _env
	_viewport.add_child(world)
	_key.shadow_enabled = true
	_key.shadow_blur = 1.6
	_key.directional_shadow_max_distance = 16.0
	_viewport.add_child(_key)
	for yaw: float in [150.0, -150.0]:
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-18, yaw, 0)
		rim.light_energy = 1.3
		rim.light_cull_mask = 2
		_viewport.add_child(rim)
		_rims.append(rim)
	# Only the shadow of the Voyager shows on it.
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(14, 14)
	ground.mesh = plane
	var catcher := ShaderMaterial.new()
	catcher.shader = Shader.new()
	catcher.shader.code = SHADOW
	ground.material_override = catcher
	_viewport.add_child(ground)
	_viewport.add_child(_cam)
	_cam.look_at_from_position(EYE, LOOK)
	_cam.current = true


## Everything is there and drawn sharp, for the tool that takes the cards.
func settled() -> bool:
	return _waiting == "" and _fade >= 1.0


## Puts Voyager `d` in skin `skin` ("" for the default look) in its place.
func show_skin(d: ChampionData, skin := "") -> void:
	if d == _voyager and skin == _skin and (d == null or _model != null):
		return
	_voyager = d
	_skin = skin
	if _model != null:
		_model.queue_free()
		_model = null
	if d == null:
		return
	_go_to(look_of(skin if skin != "" else AccountProgress.voyager_id(d)))
	_model = ChampionModel.create(d, team_color, skin)
	if _model == null:
		return
	VoyagerFinish.close_up(_model)
	_viewport.add_child(_model)
	_model.update_state(0.0, 0.0, 1.0, false, false)
	_model.scale = Vector3.ONE * scale_for(VoyagerPedestal.bounds(_model, Transform3D.IDENTITY))
	for part: VisualInstance3D in _model.find_children("*", "VisualInstance3D", true, false):
		# A part on no layer is a hidden one.
		if part.layers != 0:
			part.layers |= 2
	_time = 0.0
	_flourish = FLOURISH_EVERY * 0.5
	_model.on_cast("")


func voyager() -> ChampionData:
	return _voyager


func skin() -> String:
	return _skin


func look() -> String:
	return _look


## The picture loads beside the game and fades in over the last one.
func _go_to(wanted: String) -> void:
	if wanted == _look:
		return
	_look = wanted
	_waiting = DIR + wanted + ".jpg"
	ResourceLoader.load_threaded_request(_waiting)
	var light: Dictionary = _catalog().looks[wanted]
	_key.light_color = Color(light.key)
	_key.light_energy = light.energy
	_key.rotation_degrees = Vector3(light.turn[0], light.turn[1], 0)
	_env.ambient_light_color = Color(light.ambient)
	_env.ambient_light_energy = light.ambient_energy
	for rim in _rims:
		rim.light_color = _key.light_color.lerp(Color.WHITE, 0.3)
	_air.start(light.drift)


func _process(delta: float) -> void:
	if _waiting != "" and ResourceLoader.load_threaded_get_status(_waiting) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_old_plate = _plate
		_plate = ResourceLoader.load_threaded_get(_waiting)
		_waiting = ""
		_fade = 0.0
	if not is_visible_in_tree():
		return
	if _fade < 1.0:
		_fade = minf(1.0, _fade + delta / FADE)
		if _fade >= 1.0:
			_old_plate = null
		queue_redraw()
	_fit_pixels()
	if _model == null:
		return
	_time += delta
	_model.rotation_degrees.y = -14.0 + SWAY_DEGREES * sin(_time * TAU / SWAY_PERIOD)
	_model.update_state(delta, 0.0, 1.0, false, false)
	_flourish -= delta
	if _flourish <= 0.0:
		_flourish = FLOURISH_EVERY
		_flourishes += 1
		if _flourishes % 2 == 1:
			_model.on_cast("")
		else:
			_model.on_attack()


func _draw() -> void:
	if _old_plate != null:
		draw_texture_rect(_old_plate, _place, false, Color(seen, seen, seen))
	if _plate != null:
		draw_texture_rect(_plate, _place, false, Color(seen, seen, seen, _fade))


## Where the picture goes so the Voyager stands at `stand`, covering the whole
## stage, and the camera that sees the model in the same spot of it.
func _fit() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	# Pixels of the picture for a slope of 1 through the camera.
	var per := PLATE.y * 0.5 / tan(deg_to_rad(FOV * 0.5))
	var feet := _cam.transform.affine_inverse() * Vector3(0, hold, 0)
	var spot := PLATE * 0.5 + Vector2(feet.x, -feet.y) / -feet.z * per
	var k := maxf(size.y / PLATE.y * zoom, maxf(size.x * stand / spot.x, size.x * (1.0 - stand) / (PLATE.x - spot.x)))
	k = maxf(k, size.y / PLATE.y)
	var at := Vector2(size.x * stand, size.y * spot.y / PLATE.y) - spot * k
	_place = Rect2(at, PLATE * k)
	var middle := (size * 0.5 - at) / k - PLATE * 0.5
	_cam.set_frustum(size.y / k / per * NEAR, Vector2(middle.x, -middle.y) / per * NEAR, NEAR, 60.0)
	_air.reach = size.y / 1080.0
	queue_redraw()
	_fit_pixels()


func _fit_pixels() -> void:
	var wanted := size * get_global_transform_with_canvas().get_scale()
	wanted *= minf(1.0, minf(max_pixels.x / maxf(wanted.x, 1.0), max_pixels.y / maxf(wanted.y, 1.0)))
	var now := Vector2i(wanted.round().max(Vector2(16, 16)))
	if now != _viewport.size:
		_viewport.size = now


## Snow, petals, confetti or sparks in the air of a place.
class Air extends Control:
	const MOST := 60
	## Pixels for one meter on a stage 1080 high.
	const METER := 260.0
	var reach := 1.0
	var _bits: Array = []
	var _falls := false
	var _flat := false
	var _t := 0.0

	func start(drift: Dictionary) -> void:
		_bits.clear()
		_falls = drift.get("falls", false)
		_flat = drift.get("flat", false)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in mini(int(drift.get("count", 0)), MOST):
			_bits.append({"at": Vector2(rng.randf(), rng.randf()), "speed": rng.randf_range(0.5, 1.0), "turn": rng.randf() * TAU,
				"size": rng.randf_range(drift.size[0], drift.size[1]) * METER, "color": Color(drift.colors[i % drift.colors.size()])})
		queue_redraw()

	func _process(delta: float) -> void:
		if not _bits.is_empty() and is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		for b: Dictionary in _bits:
			var way: float = _t * b.speed * (0.055 if _falls else -0.02)
			var high := fposmod(b.at.y + way, 1.0)
			var p := Vector2(fposmod(b.at.x + 0.015 * sin(_t * 0.7 * b.speed + b.turn), 1.0), high) * size
			# In and out softly at the top and the bottom.
			var shown := smoothstep(0.0, 0.12, high) * smoothstep(1.0, 0.85, high)
			var r: float = b.size * reach
			if _flat:
				draw_set_transform(p, b.turn + _t * b.speed, Vector2(1.0, absf(sin(_t * 1.3 * b.speed + b.turn)) * 0.8 + 0.2))
				draw_rect(Rect2(-r * 0.5, -r * 0.75, r, r * 1.5), Color(b.color, 0.85 * shown))
			else:
				if not _falls:
					shown *= 0.55 + 0.45 * sin(_t * 2.0 * b.speed + b.turn)
				draw_circle(p, r, Color(b.color, 0.8 * shown), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
