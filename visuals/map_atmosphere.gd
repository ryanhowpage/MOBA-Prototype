class_name MapAtmosphere
extends Node3D
## Ambient life on each map: drifting dust round the camera, slanted light
## shafts over the jungle, ripples on water (wakes behind the units you can
## see, and drips), and ambient creatures. Each map has its own set:
##
## - Relay Prime: violet dust rising slowly, cool light shafts with moths
##   fluttering in them, ripples and wakes on the river, and void rays gliding
##   through the nebula below the deck's edges.
## - The Delta: amber embers drifting on a warm draft, warm light shafts,
##   coolant puddles under some of the shafts that ripple as drips land and
##   units walk through, and small flocks of scrap gulls circling over the
##   jungles.
## - The Spire: pale frost motes and wind streaks blowing across the deck,
##   cold light shafts, and sky whales swimming through the void far below
##   (no water on this map).
##
## Readability rules: nothing here is team colored, nothing glows past the
## match's bloom threshold (MapLook: glow_hdr_threshold 1.3), nothing casts a
## shadow, shafts and their light pools stay off the lanes and the river, and
## ground ripples are thin, soft and small so they never read as an ability
## zone. Wakes only follow units the viewer can see, so they give nothing away
## through the fog of war; drips and creatures are random.
##
## Each map also has a quiet ambient sound bed (THEMES sound): a hull drone
## with the river trickling on Relay Prime, furnace machinery and crackling
## embers on The Delta, gusting wind and a far sky whale on The Spire. It is
## one looping player with no position (Audio.play_loop), so it costs no
## per-frame work here.
##
## Pure presentation: no collision, pathing, vision or simulation changes.
## Skipped on a headless or dedicated server and wherever Game.presentation
## is off. Settings (F10) > Map Atmosphere
## (Display.map_atmosphere) turns it all off, the sound bed included.

## Tests build it headless when this is true.
static var force := false

## Audio.play_loop slot for the map's ambient sound bed.
const AMBIENCE_SLOT := "map_ambience"

## Per-map looks. dust: mote color, count, size, drift velocity (m/s), rise;
## shaft: tint, count, strength; ripple: tint (alpha = strength) or none;
## creature: which kind flies or swims here; sound: the map's quiet ambient
## loop (tools/sfx_gen/kits/maps.py), one non-positional player in Audio.
const THEMES := {
	MatchSetup.MAP_PRIME: {
		"sound": "world/atmo_prime",
		"dust": Color(0.78, 0.7, 1.0, 0.75), "dust_count": 240, "dust_size": 0.1,
		"wind": Vector3(0.12, 0.09, -0.08),
		"streaks": 0,
		"shaft": Color(0.62, 0.66, 1.0), "shafts": 12, "shaft_strength": 0.22,
		"ripple": Color(0.95, 0.93, 1.0, 0.9),
		"creature": "ray",
		"seed": 11,
	},
	MatchSetup.MAP_DELTA: {
		"sound": "world/atmo_delta",
		"dust": Color(1.0, 0.66, 0.36, 0.8), "dust_count": 200, "dust_size": 0.085,
		"wind": Vector3(0.22, 0.16, 0.1),
		"streaks": 0,
		"shaft": Color(1.0, 0.82, 0.6), "shafts": 10, "shaft_strength": 0.08,
		"ripple": Color(1.0, 0.9, 0.72, 0.9),
		"creature": "gull",
		"seed": 23,
	},
	MatchSetup.MAP_SPIRE: {
		"sound": "world/atmo_spire",
		"dust": Color(0.85, 0.94, 1.0, 0.75), "dust_count": 220, "dust_size": 0.08,
		"wind": Vector3(1.6, -0.05, 0.55),
		"streaks": 36,
		"shaft": Color(0.78, 0.88, 1.0), "shafts": 6, "shaft_strength": 0.15,
		"ripple": Color(0, 0, 0, 0),
		"creature": "whale",
		"seed": 37,
	},
}

## Shafts fall from openings high above the deck, leaning a little toward
## screen right. (They can't follow the key light: it travels almost along
## the camera's view, so shafts parallel to it would be seen end on.)
const SHAFT_AXIS := Vector3(0.36, 1.0, 0.08)
const SHAFT_HEIGHT := 16.0
const SHAFT_RADIUS := Vector2(1.5, 2.3)  # top, bottom
## Shafts and their light pools keep this far from any lane edge and the river.
const SHAFT_CLEAR := 4.0
const SHAFT_SPACING := 13.0
const DUST_BOX := Vector3(22.0, 3.0, 17.0)
const DUST_LIFE := 9.0
## The camera jumps farther than this (teleport, respawn, minimap click): the
## dust restarts round the new spot instead of slowly filling in.
const DUST_JUMP := 28.0
## The Delta's coolant puddles: how many (under the first light shafts) and
## their half size (x, z).
const PUDDLES := 6
const PUDDLE_RADIUS := Vector2(1.7, 1.2)
const PUDDLE_OFFSET := Vector3(-3.4, 0.0, 2.6)
const RIPPLE_POOL := 40
const RIPPLE_LIFE := 1.3
const WAKE_EVERY := 0.32
const WAKE_SCAN := 0.1
const DRIP_EVERY := 0.2
## Drips land within this far of the spot the camera looks at.
const DRIP_NEAR := 16.0
## Relay Prime: rings that would be smaller than this (meters across) between
## the water's edges are left out, and how far a pit's lip reaches past its floor.
const RIPPLE_MIN := 0.7
const PIT_LIP := 0.6

const DUST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = (1.0 - smoothstep(0.2, 1.0, r)) * COLOR.a * tint.a;
	ALBEDO = tint.rgb * a;
}
"""

const STREAK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color;
void fragment() {
	float along = 1.0 - abs(UV.x - 0.5) * 2.0;
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	float a = smoothstep(0.0, 0.8, along) * smoothstep(0.0, 0.7, across) * COLOR.a * tint.a;
	ALBEDO = tint.rgb * a;
}
"""

const SHAFT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
uniform float strength = 0.07;
uniform float height = 16.0;
varying float h;
varying float seed;
void vertex() {
	h = VERTEX.y / height + 0.5;
	seed = INSTANCE_CUSTOM.x;
}
void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float core = pow(facing, 2.0);
	float fade = smoothstep(0.0, 0.06, h) * (1.0 - smoothstep(0.25, 1.0, h));
	float flick = 0.72 + 0.28 * sin(TIME * 0.35 + seed * 6.28);
	// A camera standing in the light (the match ending) isn't fogged by it.
	float near = smoothstep(2.0, 7.0, -VERTEX.z);
	ALBEDO = tint * strength * core * fade * flick * near;
}
"""

const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 tint : source_color;
uniform float strength = 0.05;
varying float seed;
void vertex() { seed = INSTANCE_CUSTOM.x; }
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = 1.0 - smoothstep(0.0, 1.0, r);
	float flick = 0.72 + 0.28 * sin(TIME * 0.35 + seed * 6.28);
	ALBEDO = tint * strength * a * a * flick;
}
"""

const RIPPLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 tint : source_color;
uniform vec3 trough : source_color = vec3(0.05, 0.04, 0.1);
varying vec4 cd;
void vertex() { cd = INSTANCE_CUSTOM; }
void fragment() {
	float age = cd.x;
	float r = length(UV - 0.5) * 2.0;
	float w = fwidth(r) * 1.5 + 0.05;
	float rad = 0.12 + age * 0.82;
	// A bright crest with a darker trough just inside it, so a ring reads
	// on the light river and on dark coolant alike; a second, fainter ring
	// follows the first.
	float crest = 1.0 - smoothstep(0.0, w, abs(r - rad));
	float low = 1.0 - smoothstep(0.0, w * 1.6, abs(r - (rad - w * 2.2)));
	float crest2 = (1.0 - smoothstep(0.0, w, abs(r - rad * 0.6))) * 0.55 * step(0.15, age);
	float fade = (1.0 - age) * cd.y * tint.a;
	float c = max(crest, crest2);
	ALBEDO = mix(trough, tint.rgb, c / max(c + low * 0.6, 0.001));
	ALPHA = clamp(max(c * 0.7, low * 0.28) * fade, 0.0, 1.0);
}
"""

const PUDDLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 sheen : source_color = vec3(0.5, 0.45, 0.4);
varying float seed;
void vertex() { seed = INSTANCE_CUSTOM.x; }
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = 0.78 + 0.22 * n(p * 2.6 + seed * 31.0);
	float a = 1.0 - smoothstep(edge - 0.25, edge, length(p));
	// Dark coolant with a soft sheen toward one side, as if it caught the
	// light from the shaft above.
	float glint = smoothstep(0.2, 0.9, dot(p, vec2(0.6, -0.8))) * a;
	ALBEDO = mix(vec3(0.015, 0.025, 0.03), sheen * 0.35, glint * 0.5);
	ALPHA = a * 0.62;
}
"""

## Creatures: dark matte bodies (lit by the match lights) with a faint
## emissive accent; wings or tails flap in the vertex shader. VERTEX.x is
## the span (wings), VERTEX.z the length (nose -z, tail +z).
const CREATURE_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec3 body : source_color;
uniform vec3 accent : source_color;
uniform float accent_energy = 0.6;
uniform float flap_rate = 1.0;
uniform float flap_amp = 0.3;
uniform float swim = 0.0;
varying float glow;
void vertex() {
	float phase = INSTANCE_CUSTOM.x * 6.28;
	float span = abs(VERTEX.x);
	VERTEX.y += sin(TIME * flap_rate + phase) * flap_amp * span * span;
	VERTEX.x += sin(TIME * flap_rate * 0.8 + phase - VERTEX.z * 1.6) * swim * max(VERTEX.z, 0.0);
	glow = COLOR.r;
}
void fragment() {
	ALBEDO = body;
	ROUGHNESS = 0.7;
	METALLIC = 0.2;
	EMISSION = accent * accent_energy * glow;
}
"""

var map_id := MatchSetup.MAP_PRIME
var info := {}
## Relay Prime's river half width (meters); 0 on maps without one.
var river_half := 0.0

var _theme: Dictionary
var _rng := RandomNumberGenerator.new()
var _dust: GPUParticles3D
var _streaks: GPUParticles3D
var _last_focus := Vector3.INF
var _shaft_spots: Array[Vector3] = []
var _puddle_spots: Array[Vector3] = []
var _ripples: MultiMesh
var _ripple_age := PackedFloat32Array()
var _ripple_next := 0
var _ripple_live := 0
## Polygons (ground plane) the ripples stay in: the river, or coolant puddles.
var _waters: Array[PackedVector2Array] = []
var _wake_last := {}  # unit instance id -> [last position, seconds since its last ring]
var _scan_t := 0.0
var _drip_t := 0.0
## Creature flocks: {mm: MultiMesh, rows: [ {center, radius, speed, phase, y, ...} ]}
var _flocks: Array = []
var _time := 0.0


## Builds the current map's atmosphere under `parent` and returns it (null on
## a headless or dedicated server, or any run without presentation, such as a
## server started with a window: Game.presentation; unless `force`).
static func attach(parent: Node3D, map: String, map_info: Dictionary = {}, river_half_width := 0.0) -> MapAtmosphere:
	if not force and (not Game.presentation or OS.has_feature("dedicated_server") or DisplayServer.get_name() == "headless"):
		return null
	var a := MapAtmosphere.new()
	a.name = "MapAtmosphere"
	a.map_id = map if THEMES.has(map) else MatchSetup.MAP_PRIME
	a.info = map_info
	a.river_half = river_half_width
	parent.add_child(a)
	return a


func _ready() -> void:
	_theme = THEMES[map_id]
	_rng.seed = int(_theme.seed)
	_build_dust()
	_build_shafts()
	_build_ripples()
	_build_creatures()
	_set_on(Display.map_atmosphere)
	if not Display.map_atmosphere_changed.is_connected(_set_on):
		Display.map_atmosphere_changed.connect(_set_on)


func _exit_tree() -> void:
	if Display.map_atmosphere_changed.is_connected(_set_on):
		Display.map_atmosphere_changed.disconnect(_set_on)
	Audio.stop_loop(AMBIENCE_SLOT, 0.8, self)


func _set_on(on: bool) -> void:
	visible = on
	if on:
		Audio.play_loop(AMBIENCE_SLOT, _theme.get("sound", ""), "SFX", 3.0, self)
	else:
		Audio.stop_loop(AMBIENCE_SLOT, 0.8, self)
	set_process(on)
	if _dust:
		_dust.emitting = on
	if _streaks:
		_streaks.emitting = on


func _process(delta: float) -> void:
	_time += delta
	_follow_camera()
	_update_ripples(delta)
	_update_creatures()


## MapMood: the dust takes on `color` and drifts up to `rush` times its speed
## faster, by `amount` (0: the map's own dust).
func set_mood(amount: float, color: Color, rush: float) -> void:
	var tint := (_theme.dust as Color).lerp(color, amount)
	for p in [_dust, _streaks]:
		if p == null:
			continue
		p.speed_scale = 1.0 + rush * amount
		var m := (p.draw_pass_1 as Mesh).surface_get_material(0) as ShaderMaterial
		m.set_shader_parameter("tint", tint if p == _dust else Color(tint, 0.3 + 0.2 * amount))


# --- Dust ---------------------------------------------------------------------

func _particles(count: int, mesh: Mesh, velocity: Vector3, spread: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = DUST_LIFE
	p.preprocess = DUST_LIFE
	p.local_coords = false
	p.fixed_fps = 30
	p.interpolate = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(-DUST_BOX * 2.0, DUST_BOX * 4.0)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = DUST_BOX
	m.gravity = Vector3.ZERO
	var speed := velocity.length()
	m.direction = velocity.normalized() if speed > 0.0 else Vector3.UP
	m.spread = spread
	m.initial_velocity_min = speed * 0.6
	m.initial_velocity_max = speed * 1.4
	m.scale_min = 0.6
	m.scale_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.75, Color(1, 1, 1, 0.8))
	var tex := GradientTexture1D.new()
	tex.gradient = ramp
	m.color_ramp = tex
	p.process_material = m
	p.draw_pass_1 = mesh
	add_child(p)
	return p


func _build_dust() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * float(_theme.dust_size)
	quad.material = _shader_mat(DUST_SHADER, {"tint": _theme.dust})
	_dust = _particles(int(_theme.dust_count), quad, _theme.wind, 35.0)
	_dust.name = "Dust"
	var n := int(_theme.streaks)
	if n <= 0:
		return
	# Wind streaks: thin flat dashes lying along the wind, a little above
	# head height so they pass over the fight.
	var wind: Vector3 = _theme.wind
	var flat := Vector3(wind.x, 0.0, wind.z).normalized()
	var side := flat.cross(Vector3.UP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_len := 0.9
	var half_w := 0.018
	var c := [-flat * half_len - side * half_w, flat * half_len - side * half_w, flat * half_len + side * half_w, -flat * half_len + side * half_w]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.add_vertex(c[i])
	var mesh := st.commit()
	mesh.surface_set_material(0, _shader_mat(STREAK_SHADER, {"tint": Color(_theme.dust.r, _theme.dust.g, _theme.dust.b, 0.3)}))
	_streaks = _particles(n, mesh, wind * 4.5, 4.0)
	_streaks.name = "WindStreaks"
	_streaks.lifetime = 3.0
	_streaks.preprocess = 3.0


## Keeps the dust round the spot the camera looks at.
func _follow_camera() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var o := cam.global_position
	var d := -cam.global_transform.basis.z
	var focus := Vector3(o.x, 0.0, o.z)
	if d.y < -0.05:
		focus = o + d * (-o.y / d.y)
	var jumped := _last_focus != Vector3.INF and Game.flat_dist(focus, _last_focus) > DUST_JUMP
	_last_focus = focus
	for p in [_dust, _streaks]:
		if p == null:
			continue
		# Upwind of the focus, so motes drift across the view instead of out.
		var wind: Vector3 = _theme.wind
		var lead := Vector3(wind.x, 0.0, wind.z).normalized() * (6.0 if p == _streaks else 2.0)
		p.global_position = focus + Vector3(0, 2.2, 0) - lead
		if jumped:
			p.restart()


# --- Light shafts ---------------------------------------------------------------

func _build_shafts() -> void:
	_shaft_spots = _pick_shaft_spots(int(_theme.shafts))
	if _shaft_spots.is_empty():
		return
	var up := SHAFT_AXIS.normalized()
	var x := up.cross(Vector3.FORWARD).normalized()
	var z := x.cross(up).normalized()
	var tilt := Basis(x, up, z)
	var cyl := CylinderMesh.new()
	cyl.top_radius = SHAFT_RADIUS.x
	cyl.bottom_radius = SHAFT_RADIUS.y
	cyl.height = SHAFT_HEIGHT
	cyl.radial_segments = 14
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	var shafts := _multimesh(cyl, _shaft_spots.size(), _shader_mat(SHAFT_SHADER,
		{"tint": _theme.shaft, "strength": _theme.shaft_strength, "height": SHAFT_HEIGHT}))
	var pool := QuadMesh.new()
	pool.orientation = PlaneMesh.FACE_Y
	pool.size = Vector2.ONE
	var pools := _multimesh(pool, _shaft_spots.size(), _shader_mat(POOL_SHADER,
		{"tint": _theme.shaft, "strength": float(_theme.shaft_strength) * 0.7}))
	# The pool is where the slanted shaft meets the deck: an ellipse stretched
	# along the light's ground direction.
	var ground := Vector3(up.x, 0.0, up.z).normalized()
	var stretch := 1.0 / maxf(up.y, 0.3)
	for i in _shaft_spots.size():
		var p := _shaft_spots[i]
		var seed_v := _rng.randf()
		shafts.multimesh.set_instance_transform(i, Transform3D(tilt, p + up * (SHAFT_HEIGHT * 0.5 - 0.3)))
		shafts.multimesh.set_instance_custom_data(i, Color(seed_v, 0, 0, 0))
		var pb := Basis(ground * SHAFT_RADIUS.y * 2.0 * stretch, Vector3.UP, ground.cross(Vector3.UP) * SHAFT_RADIUS.y * 2.0)
		pools.multimesh.set_instance_transform(i, Transform3D(pb, p + Vector3(0, 0.04, 0)))
		pools.multimesh.set_instance_custom_data(i, Color(seed_v, 0, 0, 0))
	shafts.name = "LightShafts"
	pools.name = "LightPools"


## Up to `count` ground spots off the lanes and the river, inside the deck,
## at least SHAFT_SPACING apart. Seeded per map, so every client matches.
func _pick_shaft_spots(count: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var bounds := Game.map_bounds
	if bounds.size() < 3 or count <= 0:
		return out
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in bounds:
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	var tries := 0
	while out.size() < count and tries < count * 80:
		tries += 1
		var p2 := Vector2(_rng.randf_range(lo.x, hi.x), _rng.randf_range(lo.y, hi.y))
		if not _shaft_spot_ok(p2, bounds):
			continue
		var p := Vector3(p2.x, 0.0, p2.y)
		var near := false
		for q in out:
			if Game.flat_dist(p, q) < SHAFT_SPACING:
				near = true
				break
		if not near:
			out.append(p)
	return out


func _shaft_spot_ok(p: Vector2, bounds: PackedVector2Array, radius := SHAFT_RADIUS.y) -> bool:
	if not Geometry2D.is_point_in_polygon(p, bounds):
		return false
	if _edge_dist(p, bounds) < radius + 2.0:
		return false
	var p3 := Vector3(p.x, 0.0, p.y)
	# On open floor (not inside a jungle block, rock, wall or tower), so the
	# light pool and the Delta's puddles lie on the deck.
	if not Game.spot_clear(p3, radius):
		return false
	for l in Game.lanes:
		if l.distance_to(p3) < l.width * 0.5 + SHAFT_CLEAR + radius:
			return false
	if river_half > 0.0 and absf(p.x - p.y) * 0.70710678 < river_half + SHAFT_CLEAR + radius:
		return false
	# Keep clear of the fountains and cores.
	for t in Game.TEAMS:
		var side = info.get(t)
		if side is Dictionary:
			for key in ["fountain", "core"]:
				var at = side.get(key)
				if at is Node3D:
					at = (at as Node3D).position
				if at is Vector3 and Game.flat_dist(p3, at) < 14.0:
					return false
	return true


static func _edge_dist(p: Vector2, poly: PackedVector2Array) -> float:
	var best := INF
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best


# --- Ripples --------------------------------------------------------------------

func _build_ripples() -> void:
	var tint: Color = _theme.ripple
	_waters = _water_polygons()
	if tint.a <= 0.0 or _waters.is_empty():
		return
	if map_id == MatchSetup.MAP_DELTA:
		_build_puddles()
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2.ONE
	var mat := _shader_mat(RIPPLE_SHADER, {"tint": tint})
	# Over the river's own transparent surface.
	mat.render_priority = 2
	var mmi := _multimesh(quad, RIPPLE_POOL, mat, true)
	mmi.name = "Ripples"
	_ripples = mmi.multimesh
	_ripple_age.resize(RIPPLE_POOL)
	for i in RIPPLE_POOL:
		_ripple_age[i] = -1.0
		_ripples.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_ripples.visible_instance_count = 0


## Where water ripples may form: Relay Prime's open river (no lane and no
## objective pit, which cover it), or on the Delta, shallow coolant
## puddles beside the feet of some light shafts (coolant drips from above).
func _water_polygons() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if map_id == MatchSetup.MAP_PRIME and river_half > 0.0:
		out = ThreeLaneMap.river_water(river_half * 0.92)
		# The two objective pits are solid floors laid over the river.
		var pits: Dictionary = info.get("pits", {})
		for key in ["salvage", "relay"]:
			if not pits.has(key):
				continue
			var pad := PackedVector2Array()
			for k in 16:
				pad.append(Vector2(pits[key].x, pits[key].z) + Vector2.from_angle(TAU * k / 16.0) * (pits.radius + PIT_LIP))
			var open: Array[PackedVector2Array] = []
			for part in out:
				open.append_array(Geometry2D.clip_polygons(part, pad))
			out = open
	elif map_id == MatchSetup.MAP_DELTA:
		_puddle_spots.clear()
		for spot in _shaft_spots:
			if _puddle_spots.size() >= PUDDLES:
				break
			# Beside the shaft's foot (its bright base would wash it out).
			var c := spot + PUDDLE_OFFSET
			if not _shaft_spot_ok(Vector2(c.x, c.z), Game.map_bounds, PUDDLE_RADIUS.x):
				continue
			_puddle_spots.append(c)
			var poly := PackedVector2Array()
			for k in 20:
				var ang := TAU * k / 20.0
				poly.append(Vector2(c.x, c.z) + Vector2(cos(ang) * PUDDLE_RADIUS.x, sin(ang) * PUDDLE_RADIUS.y))
			out.append(poly)
	return out


## The Delta's coolant puddles: dark, glossy, soft-edged ovals on the deck
## (no rim, so they never read as a zone).
func _build_puddles() -> void:
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2.ONE
	var count := _puddle_spots.size()
	if count == 0:
		return
	var mmi := _multimesh(quad, count, _shader_mat(PUDDLE_SHADER, {"sheen": _theme.shaft}), true)
	mmi.name = "CoolantPuddles"
	for i in count:
		var c := _puddle_spots[i]
		var b := Basis.from_scale(Vector3(PUDDLE_RADIUS.x * 2.2, 1.0, PUDDLE_RADIUS.y * 2.2))
		mmi.multimesh.set_instance_transform(i, Transform3D(b, c + Vector3(0, 0.025, 0)))
		mmi.multimesh.set_instance_custom_data(i, Color(_rng.randf(), 0, 0, 0))


func _spawn_ripple(at: Vector3, size: float, strength: float) -> void:
	if _ripples == null:
		return
	size = _ring_size(Vector2(at.x, at.z), size)
	if size <= 0.0:
		return
	var i := _ripple_next
	_ripple_next = (_ripple_next + 1) % RIPPLE_POOL
	if _ripple_age[i] < 0.0:
		_ripple_live += 1
	_ripple_age[i] = 0.0
	_ripples.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), Vector3(at.x, 0.03, at.z)))
	_ripples.set_instance_custom_data(i, Color(0.0, strength, 0, 0))
	_ripples.visible_instance_count = RIPPLE_POOL


func _update_ripples(delta: float) -> void:
	if _ripples == null:
		return
	_drip_t += delta
	if _drip_t >= DRIP_EVERY:
		_drip_t = 0.0
		var p := _random_water_point(_last_focus)
		if p != Vector3.INF:
			_spawn_ripple(p, _rng.randf_range(1.4, 2.4), _rng.randf_range(0.6, 0.9))
	_scan_t += delta
	if _scan_t >= WAKE_SCAN:
		_wakes(_scan_t)
		_scan_t = 0.0
	if _ripple_live == 0:
		return
	for i in RIPPLE_POOL:
		var age := _ripple_age[i]
		if age < 0.0:
			continue
		age += delta / RIPPLE_LIFE
		if age >= 1.0:
			_ripple_age[i] = -1.0
			_ripple_live -= 1
			_ripples.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		_ripple_age[i] = age
		var cd := _ripples.get_instance_custom_data(i)
		cd.r = age
		_ripples.set_instance_custom_data(i, cd)
	if _ripple_live == 0:
		_ripples.visible_instance_count = 0


## A ring behind each unit the viewer can see that walks through the water.
func _wakes(dt: float) -> void:
	var viewer := Game.viewer_team()
	var seen := {}
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or not u.visible:
			continue
		var pos: Vector3 = u.global_position
		if pos.y > 0.6 or not _on_water(Vector2(pos.x, pos.z)):
			continue
		if not Game.can_see(viewer, u):
			continue
		var id: int = u.get_instance_id()
		seen[id] = true
		var row = _wake_last.get(id)
		if row == null:
			_wake_last[id] = [pos, 0.0]
			continue
		row[1] += dt
		if Game.flat_dist(pos, row[0]) > 0.04 and row[1] >= WAKE_EVERY:
			row[1] = 0.0
			var r: float = u.radius if "radius" in u else 0.5
			_spawn_ripple(pos, clampf(r * 2.6, 1.2, 2.6), 1.0)
		row[0] = pos
	for id in _wake_last.keys():
		if not seen.has(id):
			_wake_last.erase(id)


func _on_water(p: Vector2) -> bool:
	for poly in _waters:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


## How wide a ring at `p` may grow (m), up to `size`: on Relay Prime it stays
## whole on the open river, never spreading over a lane, bank or pit. 0 where
## there is no room for one.
func _ring_size(p: Vector2, size: float) -> float:
	if river_half <= 0.0:
		return size
	size = minf(size, _water_room(p) * 2.0)
	return size if size >= RIPPLE_MIN else 0.0


## Meters from `p` to the nearest edge of the water it is in; 0 off the water.
func _water_room(p: Vector2) -> float:
	for poly in _waters:
		if Geometry2D.is_point_in_polygon(p, poly):
			return _edge_dist(p, poly)
	return 0.0


## A random point on the water near `near` (the camera's focus; anywhere
## when it is Vector3.INF), or Vector3.INF when none is in view.
func _random_water_point(near: Vector3) -> Vector3:
	var first := _rng.randi() % _waters.size()
	if river_half <= 0.0:
		return _random_point_in(_waters[first], near)
	# The river is cut into stretches: take one that is in view.
	for k in _waters.size():
		var p := _random_point_in(_waters[(first + k) % _waters.size()], near)
		if p != Vector3.INF:
			return p
	return Vector3.INF


func _random_point_in(poly: PackedVector2Array, near: Vector3) -> Vector3:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in poly:
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	if near != Vector3.INF:
		lo = Vector2(maxf(lo.x, near.x - DRIP_NEAR), maxf(lo.y, near.z - DRIP_NEAR))
		hi = Vector2(minf(hi.x, near.x + DRIP_NEAR), minf(hi.y, near.z + DRIP_NEAR))
		if lo.x >= hi.x or lo.y >= hi.y:
			return Vector3.INF
	for k in 10:
		var p := Vector2(_rng.randf_range(lo.x, hi.x), _rng.randf_range(lo.y, hi.y))
		if Geometry2D.is_point_in_polygon(p, poly):
			return Vector3(p.x, 0.0, p.y)
	return Vector3.INF


# --- Creatures ------------------------------------------------------------------

func _build_creatures() -> void:
	match String(_theme.creature):
		"ray":
			_build_rays()
			_build_moths()
		"gull":
			_build_gulls()
		"whale":
			_build_whales()


## Void rays: wide, slow, dark mantas gliding in loops through the nebula just
## past the deck's rim, under the deck's level, so they only show past the edge.
func _build_rays() -> void:
	var mesh := _ray_mesh()
	var half := maxf(Game.map_half.x, Game.map_half.y)
	var rows := []
	for i in 4:
		rows.append({"kind": "orbit", "center": Vector3.ZERO, "radius": half * _rng.randf_range(1.05, 1.25),
			"speed": _rng.randf_range(0.025, 0.04) * (1.0 if i % 2 == 0 else -1.0), "phase": TAU * i / 4.0 + _rng.randf() * 0.6,
			"y": _rng.randf_range(-9.0, -6.0), "bob": 0.8, "scale": _rng.randf_range(4.0, 5.5), "seed": _rng.randf()})
	_add_flock(mesh, rows, Color(0.17, 0.14, 0.28), Color(0.7, 0.56, 1.0), 1.1, 0.7, 0.35, 0.0)


## Moths: a few tiny pale wings fluttering inside each light shaft.
func _build_moths() -> void:
	if _shaft_spots.is_empty():
		return
	var mesh := _wing_mesh(0.14, 0.09)
	var rows := []
	for spot in _shaft_spots:
		for k in 3:
			rows.append({"kind": "hover", "center": spot, "radius": _rng.randf_range(0.5, 1.3),
				"speed": _rng.randf_range(0.6, 1.1) * (1.0 if k % 2 == 0 else -1.0), "phase": _rng.randf() * TAU,
				"y": _rng.randf_range(1.6, 3.2), "bob": 0.35, "scale": 1.0, "seed": _rng.randf()})
	_add_flock(mesh, rows, Color(0.5, 0.48, 0.62), Color(0.85, 0.8, 1.0), 1.2, 14.0, 1.6, 0.0)


## Scrap gulls: small dark gliders circling in loose loops over the jungles,
## high above the fight.
func _build_gulls() -> void:
	var mesh := _gull_mesh()
	var centers: Array[Vector3] = []
	for spot in _shaft_spots:
		centers.append(spot)
	if centers.is_empty():
		centers.append(Vector3.ZERO)
	var rows := []
	for g in mini(3, centers.size()):
		var c := centers[g]
		var radius := _rng.randf_range(6.0, 9.0)
		var dir := 1.0 if g % 2 == 0 else -1.0
		for k in 4:
			rows.append({"kind": "orbit", "center": c, "radius": radius + _rng.randf_range(-1.2, 1.2),
				"speed": 0.32 * dir, "phase": k * 0.38 + _rng.randf() * 0.15,
				"y": _rng.randf_range(7.0, 8.5), "bob": 0.4, "scale": 1.0, "seed": _rng.randf()})
	_add_flock(mesh, rows, Color(0.42, 0.4, 0.38), Color(1.0, 0.62, 0.3), 1.1, 5.5, 0.22, 0.0)


## Sky whales: two long silhouettes swimming slowly through the open sky
## below the deck, past its struts and above the cloud sea (SpireLook), with a
## row of faint lights down each flank.
func _build_whales() -> void:
	var mesh := _whale_mesh()
	var rows := []
	var side := Game.map_half.y
	for i in 2:
		var z := (side + _rng.randf_range(17.0, 21.0)) * (1.0 if i == 0 else -1.0)
		rows.append({"kind": "cruise", "z": z, "span": Game.map_half.x + 50.0,
			"speed": _rng.randf_range(2.2, 3.0) * (1.0 if i == 0 else -1.0), "phase": _rng.randf(),
			"y": _rng.randf_range(-15.0, -12.0), "bob": 0.8, "scale": _rng.randf_range(1.5, 1.8), "seed": _rng.randf()})
	_add_flock(mesh, rows, Color(0.15, 0.17, 0.23), Color(0.6, 0.85, 1.0), 1.1, 0.45, 0.0, 0.45)


func _add_flock(mesh: Mesh, rows: Array, body: Color, accent: Color, accent_energy: float,
		flap_rate: float, flap_amp: float, swim: float) -> void:
	var mat := _shader_mat(CREATURE_SHADER, {"body": body, "accent": accent, "accent_energy": accent_energy,
		"flap_rate": flap_rate, "flap_amp": flap_amp, "swim": swim})
	var mmi := _multimesh(mesh, rows.size(), mat, true)
	mmi.name = "Creatures"
	for i in rows.size():
		mmi.multimesh.set_instance_custom_data(i, Color(rows[i].seed, 0, 0, 0))
	_flocks.append({"mm": mmi.multimesh, "rows": rows})
	_update_creatures()


func _update_creatures() -> void:
	for f in _flocks:
		var mm: MultiMesh = f.mm
		var rows: Array = f.rows
		for i in rows.size():
			# A moth never leaves its light shaft, so it waits there while out of view.
			if rows[i].kind == "hover" and _time > 0.0 and Offstage.away(rows[i].center):
				continue
			mm.set_instance_transform(i, _creature_xform(rows[i], _time))


static func _creature_xform(r: Dictionary, t: float) -> Transform3D:
	var pos: Vector3
	var vel: Vector3
	var s: float = r.scale
	match String(r.kind):
		"orbit":
			var a: float = r.phase + t * r.speed
			var rad: float = r.radius * (1.0 + 0.08 * sin(t * 0.21 + r.seed * 9.0))
			pos = r.center + Vector3(cos(a) * rad, r.y + sin(t * 0.5 + r.seed * 7.0) * r.bob, sin(a) * rad)
			vel = Vector3(-sin(a), 0.0, cos(a)) * signf(r.speed)
		"hover":
			var a: float = r.phase + t * r.speed
			var wob := sin(t * 2.3 + r.seed * 11.0) * 0.35
			pos = r.center + Vector3(cos(a) * (r.radius + wob), r.y + sin(t * 1.7 + r.seed * 5.0) * r.bob, sin(a * 1.3) * (r.radius - wob))
			vel = Vector3(-sin(a), 0.2 * cos(t * 1.7), 1.3 * cos(a * 1.3)) * signf(r.speed)
		_:  # "cruise": back and forth along x, wrapping round out of sight.
			var span: float = r.span
			var x := fposmod(r.phase * span * 2.0 + t * r.speed + span, span * 2.0) - span
			pos = Vector3(x, r.y + sin(t * 0.3 + r.seed * 4.0) * r.bob, r.z + sin(t * 0.07 + r.seed * 6.0) * 3.0)
			vel = Vector3(signf(r.speed), 0.0, 0.0)
	var fwd := vel.normalized() if vel.length() > 0.001 else Vector3.FORWARD
	# Nose is -z in the meshes.
	var basis := Basis.looking_at(fwd, Vector3.UP).scaled(Vector3.ONE * s)
	# A gentle bank into turns.
	basis = basis * Basis(Vector3.FORWARD, 0.18 * signf(float(r.get("speed", 0.0))) if r.kind == "orbit" else 0.0)
	return Transform3D(basis, pos)


# --- Meshes ---------------------------------------------------------------------

## Triangles from `tris` (each [a, b, c]) with vertex color r = accent glow.
static func _tri_mesh(tris: Array, glow: Array = []) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tris.size():
		var g: float = glow[i] if i < glow.size() else 0.0
		st.set_color(Color(g, 0, 0))
		for v in tris[i]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## A manta: diamond wings with a raised spine, a thin tail and glowing wing
## tips. 1 unit = about 1 m before the row's scale.
static func _ray_mesh() -> ArrayMesh:
	var nose := Vector3(0, 0.05, -0.8)
	var spine := Vector3(0, 0.14, 0.0)
	var tail := Vector3(0, 0.03, 0.55)
	var lt := Vector3(-1.3, 0, 0.2)
	var rt := Vector3(1.3, 0, 0.2)
	var whip := Vector3(0, 0.02, 2.0)
	var tris := [
		[nose, lt, spine], [nose, spine, rt], [spine, lt, tail], [spine, tail, rt],
		[tail + Vector3(-0.04, 0, 0), whip, tail + Vector3(0.04, 0, 0)],
		# Wing tip accents and a thin glowing leading edge.
		[lt, lt + Vector3(0.35, 0.005, -0.08), lt + Vector3(0.3, 0.005, 0.08)],
		[rt, rt + Vector3(-0.3, 0.005, 0.08), rt + Vector3(-0.35, 0.005, -0.08)],
		[nose, lt, nose + (lt - nose) * 0.5 + Vector3(0.0, 0.01, 0.07)],
		[nose, nose + (rt - nose) * 0.5 + Vector3(0.0, 0.01, 0.07), rt],
	]
	return _tri_mesh(tris, [0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.6, 0.6])


## A small pair of wings (moth): `span` half width, `depth` front to back.
static func _wing_mesh(span: float, depth: float) -> ArrayMesh:
	var c := Vector3.ZERO
	var tris := [
		[c + Vector3(0, 0, -depth), Vector3(-span, 0, -depth * 0.4), Vector3(-span * 0.8, 0, depth)],
		[c + Vector3(0, 0, -depth), Vector3(-span * 0.8, 0, depth), c + Vector3(0, 0, depth)],
		[c + Vector3(0, 0, -depth), c + Vector3(0, 0, depth), Vector3(span * 0.8, 0, depth)],
		[c + Vector3(0, 0, -depth), Vector3(span * 0.8, 0, depth), Vector3(span, 0, -depth * 0.4)],
	]
	return _tri_mesh(tris, [1.0, 1.0, 1.0, 1.0])


## A gull: long bent wings (an M seen from above), a short body, a forked
## tail and a small amber eye light. About 1.2 m across.
static func _gull_mesh() -> ArrayMesh:
	var head := Vector3(0, 0.01, -0.2)
	var back := Vector3(0, 0, 0.12)
	var tris := []
	for side in [-1.0, 1.0]:
		var sh := Vector3(0.08 * side, 0.02, -0.04)
		var el := Vector3(0.3 * side, 0.09, -0.08)
		var tip := Vector3(0.62 * side, 0.03, 0.12)
		var trail := Vector3(0.28 * side, 0.05, 0.08)
		tris.append([head, sh, back])
		tris.append([sh, el, trail])
		tris.append([sh, trail, back])
		tris.append([el, tip, trail])
	tris.append([back, Vector3(-0.08, 0, 0.26), Vector3(0, 0, 0.18)])
	tris.append([back, Vector3(0, 0, 0.18), Vector3(0.08, 0, 0.26)])
	tris.append([head + Vector3(-0.025, 0.012, 0.02), head + Vector3(0, 0.012, -0.02), head + Vector3(0.025, 0.012, 0.02)])
	var glow := []
	glow.resize(tris.size())
	glow.fill(0.0)
	glow[tris.size() - 1] = 1.0
	return _tri_mesh(tris, glow)


## A sky whale: a long tapered body (an eight-sided loft), side fins, a tail
## fluke and a row of faint lights down each flank. About 14 m long.
static func _whale_mesh() -> ArrayMesh:
	var rings := [
		[-7.0, 0.3, 0.25], [-5.5, 1.5, 1.2], [-3.0, 2.0, 1.6], [0.0, 1.8, 1.5],
		[3.0, 1.2, 1.0], [5.0, 0.6, 0.5], [6.5, 0.2, 0.18],
	]  # [z, half width, half height]
	var sides := 8
	var tris := []
	var glow := []
	for k in rings.size() - 1:
		for s in sides:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			var p := []
			for rr in [rings[k], rings[k + 1]]:
				for a in [a0, a1]:
					p.append(Vector3(cos(a) * rr[1], sin(a) * rr[2], rr[0]))
			tris.append([p[0], p[2], p[1]])
			tris.append([p[1], p[2], p[3]])
			glow.append_array([0.0, 0.0])
	# A row of small lights down each flank, just proud of the hull.
	for side in [-1.0, 1.0]:
		for z in [-4.5, -3.0, -1.5, 0.0, 1.5, 3.0]:
			var hw := _whale_half_width(rings, z) + 0.04
			var c := Vector3(hw * side, 0.15, z)
			var d := 0.16
			tris.append([c + Vector3(0, d, 0), c + Vector3(0, 0, d * 1.6), c + Vector3(0, -d, 0)])
			tris.append([c + Vector3(0, -d, 0), c + Vector3(0, 0, -d * 1.6), c + Vector3(0, d, 0)])
			glow.append_array([1.0, 1.0])
	# Side fins.
	tris.append([Vector3(-1.8, -0.2, -2.5), Vector3(-4.2, -0.6, -0.8), Vector3(-1.6, -0.3, -0.6)])
	tris.append([Vector3(1.8, -0.2, -2.5), Vector3(1.6, -0.3, -0.6), Vector3(4.2, -0.6, -0.8)])
	glow.append_array([0.0, 0.0])
	# Tail fluke (flat, swings with `swim`).
	tris.append([Vector3(0, 0, 6.3), Vector3(-2.6, 0, 8.2), Vector3(0, 0, 7.4)])
	tris.append([Vector3(0, 0, 6.3), Vector3(0, 0, 7.4), Vector3(2.6, 0, 8.2)])
	glow.append_array([0.0, 0.0])
	return _tri_mesh(tris, glow)


## The whale body's half width at length `z` (linear between rings).
static func _whale_half_width(rings: Array, z: float) -> float:
	for k in rings.size() - 1:
		var a: Array = rings[k]
		var b: Array = rings[k + 1]
		if z >= a[0] and z <= b[0]:
			return lerpf(a[1], b[1], (z - a[0]) / (b[0] - a[0]))
	return 0.0


# --- Helpers --------------------------------------------------------------------

func _shader_mat(code: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = code
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _multimesh(mesh: Mesh, count: int, mat: Material, custom := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# Instances move about the whole map: never cull the batch by its first AABB.
	mmi.custom_aabb = AABB(Vector3(-400, -40, -400), Vector3(800, 80, 800))
	add_child(mmi)
	return mmi
