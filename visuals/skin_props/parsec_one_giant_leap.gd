extends RefCounted
## What One Giant Leap brings out for its recall and death (SkinProps).
## bar: a high jump bar 0.75 m in front of him, 1.5 m high and 1.7 m wide. The bar
## itself hangs on the pivot `pole`, in its middle, so that it can wobble or fall.
## prints: three glowing footprints like small spiral galaxies, each on its own
## pivot on the floor (a, b, c), 0.4, 0.75 and 1.1 m ahead, left foot first.

const PARTS := {"bar": ["pole"], "prints": ["a", "b", "c"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "prints":
		var gold := SkinProps._glow("FFE2A0", 1.8)
		var violet := SkinProps._glow("B9A6FF", 1.8)
		for i in 3:
			var p := SkinProps._pivot(r, "abc"[i], Vector3(0.11 if i % 2 == 0 else -0.11, 0.02, [0.4, 0.75, 1.1][i]))
			SkinProps._part(p, ChampionModel.sphere(0.024, 8), SkinProps._glow("FFFFFF", 2.2), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.4, 1))
			SkinProps._part(p, _arms(0.0), gold)
			SkinProps._part(p, _arms(PI), violet)
		return
	var frame := SkinProps._paint("EDEAF6")
	for s in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.cyl(0.022, 0.026, 1.62, 10), frame, Vector3(0.88 * s, 0.81, 0.75))
		SkinProps._part(r, ChampionModel.box(0.3, 0.035, 0.42), SkinProps._paint("2A2668"), Vector3(0.9 * s, 0.018, 0.75))
		SkinProps._part(r, ChampionModel.box(0.09, 0.02, 0.06), SkinProps._paint("FF9A2E"), Vector3(0.85 * s, 1.478, 0.75))
		SkinProps._part(r, ChampionModel.box(0.05, 0.1, 0.05), m.mat_team, Vector3(0.88 * s, 1.2, 0.75))
	var pole := SkinProps._pivot(r, "pole", Vector3(0, 1.505, 0.75))
	for i in 7:
		SkinProps._part(pole, ChampionModel.cyl(0.018, 0.018, 1.7 / 7.0, 10), m.mat_team if i % 2 else frame, Vector3((i - 3) * 1.7 / 7.0, 0, 0), Vector3(0, 0, 90))


## One flat spiral arm that thins out, long the way he walks.
static func _arms(turn: float) -> ArrayMesh:
	const N := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N + 1:
		var t := i / float(N)
		var way := Vector3(cos(turn + t * 4.4) * 0.72, 0, sin(turn + t * 4.4))
		var wide := lerpf(0.013, 0.002, t)
		for k: float in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.add_vertex(way * (lerpf(0.022, 0.125, t) + wide * k))
	for i in N:
		for v: int in [0, 1, 2, 1, 3, 2, 0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + v)
	return st.commit()
