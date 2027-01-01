extends RefCounted
## What Ouroboros brings out for its recall (SkinProps): `coil`, the great
## snake from his back lying in a closed circle on the floor, 1.8 m wide, its
## tail in its mouth at the front (+Z). It is cut from his own mesh, so nothing
## changes when the one takes the other's place. `ring` is the whole snake:
## turn it on Y, or scale it down as it eats itself.

const PARTS := {"coil": ["ring"]}
## How much larger it lies there than it hangs on his back.
const GROWN := 2.0
## Half as thick as its body, so that it lies on the floor and not in it.
const LIFT := 0.10
## Its middle to its spine.
const R := 0.84

static var _cut: ArrayMesh
## The surface of his mesh that each surface of _cut came from.
static var _from: Array[int] = []


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var ring := SkinProps._pivot(r, "ring", Vector3.ZERO)
	# Its team glows on the floor inside the circle.
	SkinProps._part(ring, ChampionModel.torus(R - 0.17, R - 0.155, 48), m.mat_team, Vector3(0, 0.012, 0))
	if m.sculpted == null:
		# Only without his sculpted mesh (comparisons, tests).
		SkinProps._part(ring, ChampionModel.torus(R - 0.1, R + 0.1, 48), SkinProps._paint("C98E40", true), Vector3(0, LIFT, 0))
		return
	if _cut == null:
		_cut_out(m)
	var snake := MeshInstance3D.new()
	snake.name = "Snake"
	snake.mesh = _cut
	for i in _from.size():
		snake.set_surface_override_material(i, m.sculpted.body.get_active_material(_from[i]))
	ring.add_child(snake)


## Takes the great snake, its jaw and the end of its tail out of his mesh and
## lays them flat.
static func _cut_out(m: ChampionModel) -> void:
	var mesh := m.sculpted.body.mesh as ArrayMesh
	var bones: Array = mesh.get_meta("bones")
	var ours := {}
	var back := Transform3D.IDENTITY
	for b in bones.size():
		var on: Node3D = m.sculpted.drivers[b]
		if on == m._halo:
			back = (bones[b].bind as Transform3D).affine_inverse()
		if on == m._halo or m._halo.is_ancestor_of(on):
			ours[b] = true
	var lay := Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * GROWN), Vector3(0, LIFT, 0)) * back
	var turn := lay.basis.orthonormalized()
	_cut = ArrayMesh.new()
	_from = []
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var bone: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var paint = a[Mesh.ARRAY_COLOR]
		var index = a[Mesh.ARRAY_INDEX]
		var per := bone.size() / at.size()
		if index == null:
			index = PackedInt32Array(range(at.size()))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any := false
		for k in range(0, index.size(), 3):
			if not (ours.has(bone[index[k] * per]) and ours.has(bone[index[k + 1] * per]) and ours.has(bone[index[k + 2] * per])):
				continue
			any = true
			for e in 3:
				var v: int = index[k + e]
				if paint != null:
					st.set_color(paint[v])
				st.set_normal(turn * normals[v])
				st.add_vertex(lay * at[v])
		if any:
			st.index()
			st.commit(_cut)
			_from.append(s)
