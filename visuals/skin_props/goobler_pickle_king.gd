extends RefCounted
## What Pickle King brings out for his recall and death (SkinProps):
##   jar    a pickle jar 1 m wide and 1.5 m high that he stands in, brine to the
##          chest. Its pivot "lid" lies on top at 1.5 m; lift or tip it there.
##   crown  his gold crown alone, standing on the floor. Its pivot "roll" is the
##          crown's middle (0.12 m up): turn that to roll it.

const PARTS := {"jar": ["lid"], "crown": ["roll"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"jar":
			SkinProps._part(r, ChampionModel.cyl(0.58, 0.60, 0.05, 32), SkinProps._ghost("DDF6B0", 0.35), Vector3(0, 0.025, 0))
			SkinProps._part(r, ChampionModel.cyl(0.555, 0.555, 1.0, 32), SkinProps._ghost("B9DC3E", 0.20), Vector3(0, 0.55, 0))
			SkinProps._part(r, _tube([[0.60, 0.05], [0.61, 0.3], [0.61, 1.1], [0.585, 1.25], [0.50, 1.36], [0.485, 1.48]]), SkinProps._ghost("E9FFD0", 0.16))
			SkinProps._part(r, ChampionModel.torus(0.545, 0.56, 36), SkinProps._ghost("F4FFC0", 0.7), Vector3(0, 1.05, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			SkinProps._part(r, ChampionModel.torus(0.47, 0.51, 32), SkinProps._ghost("E9FFD0", 0.5), Vector3(0, 1.44, 0))
			SkinProps._part(r, ChampionModel.torus(0.595, 0.625, 36), m.mat_team, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			for i in 5:
				var a := TAU * i / 5.0 + 0.5
				_pickle(r, Vector3(0.42 * cos(a), 0.35 + 0.16 * (i % 4), 0.42 * sin(a)), Vector3(24 * cos(i * 2.0), -rad_to_deg(a), 30 * sin(i * 1.7)), 0.17)
			var lid := SkinProps._pivot(r, "lid", Vector3(0, 1.5, 0))
			SkinProps._part(lid, ChampionModel.cyl(0.50, 0.53, 0.09, 32), SkinProps._paint("E3B04B", true), Vector3(0, 0.035, 0))
			SkinProps._part(lid, ChampionModel.torus(0.515, 0.545, 36), m.mat_team, Vector3(0, -0.005, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			SkinProps._part(lid, ChampionModel.cyl(0.36, 0.36, 0.02, 28), SkinProps._paint("F6E3A8"), Vector3(0, 0.09, 0))
			_pickle(lid, Vector3(0, 0.12, 0), Vector3(0, 30, 90), 0.2)
		"crown":
			var roll := SkinProps._pivot(r, "roll", Vector3(0, 0.12, 0))
			var gold := SkinProps._paint("F2BE3A", true)
			SkinProps._part(roll, _tube([[0.150, -0.09], [0.158, 0.0]]), gold)
			SkinProps._part(roll, ChampionModel.torus(0.145, 0.170, 24), gold, Vector3(0, -0.085, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			SkinProps._part(roll, ChampionModel.torus(0.150, 0.166, 24), m.mat_team, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
			for i in 6:
				var a := TAU * i / 6.0
				SkinProps._part(roll, ChampionModel.prism(0.12, 0.13, 0.018), gold, Vector3(0.155 * sin(a), 0.055, 0.155 * cos(a)), Vector3(0, rad_to_deg(a), 0))
				SkinProps._part(roll, ChampionModel.sphere(0.02, 8), SkinProps._glow("C4DE4A", 1.2), Vector3(0.155 * sin(a), 0.125, 0.155 * cos(a)))
			# A sprig of dill stuck in the band.
			for i in 5:
				SkinProps._part(roll, ChampionModel.box(0.006, 0.07, 0.006), SkinProps._paint("7FA83A"), Vector3(0.165, 0.03 + 0.022 * i, 0.012 * (i % 2)), Vector3(0, 0, -35 + 17 * i))


## An open turned shape: [radius, height] from the bottom up.
static func _tube(profile: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var a := TAU * (i % 32) / 32.0
		return Vector3(profile[j][0] * sin(a), profile[j][1], profile[j][0] * cos(a))
	for i in 32:
		for j in profile.size() - 1:
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j), Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]:
				st.add_vertex(at.call(q.x, q.y))
	st.index()
	st.generate_normals()
	return st.commit()


static func _pickle(at: Node3D, pos: Vector3, deg: Vector3, long: float) -> void:
	var p := SkinProps._pivot(at, "pickle", pos)
	p.rotation_degrees = deg
	SkinProps._part(p, ChampionModel.sphere(1.0, 12), SkinProps._paint("7E9A2E"), Vector3.ZERO, Vector3.ZERO, Vector3(long * 0.27, long * 0.5, long * 0.27))
	for i in 7:
		var a := i * 2.4
		SkinProps._part(p, ChampionModel.sphere(long * 0.05, 6), SkinProps._paint("9CB844"), Vector3(cos(a) * long * 0.24, (i - 3) * long * 0.11, sin(a) * long * 0.24))
