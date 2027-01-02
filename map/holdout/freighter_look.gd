class_name FreighterLook
extends RefCounted
## The Freighter's look: a cargo ship under way through violet dust. Steel deck
## plates with tie-down slots, amber paint, containers in dull colors, the
## bridge and the engines at the stern. Presentation only.

const LANE := Color("8F959C")
const DECK := Color("4A4D55")
const SEAM := Color("15171C")
const EDGE := Color("E0A93C")
const HULL := Color("4B4F59")
const CAP := Color("9A9CA2")
const POST := Color("C9A04A")
const GLOW := Color("FFC766")
const ENGINE := Color("9FD0FF")
## How far down the hull goes, as a share of HoldoutLook.hull's own.
const DEEP := 1.7
const BLOCKS := {"hull": [Color("555A66"), Color("858A94"), 2.6, 0.0], "ochre": [Color("9A6A2C"), Color("B98A45"), 2.5, 0.62],
	"plum": [Color("5E4560"), Color("7B5F7C"), 2.5, 0.62], "pale": [Color("8D9196"), Color("B0B3B5"), 2.5, 0.62]}
## The raider ships' dark red paint and lamps.
const RAIDER := Color("4A3036")
const RAIDER_LAMP := Color("FF7A5C")

## Long plates in rows, tie-down slots, and a painted line down both sides.
const FLOOR := """
vec3 floor_paint(vec2 p, vec2 dx, vec2 dy) {
	vec2 sz = vec2(6.0, 3.0);
	vec2 q = vec2(p.x + mod(floor(p.y / sz.y), 2.0) * 3.0, p.y);
	float id = h1(floor(q / sz));
	vec2 e = abs(fract(q / sz + 0.5) - 0.5) * sz;
	vec3 col = deck * (0.86 + 0.26 * id);
	vec2 t = vec2(0.0);
	lay(col, t, surf(SURF_PLATE, p, 6.0, id, dx, dy), 1.0, vec3(0.2, 0.12, 0.06), 0.6);
	float ln = max(aa_soft_line(0.03, 0.07, e.x), aa_soft_line(0.03, 0.07, e.y)) * 0.8;
	vec2 slot = abs(fract(p / 3.0) - 0.5) * 3.0;
	ln = max(ln, (1.0 - aa_step(0.34, slot.x)) * (1.0 - aa_step(0.1, slot.y)) * 0.8);
	float side = aa_line(abs(abs(p.y) - 17.6), 0.14) * step(-52.0, p.x) * (1.0 - step(30.0, p.x));
	return mix(mix(col, pale * 0.8, side), seam, ln);
}
"""
## Star trails and dust rushing past the ship, far below.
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
	vec2 p = wp.xz;
	vec2 q = vec2(p.x * 0.006 + TIME * 0.28, p.y * 0.05);
	vec3 col = mix(vec3(0.006, 0.006, 0.014), vec3(0.09, 0.055, 0.17), smoothstep(0.35, 0.8, fb(q * vec2(1.0, 1.3))));
	col += vec3(0.3, 0.16, 0.24) * pow(smoothstep(0.5, 0.85, fb(q * vec2(1.6, 3.0) + 5.0)), 2.0) * 0.45;
	for (int k = 0; k < 3; k++) {
		float gap = 1.3 + float(k) * 0.9;
		float row = floor(p.y / gap);
		float h = h1(vec2(row, float(k)));
		float len = 26.0 + h * 30.0;
		float x = p.x + TIME * (60.0 + 40.0 * h) + h * 400.0;
		float lit = step(0.72, h1(vec2(floor(x / len), row + 9.0)));
		float u = fract(x / len);
		col += vec3(0.8, 0.84, 1.0) * lit * smoothstep(0.0, 0.7, u) * (1.0 - smoothstep(0.7, 0.72, u))
			* (1.0 - smoothstep(0.03, 0.1, abs(fract(p.y / gap) - 0.5) * gap)) * 0.55;
	}
	ALBEDO = mix(col, vec3(0.006, 0.01, 0.02), smoothstep(150.0, 420.0, length(p))) * 0.62;
}
"""


static func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	HoldoutLook.light(parent, Color("07060D"), Color(0.64, 0.64, 0.8), Color(1.0, 0.94, 0.86))
	var sky := PlaneMesh.new()
	sky.size = Vector2(1400, 1400)
	HoldoutLook.add(root, sky, HoldoutLook.mat(SKY)).position.y = -30.0
	HoldoutLook.floor_of(root, HoldoutMap.polys(layout.deck), HoldoutLook.mat(HoldoutLook.GROUND, {"deck": DECK, "seam": SEAM, "pale": EDGE}, FLOOR))
	var lane := HoldoutLook.mat(HoldoutLook.ROAD, {"lane": LANE, "seam": SEAM, "edge_col": EDGE, "lane_w": layout.lane_w, "cell": 2.8, "bow": 0.0, "rows": 3.0})
	# The bow's road on top: the others join it.
	for i in layout.lanes.size():
		HoldoutLook.add(root, HoldoutLook.road(HoldoutLook.rounded(HoldoutMap.poly(layout.lanes[i])), layout.lane_w), lane).position.y = 0.012 - 0.002 * i
	for p in layout.pads:
		HoldoutLook.pad(root, Vector2(p[0], p[1]), Vector2(p[2], p[3]), DECK, EDGE, true)
	for p in layout.reactors:
		HoldoutLook.pad(root, HoldoutMap.v2(p), Vector2.ZERO, LANE.darkened(0.25), EDGE, false)
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in HoldoutMap.polys(layout.edges):
		var out := HoldoutLook.outward(ring)
		HoldoutLook.hull(solid, ring, out, HULL, CAP, GLOW, DEEP)
		HoldoutLook.along_edge(ring, out, 4.0, _post.bind(solid))
		_rails(solid, ring, out)
	_stern(solid)
	HoldoutLook.add(root, PrimeLook._solid_mesh(solid), HoldoutLook.mat(HoldoutLook.SOLID), true)
	var shapes := HoldoutMap.polys(layout.blocks)
	for i in shapes.size():
		var b: Array = BLOCKS[layout.kinds[i]]
		HoldoutLook.block(root, shapes[i], b[2], {"side": b[0], "top": b[1], "trim": EDGE, "glow": GLOW, "ribs": b[3]})


static func _frame(at: Vector2, along: Vector2, out: Vector2, inside := 0.35) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -along.angle()), Vector3(at.x - out.x * inside, 0, at.y - out.y * inside))


## A railing post with its lamp, and a rib down the hull.
static func _post(at: Vector2, along: Vector2, out: Vector2, st: SurfaceTool) -> void:
	var t := _frame(at, along, out)
	PrimeLook._box(st, t, Vector3(0, 0.45, 0), Vector3(0.4, 0.9, 0.4), POST)
	PrimeLook._box(st, t, Vector3(0, 0.96, 0), Vector3(0.24, 0.14, 0.24), GLOW, 0.8)
	PrimeLook._box(st, _frame(at, along, out, -0.45), Vector3(0, -3.2, 0), Vector3(0.7, 5.2, 0.9), HULL.lightened(0.06))


static func _rails(st: SurfaceTool, ring: PackedVector2Array, out: PackedVector2Array) -> void:
	for i in ring.size():
		var j := (i + 1) % ring.size()
		var a := ring[i] - out[i] * 0.35
		var b := ring[j] - out[j] * 0.35
		var t := _frame((a + b) * 0.5, b - a, Vector2.ZERO)
		for y in [0.22, 0.66]:
			PrimeLook._box(st, t, Vector3(0, y, 0), Vector3(a.distance_to(b) + 0.04, 0.12, 0.16), HULL.lightened(0.2))


## The bridge with its lit windows, and four engines behind it.
static func _stern(st: SurfaceTool) -> void:
	var t := Transform3D.IDENTITY
	PrimeLook._box(st, t, Vector3(-61.5, 2.2, 0), Vector3(5, 5.4, 22), HULL.lightened(0.12))
	PrimeLook._box(st, t, Vector3(-62.5, 5.6, 0), Vector3(4, 1.6, 14), CAP)
	for z in 7:
		PrimeLook._box(st, t, Vector3(-60.4, 5.8, -5.4 + z * 1.8), Vector3(0.2, 0.7, 1.2), GLOW, 0.8)
	var back := Basis(Vector3(0, 0, 1), PI * 0.5)
	for z in [-13.0, -4.5, 4.5, 13.0]:
		PrimeLook._drum(st, Transform3D(back, Vector3(-68, -3.0, z)), 3.2, 10.0, HULL.darkened(0.1))
		PrimeLook._drum(st, Transform3D(back, Vector3(-73.2, -3.0, z)), 2.5, 0.7, Color(ENGINE, 0.9))
		PrimeLook._box(st, t, Vector3(-73.8, -3.0, z), Vector3(0.3, 3.4, 3.4), ENGINE.lightened(0.3), 0.95)


## A raider ship, its nose toward -X at the middle of the model less 6.3 m.
static func raider_ship() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := Transform3D.IDENTITY
	PrimeLook._box(st, t, Vector3(0, -0.6, 0), Vector3(12, 2.6, 7.5), RAIDER)
	PrimeLook._box(st, t, Vector3(3.5, 0.9, 0), Vector3(5, 1.6, 5), RAIDER.lightened(0.08))
	PrimeLook._box(st, t, Vector3(-5.2, 0.2, 0), Vector3(2.2, 1.7, 5.6), RAIDER.darkened(0.45))
	for z in [-1, 1]:
		PrimeLook._box(st, t, Vector3(1.5, -0.9, 5.2 * z), Vector3(8, 0.7, 3.4), RAIDER.lightened(0.14))
		PrimeLook._box(st, t, Vector3(6.3, -0.3, 2.2 * z), Vector3(0.5, 1.0, 1.3), RAIDER_LAMP, 0.9)
		PrimeLook._box(st, t, Vector3(-3.0, 1.0, 2.9 * z), Vector3(3, 0.18, 0.18), RAIDER_LAMP, 0.9)
	return PrimeLook._solid_mesh(st)


## The shutter that closes a hatch, `w` wide: a steel door in an amber frame.
static func shutter(w: float, h: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := Transform3D.IDENTITY
	var slats := 5
	for i in slats:
		PrimeLook._box(st, t, Vector3(0, h * (i + 0.5) / slats, 0), Vector3(0.5, h / slats - 0.08, w), HULL.lightened(0.22 if i % 2 == 0 else 0.12))
	PrimeLook._box(st, t, Vector3(0, h + 0.1, 0), Vector3(0.7, 0.28, w + 0.3), EDGE)
	for k in 5:
		PrimeLook._box(st, t, Vector3(-0.3, h * 0.5, w * (k - 2) / 5.0), Vector3(0.1, 0.5, w * 0.1), EDGE, 0.7)
	return PrimeLook._solid_mesh(st)
