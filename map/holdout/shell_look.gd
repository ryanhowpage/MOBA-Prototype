class_name ShellLook
extends RefCounted
## The Shell's look: the fossil shell of a dead giant, with growth lines fanned
## over its floor, bone walls between the turns of the road and ribs standing
## round the rim, in drifting teal dust. Presentation only.

const LANE := Color("B3A79A")
const DECK := Color("5A525C")
const SEAM := Color("221C26")
const EDGE := Color("7FB7B0")
const HULL := Color("6A5F5A")
const CAP := Color("C9BBA4")
const GLOW := Color("9FF0E6")
const BONE := Color("8E8073")
const BONE_TOP := Color("CDBFA6")
const WALL_HEIGHT := 2.6

## Growth lines fanned from the middle, and pale bands following the spiral.
const FLOOR := """
vec3 floor_paint(vec2 p, vec2 dx, vec2 dy) {
	float r = length(p);
	float a = atan(p.y, p.x);
	float s = r - a * 1.9098593;
	float n = 48.0;
	float ca = (a / 6.2831853 + 0.5) * n;
	float id = h1(vec2(floor(ca), floor(s / 6.0)));
	float ea = abs(fract(ca + sin(s * 1.05) * 0.18 + 0.5) - 0.5) / n * 6.2831853 * r;
	vec3 col = deck * (0.9 + 0.2 * id);
	vec2 t = vec2(0.0);
	lay(col, t, surf(SURF_ROCK, p, 9.0, 0.3, dx, dy), 0.8, vec3(0.24, 0.3, 0.3), 0.5);
	col = mix(col, pale * 0.55, smoothstep(0.55, 1.0, sin(s * 1.05 + 1.2)) * 0.25);
	return mix(col, seam, aa_soft_line(0.04, 0.16, ea) * 0.6);
}
"""
## The bone walls: ribbed all the way round, with a strip of light at the foot.
const WALL := """
shader_type spatial;
uniform vec3 bone : source_color;
uniform vec3 top : source_color;
uniform vec3 glow : source_color;
uniform float height = 2.6;
varying vec3 wp;
varying vec3 wn;
#AA
#SURF
#COMMON
#WORLD_VERTEX
void fragment() {
	float up = smoothstep(0.55, 0.8, wn.y);
	vec2 uv = mix(vec2(wp.x + wp.z, wp.y), wp.xz, step(0.5, up));
	vec3 col = mix(bone * mix(0.5, 1.12, smoothstep(0.0, height, wp.y)), top, up);
	float rib = abs(fract(atan(wp.z, wp.x) * 14.0) - 0.5) * 2.0;
	col *= mix(0.62, 1.08, smoothstep(0.1, 0.6, rib));
	vec2 t = vec2(0.0);
	lay(col, t, surf(SURF_ROCK, uv, 4.0, 0.31, dFdx(uv), dFdy(uv)), 0.7, vec3(0.16, 0.1, 0.06), 0.5);
	float strip = aa_line(abs(wp.y - 0.5), 0.045) * (1.0 - up);
	ALBEDO = col;
	ROUGHNESS = 0.78;
	METALLIC = 0.05;
	EMISSION = glow * strip * 0.8;
}
"""
## Teal dust drifting in folds, far below.
const SKY := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 wp;
varying vec3 wn;
#COMMON
#WORLD_VERTEX
float fb(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * n2(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.07 + 3.1;
		a *= 0.5;
	}
	return s;
}
void fragment() {
	vec2 q = wp.xz * 0.018;
	float w = fb(q + TIME * 0.02);
	float a = fb(q * 1.6 + vec2(w * 1.9, -w * 1.4));
	float b = fb(q * 3.0 + a * 2.0);
	vec3 col = mix(vec3(0.004, 0.02, 0.028), vec3(0.02, 0.17, 0.18), smoothstep(0.35, 0.75, a));
	col += vec3(0.25, 0.42, 0.36) * pow(smoothstep(0.45, 0.85, b * 0.6 + a * 0.5), 2.0) * 0.5;
	col += vec3(0.2, 0.05, 0.12) * smoothstep(0.5, 0.8, w) * 0.35;
	ALBEDO = mix(col, vec3(0.006, 0.01, 0.02), smoothstep(150.0, 420.0, length(wp.xz)));
}
"""


static func wall_material() -> ShaderMaterial:
	return HoldoutLook.mat(WALL, {"bone": BONE, "top": BONE_TOP, "glow": GLOW, "height": WALL_HEIGHT})


static func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	HoldoutLook.light(parent, Color("04100F"), Color(0.66, 0.66, 0.76), Color(1.0, 0.95, 0.88))
	var sky := PlaneMesh.new()
	sky.size = Vector2(1400, 1400)
	HoldoutLook.add(root, sky, HoldoutLook.mat(SKY)).position.y = -30.0
	HoldoutLook.floor_of(root, HoldoutMap.polys(layout.deck), HoldoutLook.mat(HoldoutLook.GROUND, {"deck": DECK, "seam": SEAM, "pale": CAP}, FLOOR))
	var lane := HoldoutLook.mat(HoldoutLook.ROAD, {"lane": LANE, "seam": SEAM, "edge_col": EDGE, "lane_w": layout.lane_w})
	for l in layout.lanes:
		HoldoutLook.add(root, HoldoutLook.road(HoldoutMap.poly(l).slice(1), layout.lane_w), lane).position.y = 0.012
	for p in layout.pads:
		HoldoutLook.pad(root, Vector2(p[0], p[1]), Vector2(p[2], p[3]), DECK, EDGE, true)
	for p in layout.reactors:
		HoldoutLook.pad(root, HoldoutMap.v2(p), Vector2.ZERO, LANE.darkened(0.25), EDGE, false)
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in HoldoutMap.polys(layout.edges):
		var out := HoldoutLook.outward(ring)
		HoldoutLook.hull(solid, ring, out, HULL, CAP, GLOW)
		HoldoutLook.along_edge(ring, out, 3.0, _rib.bind(solid))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Chips of shell round the Core.
	for i in 40:
		var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * rng.randf_range(4.5, 9.0)
		PrimeLook._boulder(solid, at + Vector3(0, -0.02, 0), rng.randf_range(0.1, 0.2), rng, CAP, 1)
	HoldoutLook.add(root, PrimeLook._solid_mesh(solid), HoldoutLook.mat(HoldoutLook.SOLID), true)
	var wall := wall_material()
	for mesh in MapSculpt.block_meshes(HoldoutMap.polys(layout.blocks), WALL_HEIGHT, 0.34)[0]:
		HoldoutLook.add(root, mesh, wall, true)


## One rib of the shell on the rim, leaning out, and its root down the hull.
static func _rib(at: Vector2, along: Vector2, out: Vector2, st: SurfaceTool) -> void:
	var b := Basis(Vector3.UP, -along.angle())
	var lean := 0.35 if b.z.dot(Vector3(out.x, 0, out.y)) > 0 else -0.35
	var t := Transform3D(Basis(b.x.normalized(), lean) * b, Vector3(at.x + out.x * 0.1, 0, at.y + out.y * 0.1))
	PrimeLook._box(st, t, Vector3(0, 0.35, 0), Vector3(0.75, 2.3, 0.7), CAP)
	PrimeLook._box(st, t, Vector3(0, 1.75, 0), Vector3(0.5, 0.7, 0.45), CAP.lightened(0.15))
	PrimeLook._box(st, Transform3D(b, Vector3(at.x + out.x * 0.35, 0, at.y + out.y * 0.35)), Vector3(0, -2.0, 0), Vector3(1.0, 3.0, 0.9), CAP.darkened(0.2))
