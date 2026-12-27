extends RefCounted
## Coral Reef's tide (SkinProps): a pool of clear water round her feet, 2 m
## wide, with sand, shells and two starfish under it. "foam" is the line of
## foam at its edge, lit with the team's color: scale it in x and z to run the
## tide in and out (0.3 small, 1 full), and the whole prop with it to bring the
## pool in. The water sinks away with position.y.

const PARTS := {"tide": ["foam"]}
const FAR := 1.0


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, _pool(0.97, 0.0, 0.05), SkinProps._paint("DCC598"), Vector3(0, 0.006, 0))
	SkinProps._part(r, _pool(0.74, 1.3, 0.09), SkinProps._paint("C6A878"), Vector3(0, 0.010, 0))
	for i in 2:
		var at := Vector3([0.62, -0.70][i], 0.022, [0.42, 0.16][i])
		var paint := SkinProps._paint(["F08A3C", "C878B8"][i])
		for k in 5:
			var a := TAU * k / 5.0 + i
			SkinProps._part(r, ChampionModel.sphere(1.0, 10), paint, at + Vector3(sin(a), 0, cos(a)) * 0.055, Vector3(0, rad_to_deg(a), 0), Vector3(0.026, 0.017, 0.062))
		SkinProps._part(r, ChampionModel.sphere(0.034, 10), paint, at, Vector3.ZERO, Vector3(1, 0.7, 1))
	for i in 7:
		var a := TAU * SkinProps._dice(i + 3)
		var far := 0.55 + 0.32 * SkinProps._dice(i + 11)
		var size := 0.018 + 0.022 * SkinProps._dice(i + 23)
		SkinProps._part(r, ChampionModel.sphere(1.0, 8), SkinProps._paint(["FFF1E2", "8E8078", "E8A8A0"][i % 3]), Vector3(cos(a) * far, 0.02, sin(a) * far), Vector3(0, 60 * i, 0), Vector3(size * 1.4, size * 0.7, size))
	var water := SkinProps._ghost("3FA8A4", 0.30)
	water.metallic = 0.2
	water.roughness = 0.1
	SkinProps._part(r, _pool(FAR, 2.0, 0.05), water, Vector3(0, 0.055, 0))
	for i in 3:  # rings that run out from her feet
		SkinProps._part(r, _line(0.36 + 0.2 * i, 0.012, 3.0 * i, 0.03), SkinProps._ghost("E8FFF8", 0.5), Vector3(0, 0.060, 0))
	var foam := SkinProps._pivot(r, "foam", Vector3(0, 0.058, 0))
	SkinProps._part(foam, _line(FAR * 0.985, 0.045, 2.0, 0.05), SkinProps._paint("F4FFFB"))
	SkinProps._part(foam, _line(FAR * 0.93, 0.030, 2.0, 0.05), m.mat_team, Vector3(0, 0.004, 0))
	for i in 26:
		var a := TAU * i / 26.0 + 0.1 * SkinProps._dice(i)
		var size := 0.020 + 0.022 * SkinProps._dice(i + 60)
		SkinProps._part(foam, ChampionModel.sphere(size, 8), SkinProps._flat("F4FFFB"), Vector3(cos(a), 0, sin(a)) * _edge(FAR, 2.0, 0.05, a), Vector3.ZERO, Vector3(1, 0.7, 1))


## How far out an uneven round edge lies at angle `a`.
static func _edge(far: float, seed_: float, wave: float, a: float) -> float:
	return far * (1.0 + wave * (0.6 * sin(a * 5.0 + seed_) + 0.4 * sin(a * 8.0 + seed_ * 2.0)))


static func _pool(far: float, seed_: float, wave: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		for v: Vector3 in [Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * _edge(far, seed_, wave, a), Vector3(cos(b), 0, sin(b)) * _edge(far, seed_, wave, b)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


static func _line(far: float, wide: float, seed_: float, wave: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(b), 0, sin(b))
		var ra := _edge(far, seed_, wave, a)
		var rb := _edge(far, seed_, wave, b)
		for v: Vector3 in [p * (ra - wide), p * ra, q * rb, p * (ra - wide), q * rb, q * (rb - wide)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()
