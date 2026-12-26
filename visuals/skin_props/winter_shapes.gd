extends RefCounted
## Shapes the Winter skins' props share (SkinProps): rods and bent sheets.


## A round rod from `a` to `b`, `r0` thick at a and `r1` at b.
static func rod(at: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, mat: Material, sides := 6) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = a.distance_to(b)
	c.radial_segments = sides
	c.rings = 1
	var mi := SkinProps._part(at, c, mat, (a + b) * 0.5)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	mi.basis = Basis(side, up, side.cross(up))
	return mi


## A rod through several points, thinning from `r0` to `r1`.
static func line(at: Node3D, pts: Array, r0: float, r1: float, mat: Material, sides := 6) -> void:
	var n := pts.size() - 1
	for i in n:
		rod(at, pts[i], pts[i + 1], lerpf(r0, r1, float(i) / n), lerpf(r0, r1, float(i + 1) / n), mat, sides)


## A thin sheet through place.call(u, v), u and v 0 to 1. Draw it with a
## material that shows both sides.
static func sheet(place: Callable, cols: int, rows: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows + 1:
		for i in cols + 1:
			st.add_vertex(place.call(float(i) / cols, float(j) / rows))
	var w := cols + 1
	for j in rows:
		for i in cols:
			var k := j * w + i
			for q in [k, k + w, k + 1, k + 1, k + w, k + w + 1]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()


## The same paint, seen from both sides and without an outline.
static func thin(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
