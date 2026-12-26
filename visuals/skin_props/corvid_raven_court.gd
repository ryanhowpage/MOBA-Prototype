extends RefCounted
## Raven Court's flock (SkinProps): the forty ravens she leaves as, and the ring
## of feathers she falls into.

## Three rings of ravens, each turning on its own: the low one is the widest.
const PARTS := {"ravens": ["ring_a", "ring_b", "ring_c"], "feathers": []}

static var _raven_mesh: ArrayMesh


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"ravens":
			_ravens(r, m)
		"feathers":
			_feathers(r)


static func _ravens(r: Node3D, m: ChampionModel) -> void:
	# [name, height, radius, ravens, size]. They fly counterclockwise seen from
	# above, so turn the rings with a positive rotation.y.
	for ring: Array in [["ring_a", 0.55, 0.98, 7, 1.0], ["ring_b", 1.25, 0.82, 6, 0.86], ["ring_c", 1.95, 0.6, 5, 0.72]]:
		var at := SkinProps._pivot(r, ring[0], Vector3(0, ring[1], 0))
		for i in int(ring[3]):
			var a: float = TAU * i / ring[3]
			var high := 0.13 * sin(i * 2.4 + ring[1])
			var b := SkinProps._part(at, raven(), null, Vector3(sin(a) * ring[2], high, cos(a) * ring[2]),
					Vector3(-6.0 + 10.0 * sin(i * 1.7), rad_to_deg(a) + 90.0, -22.0 + 8.0 * sin(i * 2.9)), Vector3.ONE * ring[4])
			if i == 0:  # one of each ring wears a ribbon in her team's light
				SkinProps._part(b, ChampionModel.box(0.01, 0.01, 0.12), m.mat_team, Vector3(0, -0.035, -0.2), Vector3(-14, 0, 0))


## One raven in flight, beak to +Z, 0.5 m from wing tip to wing tip.
static func raven() -> ArrayMesh:
	if _raven_mesh != null:
		return _raven_mesh
	var out := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := ChampionModel.sphere(1.0, 8)
	_put(st, ball, Vector3(0, 0, 0), Vector3.ZERO, Vector3(0.045, 0.045, 0.12))
	_put(st, ball, Vector3(0, 0.025, 0.125), Vector3.ZERO, Vector3(0.036, 0.036, 0.042))
	_put(st, ChampionModel.cyl(0.0, 0.016, 0.07, 5), Vector3(0, 0.02, 0.185), Vector3(90, 0, 0), Vector3.ONE)
	_put(st, SkinProps._slab([[-0.02, 0.0], [0.02, 0.0], [0.055, 0.17], [0.02, 0.2], [-0.02, 0.2], [-0.055, 0.17]], 1.0, 0.012), Vector3(0, 0, -0.09), Vector3(-90, 0, 0), Vector3.ONE)
	for s in [1.0, -1.0]:
		# A swept wing with four fingers at its tip.
		var edge := [[0.0, 0.05], [0.0, -0.06], [0.1, -0.07], [0.19, -0.075], [0.235, -0.05], [0.265, -0.015], [0.28, 0.03], [0.13, 0.085]]
		var mesh := SkinProps._slab(_mirror(edge) if s > 0.0 else edge.map(func(p: Array) -> Array: return [-p[0], p[1]]), 1.0, 0.012)
		_put(st, mesh, Vector3(0.02 * s, 0.015, 0.02), Vector3(90, 0, 24.0 * s), Vector3.ONE)
	st.generate_normals()
	st.commit(out)
	out.surface_set_material(0, SkinProps._paint("262C42"))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [1.0, -1.0]:
		_put(st, ball, Vector3(0.028 * s, 0.036, 0.142), Vector3.ZERO, Vector3.ONE * 0.0085)
	st.commit(out)
	out.surface_set_material(1, SkinProps._glow("DDE8FF", 1.2))
	_raven_mesh = out
	return out


static func _mirror(edge: Array) -> Array:
	var flipped := edge.map(func(p: Array) -> Array: return [-p[0], p[1]])
	flipped.reverse()
	return flipped


static func _put(st: SurfaceTool, mesh: Mesh, pos: Vector3, deg: Vector3, scl: Vector3) -> void:
	if (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as Variant) == null:
		# SurfaceTool drops points without an index next to a mesh that has one.
		var own := SurfaceTool.new()
		own.create_from(mesh, 0)
		own.index()
		mesh = own.commit()
	var turn := Basis.from_euler(deg * PI / 180.0)
	st.append_from(mesh, 0, Transform3D(turn * Basis.from_scale(scl), pos))


## Feathers lying in a loose ring, 0.8 m out, most of them pointing outward.
static func _feathers(r: Node3D) -> void:
	var black := SkinProps._paint("2A3046")
	var blue := SkinProps._paint("39466E")
	var quill := SkinProps._paint("8E98B8")
	for i in 26:
		var a := i * 2.39996
		var far := 0.22 + 0.58 * sqrt(SkinProps._dice(i))
		var size := 0.75 + 0.5 * SkinProps._dice(i + 50)
		var f := feather(r, blue if i % 4 == 0 else black, quill, 0.24 * size)
		f.position = Vector3(sin(a) * far, 0.012 + 0.0025 * (i % 6), cos(a) * far)
		f.rotation = Vector3(0, a + 1.4 * (SkinProps._dice(i + 90) - 0.5), 0)


## A flat feather on the floor, from its root out along +Z.
static func feather(at: Node3D, mat: Material, quill: Material, long: float) -> Node3D:
	var n := Node3D.new()
	at.add_child(n)
	var edge := [[-0.05, 0.12], [0.06, 0.12], [0.19, 0.4], [0.17, 0.74], [0.0, 1.0], [-0.16, 0.78], [-0.17, 0.42]]
	SkinProps._part(n, SkinProps._slab(edge, long, 0.006), mat, Vector3.ZERO, Vector3(90, 0, 0))
	SkinProps._part(n, ChampionModel.box(0.006, 0.006, long * 0.9), quill, Vector3(0, 0.004, long * 0.43))
	return n
