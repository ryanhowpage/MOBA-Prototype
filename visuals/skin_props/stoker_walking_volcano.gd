extends RefCounted
## What Walking Volcano becomes to go home (SkinProps): the island he was.

## Stands round him with the ground at y 0, its middle at the feet's place: a
## low round island 1.8 m wide, two palms and a lit shore. "water" is the ring of
## sea round it and stays level: scale it in x and z to spread or close the sea,
## and move the root down in y to sink the island. At the end only the water is left.
const PARTS := {"island": ["water"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id != "island":
		return
	var stone := [SkinProps._paint("6E6862"), SkinProps._paint("857E77"), SkinProps._paint("57514D")]
	SkinProps._part(r, ChampionModel.cyl(0.8, 0.9, 0.05, 28), SkinProps._paint("D9C08A"), Vector3(0, 0.02, 0))
	SkinProps._part(r, ChampionModel.cyl(0.6, 0.78, 0.05, 22), SkinProps._paint("8E8F4A"), Vector3(0, 0.062, 0))
	SkinProps._part(r, ChampionModel.torus(0.865, 0.9, 40), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	# Broken columns round the edge, as on any shore he has stood on.
	for i in 14:
		var a := TAU * (i + 0.3) / 14.0
		var tall := 0.08 + 0.13 * SkinProps._dice(i)
		if i % 5 == 4:
			continue
		SkinProps._part(r, ChampionModel.cyl(0.055, 0.06, tall, 6), stone[i % 3], Vector3(sin(a) * 0.72, 0.04 + tall * 0.5, cos(a) * 0.72))
	for i in 2:
		_palm(r, Vector3([0.52, -0.6][i], 0.06, [-0.36, 0.14][i]), [0.62, 0.48][i], [0.5, 2.7][i])
	var water := SkinProps._pivot(r, "water", Vector3(0, 0.012, 0))
	var sea := SkinProps._ghost("3FA79A", 0.5)
	SkinProps._part(water, _ring(0.86, 1.16), sea, Vector3.ZERO)
	for q in [0.93, 1.02, 1.12]:
		SkinProps._part(water, ChampionModel.torus(q - 0.008, q + 0.008, 44), SkinProps._flat("E4FFF6"), Vector3(0, 0.006, 0), Vector3.ZERO, Vector3(1, 0.25, 1))


static func _palm(at: Node3D, pos: Vector3, tall: float, turn: float) -> void:
	var lean := Vector3(sin(turn), 0, cos(turn))
	var bark := SkinProps._paint("7A6048")
	for i in 5:
		var t := i / 5.0
		var low := pos + Vector3(0, tall * t, 0) + lean * tall * 0.35 * t * t
		SkinProps._part(at, ChampionModel.cyl(0.02, 0.026, tall * 0.22, 7), bark, low + Vector3(0, tall * 0.1, 0) + lean * 0.01, Vector3(rad_to_deg(lean.z), 0, -rad_to_deg(lean.x)) * 0.5 * t)
	var top := pos + Vector3(0, tall, 0) + lean * tall * 0.33
	var leaf := SkinProps._paint("9A9A44")
	for i in 7:
		var a := TAU * i / 7.0
		var out := Node3D.new()
		out.position = top
		out.rotation.y = a
		at.add_child(out)
		SkinProps._part(out, ChampionModel.box(0.07, 0.01, 0.2), leaf, Vector3(0, 0.015, 0.09), Vector3(-8, 0, 0))
		SkinProps._part(out, ChampionModel.box(0.055, 0.01, 0.17), leaf, Vector3(0, -0.02, 0.25), Vector3(32, 0, 0))


## A flat ring on the floor.
static func _ring(inner: float, outer: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := Vector3(sin(TAU * i / 48.0), 0, cos(TAU * i / 48.0))
		var b := Vector3(sin(TAU * (i + 1) / 48.0), 0, cos(TAU * (i + 1) / 48.0))
		for v in [a * inner, b * inner, a * outer, b * inner, b * outer, a * outer]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()
