class_name SightCue
extends RefCounted
## Sight shapes on the ground in the Lit Hull look (wards, the ward preview):
## the terrain-cut outline of what a ward sees, drawn like NpcCue's markers
## instead of a flat band. A soft glow toward the edge, a dashed edge line
## that crawls slowly along the outline, an optional faint fill (the
## preview) and a few motes rising off the edge. Presentation only: the shape
## itself comes from SightBlockers.visibility_polygon, the same one vision
## uses, and is shown only to the team that owns the sight.
##
## Meshes carry UVs the shader reads: x is 0 at the inner side of the edge
## band to 1 on the edge (-1 on the fill), y is the distance along the
## outline in meters (so dashes keep one length on any shape).

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform float fill = 0.0;
uniform float glow_amount = 0.22;
uniform float edge_alpha = 1.0;
uniform float dash = 0.8;
uniform float crawl = 0.35;
void fragment() {
	float alpha;
	if (UV.x < -0.5) {
		alpha = fill;
	} else {
		float r = UV.x;
		float edge = smoothstep(0.7, 0.78, r) * (1.0 - smoothstep(0.96, 1.0, r));
		float d = 0.4 + 0.6 * step(0.35, fract(UV.y / dash - TIME * crawl));
		float glow = r * r * glow_amount;
		alpha = fill + glow + edge * d * edge_alpha;
	}
	ALBEDO = col.rgb;
	// *= keeps the node's own transparency, which RingFade and Tower fade.
	ALPHA *= clamp(alpha, 0.0, 1.0) * col.a;
}
"""

## Width (m) of the band along the edge that carries the glow and the line.
const BAND := 0.55
## Mote size cap (m), as on NpcCue markers.
const MOTE := 0.12

static var _shader: Shader


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	return _shader


## The material for a sight shape in `col`. `fill` is the inside's alpha (0
## for none).
static func material(col: Color, fill := 0.0, glow := 0.22) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("fill", fill)
	m.set_shader_parameter("glow_amount", glow)
	return m


## The mesh for sight polygon `poly` (ground points, star-shaped around `o`),
## in local space around `o`: the edge band, plus the fill when `with_fill`.
static func mesh(poly: PackedVector2Array, o: Vector2, with_fill := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := poly.size()
	if n < 3:
		return st.commit()
	var along := 0.0
	for i in n:
		var a := poly[i] - o
		var b := poly[(i + 1) % n] - o
		var seg := a.distance_to(b)
		# The band's inner side: the edge pulled toward the center by BAND
		# (never past it), so the glow follows the outline.
		var ai := a * maxf(0.0, 1.0 - BAND / maxf(a.length(), 0.001))
		var bi := b * maxf(0.0, 1.0 - BAND / maxf(b.length(), 0.001))
		var q := [[ai, 0.0, along], [a, 1.0, along], [b, 1.0, along + seg], [bi, 0.0, along + seg]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(q[k][1], q[k][2]))
			st.add_vertex(Vector3(q[k][0].x, 0.0, q[k][0].y))
		if with_fill:
			for v in [Vector2.ZERO, ai, bi]:
				st.set_uv(Vector2(-1.0, 0.0))
				st.add_vertex(Vector3(v.x, 0.0, v.y))
		along += seg
	return st.commit()


## Slow motes rising off the outline (local space around `o`), `amount` at a
## time. Returns null on a headless run. Call again with the same node to
## move it to a new outline.
static func edge_motes(parent: Node3D, poly: PackedVector2Array, o: Vector2, col: Color, amount := 8, p: CPUParticles3D = null) -> CPUParticles3D:
	if not Game.presentation or poly.size() < 3:
		return p
	if p == null:
		p = AbilityFx.particles(parent, {"tex": "dot", "col": Color(col.lightened(0.3), 0.8), "amount": amount, "life": 2.2,
			"speed": 0.35, "dir": Vector3.UP, "spread": 8.0, "size": MOTE, "pos": Vector3(0, 0.05, 0)})
		p.name = "EdgeMotes"
	# Points spread evenly along the outline.
	var pts := PackedVector3Array()
	var total := 0.0
	for i in poly.size():
		total += poly[i].distance_to(poly[(i + 1) % poly.size()])
	var step := maxf(total / 48.0, 0.25)
	var left := 0.0
	for i in poly.size():
		var a := poly[i] - o
		var b := poly[(i + 1) % poly.size()] - o
		var seg := a.distance_to(b)
		var t := left
		while t < seg:
			var v := a.lerp(b, t / maxf(seg, 0.001))
			pts.append(Vector3(v.x, 0.0, v.y))
			t += step
		left = t - seg
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = pts
	return p
