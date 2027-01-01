class_name MapLook
extends RefCounted
## The Lit Hull map look (graphics overhaul phase 2): one place for the map
## value ladder, the match lighting and grading, the shared triplanar detail
## shader code.
##
## Value ladder, darkest to brightest: space < walls < jungle blocks' tops <
## deck < lanes < Voyagers < team markers < effects. Lanes are warm, light
## plating so the walking paths read first; the deck is a neutral mid gray;
## walls and jungle blocks are dark, cool masses. Team color stays light only
## (edge strips, rings), so nothing here is tinted by team.
##
## Pure presentation: no collision, pathing or vision changes.

## Deck: neutral mid gray, a step below the lanes.
const DECK := Color("525861")
## Rim and lane walls: dark cool hull.
const WALL := Color("2B333F")
const WALL_SEAM := Color("12161C")

## Space behind the deck, ambient and key light, grading.
const SPACE := Color("0D1119")
const AMBIENT := Color(0.62, 0.66, 0.8)
const AMBIENT_ENERGY := 0.7
const KEY_COLOR := Color(1.0, 0.95, 0.88)
const KEY_ENERGY := 1.4
## The key light comes from behind the scene, so every shadow falls toward the
## player, clear of the body that casts it, on the lanes too.
const KEY_ANGLES := Vector3(-52, -142, 0)
## A faint cool fill from the opposite side, so shadowed faces keep their shape.
const FILL_COLOR := Color(0.55, 0.62, 0.9)
const FILL_ENERGY := 0.5
const FILL_ANGLES := Vector3(-38, -20, 0)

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


## Painted ground: large pools of warm and cool color, several lanes wide, that
## give a map's floors and blocks more than one tone. Paste with
## code.replace("#PAINT", MapLook.paint(map)), then multiply the surface color
## by map_paint(world_pos.xz). Team colors stay out of it: no pool is a team's
## blue, red or green. The map's light, worked out ahead of time, comes with it
## (MapLight).
const PAINT_GLSL := """
vec3 map_paint(vec2 p) {
	float broad = sin(p.x * 0.115 + 1.3 * sin(p.y * 0.071)) * sin(p.y * 0.127 + 1.1 * sin(p.x * 0.083) + 1.7);
	float small = sin(p.x * 0.31 + 2.0 * sin(p.y * 0.19)) * sin(p.y * 0.27 + 0.6);
	return mix(COOL, WARM, smoothstep(-0.5, 0.6, broad * 0.7 + small * 0.3)) * LIFT * mix(vec3(1.0), baked_light(p), BAKED);
}
"""
## [cool pool, warm pool, blocks' lift] per map. The lift raises blocks and
## walls out of near-black so their shapes show; the ground isn't lifted.
const PAINT := {
	"prime": [Vector3(0.5, 0.52, 1.0), Vector3(1.42, 1.18, 0.98), Vector3(1.9, 1.6, 2.3)],
	"spire": [Vector3(0.66, 0.66, 0.88), Vector3(1.26, 1.2, 1.1), Vector3(1.3, 1.32, 1.4)],
	"delta": [Vector3(0.7, 0.58, 0.6), Vector3(1.36, 1.1, 0.86), Vector3(1.7, 1.4, 1.25)],
}


## PAINT_GLSL in `map`'s colors, for its ground or (`block`) its blocks and walls.
static func paint(map: String, block := false) -> String:
	var tones: Array = PAINT[map]
	return MapLight.glsl(map) + PAINT_GLSL.replace("COOL", _vec3(tones[0])).replace("WARM", _vec3(tones[1])) \
		.replace("LIFT", _vec3(tones[2] if block else Vector3.ONE)) \
		.replace("BAKED", "0.4" if block else "1.0")


static func _vec3(v: Vector3) -> String:
	return "vec3(%.3f, %.3f, %.3f)" % [v.x, v.y, v.z]


## `code` with the anti-aliasing helpers and the detail functions pasted in
## ("#AA" then "#DETAIL").
static func shader_code(code: String) -> String:
	return ShaderAA.code(code).replace("#DETAIL", DETAIL_GLSL)


## Match grading: AgX tone mapping, ambient occlusion (Settings >
## Post-Processing), a warm key light and a faint cool fill. Glow keeps a higher
## threshold so only self-lit parts (team strips, effects) bloom.
static func apply_environment(env: Environment, sun: DirectionalLight3D) -> void:
	env.background_color = SPACE
	env.ambient_light_color = AMBIENT
	env.ambient_light_energy = AMBIENT_ENERGY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = Display.post_quality != Display.POST_OFF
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
	fill.rotation_degrees = FILL_ANGLES
	fill.light_color = FILL_COLOR
	fill.light_energy = FILL_ENERGY
	fill.shadow_enabled = false
	fill.light_specular = 0.2
	return fill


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
