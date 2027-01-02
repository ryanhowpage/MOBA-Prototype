class_name HoldoutLook
extends RefCounted
## What every Holdout map is drawn with: the deck, the road ribbons, the
## landing pads, the hull under the edge and solid blocks. Each map's own look
## (map/holdout/<id>_look.gd) brings its colors, the paint of its floor and
## what stands along its edge. Presentation only.

const COMMON := """
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
float h1(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}
"""
const WORLD_VERTEX := """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
"""
## Solid parts painted by vertex color; alpha under 1 glows by that much.
const SOLID := """
shader_type spatial;
varying vec3 wp;
varying vec3 wn;
#SURF
#COMMON
#WORLD_VERTEX
void fragment() {
	vec3 paint = pow(max(COLOR.rgb, vec3(0.00001)), vec3(2.2));
	float up = step(0.6, abs(wn.y));
	vec2 uv = mix(vec2(wp.x + wp.z, wp.y), wp.xz, up);
	vec3 col = paint * (0.82 + 0.32 * texture(grain, uv * 0.23).r);
	vec2 t = vec2(0.0);
	float shine = COLOR.a > 0.99 ? 0.0 : COLOR.a;
	lay(col, t, surf(SURF_PLATE, uv, 3.5, 0.17, dFdx(uv), dFdy(uv)), 1.0 - shine, vec3(0.2, 0.15, 0.08), 0.4);
	ALBEDO = col;
	ROUGHNESS = 0.75;
	METALLIC = 0.15;
	EMISSION = paint * shine * 2.2;
}
"""
## The floor. A map's look adds `vec3 floor_paint(vec2 p, vec2 dx, vec2 dy)`.
const GROUND := """
shader_type spatial;
uniform vec3 deck : source_color;
uniform vec3 seam : source_color;
uniform vec3 pale : source_color;
varying vec3 wp;
varying vec3 wn;
#AA
#SURF
#COMMON
#WORLD_VERTEX
#FLOOR
void fragment() {
	vec2 p = wp.xz;
	ALBEDO = floor_paint(p, dFdx(p), dFdy(p)) * (0.9 + 0.2 * texture(grain, p * 0.03).r);
	ROUGHNESS = 0.85;
	METALLIC = 0.05;
}
"""
## The road: UV.x runs along it in meters, UV.y across it.
const ROAD := """
shader_type spatial;
uniform vec3 lane : source_color;
uniform vec3 seam : source_color;
uniform vec3 edge_col : source_color;
uniform float lane_w = 8.0;
// Length of one row of plates, and how far it bends back toward the edges.
uniform float cell = 1.9;
uniform float bow = 0.35;
// Plates side by side across the road.
uniform float rows = 1.0;
varying vec3 wp;
varying vec3 wn;
#AA
#SURF
#COMMON
#WORLD_VERTEX
void fragment() {
	vec2 q = vec2(UV.x, (UV.y - 0.5) * lane_w);
	vec2 t = vec2(0.0);
	float u = q.x - abs(q.y) * bow;
	float wide = lane_w / rows;
	float id = fract(h1(vec2(floor(u / cell), 3.0)) + floor((q.y + lane_w * 0.5) / wide) * 0.37 * step(1.5, rows));
	vec3 col = lane * (0.88 + 0.18 * id);
	lay(col, t, surf_along(SURF_ROAD, q, 5.5, id, dFdx(q), dFdy(q)), 1.0, vec3(0.24, 0.2, 0.16), 0.5);
	col = mix(col, seam, aa_soft_line(0.03, 0.12, abs(fract(u / cell + 0.5) - 0.5) * cell) * 0.55);
	col = mix(col, seam, aa_soft_line(0.02, 0.05, abs(fract((q.y + lane_w * 0.5) / wide + 0.5) - 0.5) * wide) * 0.55 * step(1.5, rows));
	float ed = aa_line(abs(abs(q.y) - lane_w * 0.5 + 0.16), 0.13);
	// The line across its end, where it meets the Core's floor.
	ed = max(ed, aa_line(abs(q.x - 0.16), 0.13));
	ALBEDO = mix(col, edge_col, ed);
	ROUGHNESS = 0.85;
	EMISSION = edge_col * ed * 0.12;
}
"""
## A round pad: where enemies land (arrows pointing in) or a Reactor site.
const PAD := """
shader_type spatial;
uniform vec3 deck : source_color;
uniform vec3 edge_col : source_color;
uniform bool landing = true;
varying vec3 wp;
varying vec3 wn;
#AA
#SURF
#COMMON
#WORLD_VERTEX
void fragment() {
	vec2 e = (UV - 0.5) * 12.0;
	float d = length(e);
	if (d > 6.0) discard;
	vec2 t = vec2(0.0);
	vec3 col = deck * 0.8;
	lay(col, t, surf(SURF_BROKEN, wp.xz, 6.0, 0.7, dFdx(wp.xz), dFdy(wp.xz)), 1.0, vec3(0.2, 0.14, 0.1), 0.6);
	float glow = 0.0;
	vec3 lit = vec3(0.72, 0.6, 1.0) * 0.55;
	if (landing) {
		lit = vec3(1.0, 0.8, 0.5) * 0.9;
		col = mix(col, mix(vec3(0.02), edge_col, step(0.5, fract((e.x + e.y) * 0.55))), aa_line(abs(d - 5.5), 0.36));
		for (int i = 0; i < 3; i++) {
			float c = e.x - 2.6 + float(i) * 2.3 - abs(e.y) * 0.8;
			glow = max(glow, aa_line(abs(c), 0.2) * (1.0 - step(2.1, abs(e.y))));
		}
	} else {
		col = deck * 1.15 * (0.85 + 0.2 * step(0.5, fract(atan(e.y, e.x) / 6.2831853 * 6.0)));
		glow = aa_line(abs(d - 4.9), 0.14) + aa_line(abs(d - 1.6), 0.1);
	}
	ALBEDO = col;
	ROUGHNESS = 0.8;
	EMISSION = lit * glow;
}
"""
## A solid block: plates, a painted line under its top and a strip of light at
## its foot; `ribs` above 0 makes it a container, ribbed every so many meters
## along `turn` and without the strip.
const BLOCK := """
shader_type spatial;
uniform vec3 side : source_color;
uniform vec3 top : source_color;
uniform vec3 trim : source_color;
uniform vec3 glow : source_color;
uniform float height = 2.5;
uniform float ribs = 0.0;
uniform float turn = 0.0;
varying vec3 wp;
varying vec3 wn;
#AA
#SURF
#COMMON
#WORLD_VERTEX
void fragment() {
	float up = smoothstep(0.55, 0.8, wn.y);
	vec2 uv = mix(vec2(wp.x + wp.z, wp.y), wp.xz, step(0.5, up));
	vec3 col = mix(side * mix(0.5, 1.12, smoothstep(0.0, height, wp.y)), top, up);
	if (ribs > 0.0) {
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * wp.xz;
		float al = abs(wn.y) > 0.5 || abs(dot(wn.xz, vec2(sin(turn), cos(turn)))) > 0.5 ? q.x : q.y;
		col *= mix(0.68, 1.06, aa_smooth(0.25, 0.5, abs(fract(al / ribs) - 0.5) * 2.0));
	}
	vec2 t = vec2(0.0);
	lay(col, t, surf(SURF_PLATE, uv, 4.0, 0.31, dFdx(uv), dFdy(uv)), 0.85, vec3(0.16, 0.1, 0.06), 0.5);
	col = mix(col, trim, aa_line(abs(wp.y - height + 0.26), 0.09) * (1.0 - up) * 0.9);
	float strip = ribs > 0.0 ? 0.0 : aa_line(abs(wp.y - 0.5), 0.045) * (1.0 - up);
	ALBEDO = col;
	ROUGHNESS = 0.78;
	METALLIC = 0.05;
	EMISSION = glow * strip * 0.8;
}
"""
## The hull seen past the deck's edge: [meters out, height] down the side.
const HULL_PROFILE := [[0.0, 0.0], [0.3, -0.35], [0.3, -1.1], [-0.2, -1.2], [-0.2, -1.45], [0.2, -1.55]]

static var _shaders := {}


## A material for one of the codes above (`extra` fills #FLOOR).
static func mat(code: String, params := {}, extra := "") -> ShaderMaterial:
	var key := hash([code, extra])
	if not _shaders.has(key):
		var s := Shader.new()
		s.code = ShaderAA.code(code.replace("#FLOOR", extra)).replace("#SURF", MapPaint.GLSL) \
			.replace("#COMMON", COMMON).replace("#WORLD_VERTEX", WORLD_VERTEX)
		_shaders[key] = s
	var m := ShaderMaterial.new()
	m.shader = _shaders[key]
	m.set_shader_parameter("grain", preload("res://art/map/grain.png"))
	MapPaint.dress(m)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func add(root: Node, mesh: Mesh, m: Material, shadow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


## The sky's color, the light between shadows and the key light.
static func light(parent: Node3D, sky: Color, ambient: Color, key: Color) -> void:
	for n in parent.get_children():
		if n is WorldEnvironment and n.environment != null:
			n.environment.background_color = sky
			n.environment.ambient_light_color = ambient
		elif n is DirectionalLight3D and n.name != &"FillLight":
			n.light_color = key


## The floor of every deck piece.
static func floor_of(root: Node3D, decks: Array[PackedVector2Array], m: Material) -> void:
	for deck in decks:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var tri := Geometry2D.triangulate_polygon(deck)
		for i in range(0, tri.size(), 3):
			var a := deck[tri[i]]
			var b := deck[tri[i + 1]]
			var c := deck[tri[i + 2]]
			if (b - a).cross(c - a) < 0:
				var x := b
				b = c
				c = x
			for p in [a, b, c]:
				st.add_vertex(Vector3(p.x, 0, p.y))
		add(root, st.commit(), m).position.y = -0.01


## `pts` with its corners rounded off, for a road drawn along a few points.
static func rounded(pts: PackedVector2Array, most := 5.0) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size() - 1):
		var a := pts[i - 1] - pts[i]
		var b := pts[i + 1] - pts[i]
		var cut := minf(most, minf(a.length(), b.length()) * 0.48)
		var s := pts[i] + a.normalized() * cut
		var e := pts[i] + b.normalized() * cut
		for k in 9:
			var u := k / 8.0
			out.append(s.lerp(pts[i], u).lerp(pts[i].lerp(e, u), u))
	out.append(pts[-1])
	return out


## One solid block standing on the floor. `paint`: BLOCK's own numbers.
static func block(root: Node3D, shape: PackedVector2Array, height: float, paint: Dictionary) -> void:
	var longest := Vector2.ZERO
	for i in shape.size():
		var d := shape[(i + 1) % shape.size()] - shape[i]
		if d.length() > longest.length():
			longest = d
	var params := paint.duplicate()
	params.merge({"height": height, "turn": -longest.angle()})
	var m := mat(BLOCK, params)
	var one: Array[PackedVector2Array] = [shape]
	for mesh in MapSculpt.block_meshes(one, height, 0.34)[0]:
		add(root, mesh, m, true)


## A road `w` wide along `pts` (from the Core out).
static func road(pts: PackedVector2Array, w: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var n := pts.size()
	for i in n:
		if i > 0:
			along += pts[i].distance_to(pts[i - 1])
		var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var o := Vector2(-d.y, d.x) * w * 0.5
		for k in 2:
			var q := pts[i] + o * (1 if k else -1)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(along, k))
			st.add_vertex(Vector3(q.x, 0, q.y))
	for i in n - 1:
		for x in [0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + x)
	return st.commit()


## A pad at `at`; its arrows point toward `to` (`landing`), or a Reactor site.
static func pad(root: Node3D, at: Vector2, to: Vector2, deck: Color, edge: Color, landing: bool) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(12, 12) if landing else Vector2(11, 11)
	var m := add(root, q, mat(PAD, {"deck": deck, "edge_col": edge, "landing": landing}))
	m.position = Vector3(at.x, 0.02, at.y)
	m.rotation.y = -(at - to).angle()


## Which way is out at each corner of `ring` (`hole`: the deck lies outside it).
static func outward(ring: PackedVector2Array, hole := false) -> PackedVector2Array:
	var n := ring.size()
	var s := (-1.0 if LaneWalls.signed_area(ring) > 0.0 else 1.0) * (-1.0 if hole else 1.0)
	var out := PackedVector2Array()
	for i in n:
		var d := (ring[(i + 1) % n] - ring[(i - 1 + n) % n]).normalized()
		out.append(Vector2(-d.y, d.x) * s)
	return out


## The hull under the edge of `ring`: a lit band, then down into the dark.
static func hull(st: SurfaceTool, ring: PackedVector2Array, out: PackedVector2Array, paint: Color, cap: Color, glow: Color, deep := 1.0) -> void:
	var profile := HULL_PROFILE + [[0.1, -2.8 * deep], [-1.6, -4.8 * deep], [-3.4, -7.5 * deep]]
	var tones := [cap, paint.lightened(0.1), paint, Color(glow, 0.5), paint, paint.darkened(0.2), paint.darkened(0.3), paint.darkened(0.55)]
	var n := ring.size()
	for i in n:
		var j := (i + 1) % n
		var mid := out[i] + out[j]
		for k in tones.size():
			var c: Color = tones[k]
			if c.a > 0.99:
				c.a = 0.0
			PrimeLook._quad(st, _rim(ring, out, i, profile[k]), _rim(ring, out, j, profile[k]),
				_rim(ring, out, j, profile[k + 1]), _rim(ring, out, i, profile[k + 1]), c, Vector3(mid.x, 0.4, mid.y))


static func _rim(ring: PackedVector2Array, out: PackedVector2Array, i: int, p: Array) -> Vector3:
	var e := ring[i] + out[i] * float(p[0])
	return Vector3(e.x, p[1], e.y)


## Calls `put` (position, direction along the edge, direction out) every `gap`
## meters round `ring`.
static func along_edge(ring: PackedVector2Array, out: PackedVector2Array, gap: float, put: Callable) -> void:
	var along := 0.0
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var ln := a.distance_to(b)
		while along < ln:
			put.call(a + (b - a) / ln * along, (b - a) / ln, out[i])
			along += gap
		along -= ln
