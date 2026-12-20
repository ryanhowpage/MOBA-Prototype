class_name MapLook
extends RefCounted
## The Lit Hull map look (graphics overhaul phase 2): one place for the map
## value ladder, the match lighting and grading, the shared triplanar detail
## shader code and the small prop kit on the jungle block tops.
##
## Value ladder, darkest to brightest: space < walls < jungle blocks' tops <
## deck < lanes < Voyagers < team markers < effects. Lanes are warm, light
## plating so the walking paths read first; the deck is a neutral mid gray;
## walls and jungle blocks are dark, cool masses. Team color stays light only
## (edge strips, rings), so nothing here is tinted by team.
##
## Pure presentation: no collision, pathing or vision changes. Every prop
## sits on a jungle block top, where nothing walks, and casts no shadow.

## Lane plating: warm light steel.
const LANE := Color("918C82")
const LANE_SEAM := Color("5A564F")
## Deck: neutral mid gray, a step below the lanes.
const DECK := Color("525861")
const DECK_SEAM := Color("2A2E35")
## Rim and lane walls: dark cool hull.
const WALL := Color("2B333F")
const WALL_SEAM := Color("12161C")
## Jungle blocks: darkest masses on the deck.
const BLOCK := Color("29323E")
const BLOCK_SEAM := Color("0F1318")
## Block tops are darker than their sides (base + noise, see BLOCK_SHADER).
const BLOCK_TOP_TONE := Vector2(0.8, 0.3)

## Space behind the deck, ambient and key light, grading.
const SPACE := Color("0D1119")
const AMBIENT := Color(0.62, 0.66, 0.8)
const AMBIENT_ENERGY := 0.7
const KEY_COLOR := Color(1.0, 0.95, 0.88)
const KEY_ENERGY := 1.4
## A faint cool fill from the opposite side, so shadowed faces keep their shape.
const FILL_COLOR := Color(0.55, 0.62, 0.9)
const FILL_ENERGY := 0.25

## Triplanar surface detail for the plated hull shaders. Paste with
## code.replace("#DETAIL", MapLook.DETAIL_GLSL) (MapLook.shader does it), after
## the "#AA" helpers. ml_detail(world_pos, world_normal) returns:
##   x: albedo multiplier (brushed streaks and grain, about 0.9 to 1.08)
##   y: wear (0..1, light scratches and chipped edges to brighten toward)
##   z: roughness offset (-0.1..0.1)
## Each axis plane gets its own projection, blended by the normal, so walls,
## block sides and floors all get streaks running along their faces instead of
## smeared stripes. Fine detail fades out where it would alias.
const DETAIL_GLSL := """
float ml_h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float ml_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(ml_h(i), ml_h(i + vec2(1, 0)), f.x), mix(ml_h(i + vec2(0, 1)), ml_h(i + vec2(1, 1)), f.x), f.y);
}
vec3 ml_plane(vec2 p) {
	float fine = aa_detail(p, 14.0);
	float brushed = mix(0.5, ml_n(vec2(p.x * 0.7, p.y * 14.0)), fine);
	float grain = mix(0.5, ml_n(p * 7.0 + 3.1), aa_detail(p, 7.0));
	float scratch = smoothstep(0.86, 0.95, ml_n(vec2(p.x * 0.5 + p.y * 1.7, p.y * 9.0 - p.x * 2.1) + 11.0)) * fine;
	float blotch = ml_n(p * 0.35 + 7.0);
	return vec3(0.9 + 0.12 * brushed + 0.08 * (grain - 0.5) - 0.06 * blotch, scratch, (blotch - 0.5) * 0.2);
}
vec3 ml_detail(vec3 wp, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	return ml_plane(wp.zy) * w.x + ml_plane(wp.xz) * w.y + ml_plane(wp.xy) * w.z;
}
"""


## `code` with the anti-aliasing helpers and the detail functions pasted in
## ("#AA" then "#DETAIL").
static func shader_code(code: String) -> String:
	return ShaderAA.code(code).replace("#DETAIL", DETAIL_GLSL)


## Match grading: AgX tone mapping, ambient occlusion (Settings > Ambient
## Occlusion), a warm key light and a faint cool fill. Glow keeps a higher
## threshold so only self-lit parts (team strips, effects) bloom.
static func apply_environment(env: Environment, sun: DirectionalLight3D) -> void:
	env.background_color = SPACE
	env.ambient_light_color = AMBIENT
	env.ambient_light_energy = AMBIENT_ENERGY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = Display.ambient_occlusion
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.3
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.06
	sun.light_color = KEY_COLOR
	sun.light_energy = KEY_ENERGY


## The cool fill light, opposite the key. Casts no shadows.
static func fill_light() -> DirectionalLight3D:
	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.rotation_degrees = Vector3(-35, 150, 0)
	fill.light_color = FILL_COLOR
	fill.light_energy = FILL_ENERGY
	fill.shadow_enabled = false
	fill.light_specular = 0.2
	return fill


# --- Prop kit ---------------------------------------------------------------

## How far any part of a prop cluster reaches from its center, plus a margin,
## so no prop hangs over a block edge (the vent's coil reaches about 1.3 m).
const PROP_REACH := 1.4

## The props on jungle block tops: small crate stacks, cable coils, vent
## boxes, antenna masts with a blinking tip, and hydroponic planters. One
## MultiMesh per part, seeded so every client builds the same set.
## `tops` are where props may stand: [[polygon (ground plane, x/z), height],
## ...], each block's plateau or, without one, its whole top
## (MapSculpt.block_mesh).
static func block_props(root: Node3D, tops: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var parts := {
		"crate": [], "crate_small": [], "coil": [], "vent": [], "mast": [], "dish": [], "tip": [],
		"planter": [], "leaf": [],
	}
	for top in tops:
		var poly: PackedVector2Array = top[0]
		var h: float = top[1]
		var area := absf(_area(poly))
		if area < 6.0:
			continue
		# About one cluster per 22 square meters of top, at most six.
		var count := clampi(int(area / 22.0), 1, 6)
		var placed: Array[Vector2] = []
		var tries := 0
		while placed.size() < count and tries < count * 25:
			tries += 1
			var p := _random_inside(poly, rng)
			# Every cluster part stays within PROP_REACH of its center.
			if p.x == INF or _edge_dist(poly, p) < PROP_REACH:
				continue
			var crowded := false
			for q in placed:
				if q.distance_to(p) < 2.6:
					crowded = true
					break
			if crowded:
				continue
			placed.append(p)
			_cluster(parts, rng, Vector3(p.x, h, p.y), _edge_dist(poly, p))
	_mm(root, parts["crate"], _box(Vector3(0.7, 0.5, 0.7)), _prop_mat(Color("6B5A3A"), Color.BLACK, 0.0, 1.0))
	_mm(root, parts["crate_small"], _box(Vector3(0.45, 0.35, 0.45)), _prop_mat(Color("3F4A57")))
	_mm(root, parts["vent"], _box(Vector3(1.1, 0.35, 0.8)), _prop_mat(Color("3A424C"), Color("7A5CC2"), 0.08))
	var coil := TorusMesh.new()
	coil.inner_radius = 0.22
	coil.outer_radius = 0.38
	coil.rings = 12
	coil.ring_segments = 10
	_mm(root, parts["coil"], coil, _prop_mat(Color("1E2228")))
	var mast := CylinderMesh.new()
	mast.top_radius = 0.035
	mast.bottom_radius = 0.07
	mast.height = 1.6
	mast.radial_segments = 10
	_mm(root, parts["mast"], mast, _prop_mat(Color("59606A")))
	var dish := CylinderMesh.new()
	dish.top_radius = 0.32
	dish.bottom_radius = 0.06
	dish.height = 0.14
	dish.radial_segments = 16
	_mm(root, parts["dish"], dish, _prop_mat(Color("8A8F96")))
	var tip := SphereMesh.new()
	tip.radius = 0.06
	tip.height = 0.12
	tip.radial_segments = 6
	tip.rings = 3
	var tip_mat := _prop_mat(Color("FFB46B"), Color("FFB46B"), 2.5)
	tip_mat.set_shader_parameter("blink", 1.0)
	_mm(root, parts["tip"], tip, tip_mat)
	_mm(root, parts["planter"], _box(Vector3(1.0, 0.28, 0.45)), _prop_mat(Color("3A3F47")))
	var leaf := CylinderMesh.new()
	leaf.top_radius = 0.0
	leaf.bottom_radius = 0.09
	leaf.height = 0.42
	leaf.radial_segments = 4
	_mm(root, parts["leaf"], leaf, _prop_mat(Color("3E7A4C"), Color("6BE08A"), 0.25))


## One prop cluster at `p` (on the block top), `room` meters from the edge.
static func _cluster(parts: Dictionary, rng: RandomNumberGenerator, p: Vector3, room: float) -> void:
	var yaw := rng.randf() * TAU
	var b := Basis(Vector3.UP, yaw)
	var roll := rng.randf()
	if roll < 0.3:
		# Crate stack: two or three crates, the top one smaller.
		parts["crate"].append(Transform3D(b, p + Vector3(0, 0.25, 0)))
		parts["crate"].append(Transform3D(Basis(Vector3.UP, yaw + 0.3), p + b * Vector3(0.78, 0.25, 0.1)))
		parts["crate_small"].append(Transform3D(Basis(Vector3.UP, yaw + 0.7), p + b * Vector3(0.2, 0.675, 0.05)))
		if room > 1.7:
			parts["coil"].append(Transform3D(b, p + b * Vector3(-0.7, 0.05, 0.5)))
	elif roll < 0.5:
		# Antenna: a mast with a dish part way up and a blinking amber tip.
		parts["mast"].append(Transform3D(b, p + Vector3(0, 0.8, 0)))
		var tilt := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.9)
		parts["dish"].append(Transform3D(tilt, p + Vector3(0, 1.05, 0) + b * Vector3(0, 0, 0.12)))
		parts["tip"].append(Transform3D(Basis(), p + Vector3(0, 1.62, 0)))
		parts["crate_small"].append(Transform3D(b, p + b * Vector3(0.45, 0.175, 0.2)))
	elif roll < 0.72:
		# Vent box with a cable coil beside it.
		parts["vent"].append(Transform3D(b, p + Vector3(0, 0.175, 0)))
		parts["coil"].append(Transform3D(b, p + b * Vector3(0.9, 0.05, 0.2)))
	else:
		# Hydroponic planter: a low trough of pale-green spikes.
		parts["planter"].append(Transform3D(b, p + Vector3(0, 0.14, 0)))
		for i in 7:
			var off := Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.14, 0.14))
			var s := rng.randf_range(0.7, 1.25)
			var lean := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
			parts["leaf"].append(Transform3D(lean.scaled(Vector3(s, s, s)), p + b * off + Vector3(0, 0.28 + 0.21 * s, 0)))


## A box with softly rounded edges (ArtDirection.rounded_box).
static func _box(size: Vector3) -> Mesh:
	return ArtDirection.rounded_box(size, 0.45)


static func _mm(root: Node3D, xforms: Array, mesh: Mesh, mat: Material) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "BlockProps"
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


## Prop material: the terrain prop shader (fog darkening, hazard stripe) with
## an optional slow blink for antenna tips.
static func _prop_mat(albedo: Color, glow := Color.BLACK, energy := 0.0, stripe := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _prop_shader()
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("glow_energy", energy)
	m.set_shader_parameter("stripe", stripe)
	Terrain._register_fog(m)
	return m


static var _prop_shader_cache: Shader = null


static func _prop_shader() -> Shader:
	if _prop_shader_cache == null:
		_prop_shader_cache = Terrain._shader(PROP_SHADER)
	return _prop_shader_cache


## Block-top props: flat color with triplanar wear, an optional hazard
## stripe and glow (blinking when `blink` is 1), and fog darkening.
const PROP_SHADER := """
shader_type spatial;

uniform vec3 albedo : source_color;
uniform vec3 glow : source_color;
uniform float glow_energy = 0.0;
uniform float stripe = 0.0;
uniform float blink = 0.0;
varying vec3 world_pos;
varying vec3 local_pos;
varying vec3 wnormal;
#NOISE
#AA
#DETAIL
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX;
	wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 d = ml_detail(world_pos * 3.0, wnormal);
	vec3 col = albedo * d.x;
	col = mix(col, albedo * 1.6 + vec3(0.04), d.y * 0.5);
	float sd = abs(fract((local_pos.x + local_pos.z) * 4.0 - 0.25) - 0.5);
	float s = stripe * (1.0 - aa_step(0.05, abs(local_pos.y))) * (1.0 - aa_step(0.25, sd));
	col = mix(col, vec3(0.1, 0.09, 0.08), s * 0.8);
	float fog = fog_amount(world_pos.xz);
	ALBEDO = mix(col, fog_col, fog * 0.85);
	ROUGHNESS = 0.65 + d.z;
	METALLIC = 0.35;
	float on = mix(1.0, step(0.55, fract(TIME * 0.6 + hash(floor(world_pos.xz * 3.0)))), blink);
	EMISSION = glow * glow_energy * on * (1.0 - fog * 0.85);
}
"""


static func _area(poly: PackedVector2Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5


static func _edge_dist(poly: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in poly.size():
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return best


## A random point inside `poly`, or (INF, INF) after a few misses.
static func _random_inside(poly: PackedVector2Array, rng: RandomNumberGenerator) -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in poly:
		lo = lo.min(v)
		hi = hi.max(v)
	for i in 12:
		var p := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		if Geometry2D.is_point_in_polygon(p, poly):
			return p
	return Vector2(INF, INF)
