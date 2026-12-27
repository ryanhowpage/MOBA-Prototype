extends RefCounted
## What Issue Number One steps back into to go home (SkinProps): a comic page.

## Stands upright facing +Z, its foot at y 0, right at the root: 1.6 m high and
## 1.1 m wide, with four empty panels. The last panel (bottom right as you look
## at it) has its middle at x 0.27, y 0.42 and is 0.46 wide and 0.7 high.
## "turn" is the next page, hinged at the left edge (x -0.55): at rest it lies
## open to the left. rotation.y 3.1 turns it over the panels.
const PARTS := {"page": ["turn"]}
## Panels as [x, y, wide, high, paper], from the top left.
const PANELS := [[-0.16, 1.2, 0.68, 0.62, "FCEFD2"], [0.36, 1.2, 0.28, 0.62, "F6D9A8"], [-0.27, 0.42, 0.46, 0.7, "E9CDEB"], [0.27, 0.42, 0.46, 0.7, "FFF8E6"]]


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id != "page":
		return
	var paper := SkinProps._paint("FBF2DC")
	var ink := SkinProps._flat("1D1A1C")
	SkinProps._part(r, ChampionModel.box(1.1, 1.6, 0.02), paper, Vector3(0, 0.8, 0))
	_panels(r, ink, 0.011)
	for s in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(0.014, 1.6, 0.034), m.mat_team, Vector3(0.55 * s, 0.8, 0))
	SkinProps._part(r, ChampionModel.box(1.1, 0.014, 0.034), m.mat_team, Vector3(0, 1.6, 0))
	# Plain ink behind, with one big burst, so it reads from the back too.
	SkinProps._part(r, ChampionModel.box(1.0, 1.5, 0.006), SkinProps._flat("8E35B0"), Vector3(0, 0.8, -0.012))
	SkinProps._part(r, _burst(0.44, 0.27), SkinProps._flat("FFF4D8"), Vector3(0, 0.82, -0.018), Vector3(0, 180, 0))
	SkinProps._part(r, _burst(0.36, 0.21), SkinProps._flat("F8C41C"), Vector3(0, 0.82, -0.022), Vector3(0, 180, 0))
	var turn := SkinProps._pivot(r, "turn", Vector3(-0.55, 0.8, 0.014))
	SkinProps._part(turn, ChampionModel.box(1.06, 1.56, 0.008), paper, Vector3(-0.53, 0, 0))
	for s in [-1.0, 1.0]:
		SkinProps._part(turn, ChampionModel.box(0.94, 1.42, 0.004), ink, Vector3(-0.53, 0, 0.005 * s))
		SkinProps._part(turn, ChampionModel.box(0.91, 1.39, 0.004), SkinProps._flat("F5A95A"), Vector3(-0.53, 0, 0.007 * s))
		SkinProps._part(turn, _burst(0.4, 0.24), SkinProps._flat("FFF4D8"), Vector3(-0.53, 0, 0.011 * s), Vector3(0, 0.0 if s > 0.0 else 180.0, 0))


static func _panels(at: Node3D, ink: Material, z: float) -> void:
	for p in PANELS:
		SkinProps._part(at, ChampionModel.box(p[2] + 0.03, p[3] + 0.03, 0.006), ink, Vector3(p[0], p[1], z))
		SkinProps._part(at, ChampionModel.box(p[2], p[3], 0.006), SkinProps._flat(p[4]), Vector3(p[0], p[1], z + 0.003))


## A flat comic starburst facing +Z.
static func _burst(outer: float, inner: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		var ra := outer if i % 2 == 0 else inner
		var rb := inner if i % 2 == 0 else outer
		for v in [Vector3.ZERO, Vector3(sin(a) * ra, cos(a) * ra, 0), Vector3(sin(b) * rb, cos(b) * rb, 0)]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(v)
	return st.commit()
