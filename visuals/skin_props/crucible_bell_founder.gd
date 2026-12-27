extends RefCounted
## What the Bell Founder brings out for her recall (SkinProps).
## bell: a great bronze bell on its chain, open below, 1.05 m in radius at the
## lip and 2.2 m high, her team's light round it. clapper: hangs inside, swings.
const PARTS := {"bell": ["clapper"]}

## Radius and height, from the lip up.
const SHAPE := [[1.05, 0.0], [1.04, 0.1], [0.93, 0.32], [0.84, 0.7], [0.79, 1.15], [0.74, 1.55], [0.62, 1.85], [0.38, 2.05], [0.0, 2.1]]


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var bronze := SkinProps._paint("A8702E", true)
	var brass := SkinProps._paint("F0C878", true)
	bronze.cull_mode = BaseMaterial3D.CULL_DISABLED
	SkinProps._part(r, _turned(SHAPE, 36), bronze)
	for row: Array in [[0.02, 1.02, 0.05], [0.62, 0.84, 0.022], [0.74, 0.82, 0.022], [1.5, 0.74, 0.025]]:
		SkinProps._part(r, ChampionModel.torus(row[1], row[1] + row[2], 36), brass, Vector3(0, row[0], 0))
	SkinProps._part(r, ChampionModel.torus(0.92, 1.0, 40), m.mat_team, Vector3(0, 0.27, 0))
	# Windows to the fire, as on the bell she wears.
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var arch := SkinProps._slab([[-0.07, -0.16], [0.07, -0.16], [0.07, 0.06], [0.0, 0.17], [-0.07, 0.06]], 1.0, 0.05)
		SkinProps._part(r, arch, SkinProps._glow("FFA83A", 1.5), Vector3(sin(a) * 0.79, 1.12, cos(a) * 0.79), Vector3(-6, rad_to_deg(a), 0))
	# Its crown, and the end of the chain.
	SkinProps._part(r, ChampionModel.torus(0.08, 0.14, 16), brass, Vector3(0, 2.18, 0), Vector3(90, 0, 0))
	for i in 5:
		SkinProps._part(r, ChampionModel.torus(0.045, 0.075, 10), SkinProps._paint("4A4038", true), Vector3(0, 2.34 + 0.1 * i, 0), Vector3(90, 90 * (i % 2), 0), Vector3(0.8, 1, 1.25))
	var clapper := SkinProps._pivot(r, "clapper", Vector3(0, 1.95, 0))
	SkinProps._part(clapper, ChampionModel.cyl(0.03, 0.04, 1.5, 8), bronze, Vector3(0, -0.75, 0))
	SkinProps._part(clapper, ChampionModel.sphere(0.16, 14), brass, Vector3(0, -1.55, 0))


## A thin wall turned round Y through [radius, height] points.
static func _turned(points: Array, sides: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in points:
		for i in sides + 1:
			var a := TAU * i / sides
			st.add_vertex(Vector3(sin(a) * p[0], p[1], cos(a) * p[0]))
	for j in points.size() - 1:
		for i in sides:
			var a := j * (sides + 1) + i
			var b := a + sides + 1
			for v in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()
