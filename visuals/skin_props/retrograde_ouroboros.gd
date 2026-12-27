extends RefCounted
## What Ouroboros brings out for its recall (SkinProps): `coil`, the great
## snake lying in a closed circle on the floor, 1.8 m wide, its tail in its
## mouth at the front (+Z). `ring` is the whole snake: turn it on Y, or scale
## it down as it eats itself.

const PARTS := {"coil": ["ring"]}
const R := 0.82


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var bronze := SkinProps._paint("B5803A", true)
	var jade := SkinProps._paint("2E4A44")
	var bone := SkinProps._paint("E8DCC0")
	var ring := SkinProps._pivot(r, "ring", Vector3.ZERO)
	# The body, thin at the tail and thick behind the head, in painted bands.
	SkinProps._part(ring, _body(0), jade, Vector3.ZERO)
	SkinProps._part(ring, _body(1), bronze, Vector3.ZERO)
	for i in 26:
		var t := 0.12 + 0.84 * i / 25.0
		var a := _turn(t)
		SkinProps._part(ring, ChampionModel.prism(0.045, 0.05, 0.016), bone, Vector3(sin(a) * R, _thick(t) * 1.95, cos(a) * R), Vector3(0, rad_to_deg(a), 0))
	# The head, biting: it looks along the circle, toward the tail.
	var b := TAU * 0.955
	var head := SkinProps._pivot(ring, "head", Vector3(sin(b) * R, 0.075, cos(b) * R))
	head.rotation.y = b + PI * 0.5 - 0.12
	SkinProps._part(head, ChampionModel.sphere(1.0, 14), bronze, Vector3(0, 0.02, 0.02), Vector3.ZERO, Vector3(0.095, 0.062, 0.13))
	SkinProps._part(head, ChampionModel.sphere(1.0, 12), bronze, Vector3(0, 0.022, 0.13), Vector3.ZERO, Vector3(0.062, 0.042, 0.10))
	SkinProps._part(head, ChampionModel.sphere(1.0, 12), jade, Vector3(0, -0.035, 0.09), Vector3(8, 0, 0), Vector3(0.060, 0.022, 0.12))
	for q: float in [1.0, -1.0]:
		SkinProps._part(head, ChampionModel.sphere(0.021, 8), m.mat_team, Vector3(0.066 * q, 0.048, 0.075))
		SkinProps._part(head, ChampionModel.prism(0.05, 0.10, 0.03), bone, Vector3(0.05 * q, 0.075, -0.04), Vector3(-65, 0, -14 * q))
		SkinProps._part(head, ChampionModel.cyl(0.0, 0.010, 0.05, 6), bone, Vector3(0.034 * q, -0.018, 0.19), Vector3(180, 0, 0))
	# Its team glows on the floor inside the circle.
	SkinProps._part(ring, ChampionModel.torus(R - 0.13, R - 0.115, 48), m.mat_team, Vector3(0, 0.012, 0))


## Where along the circle the body is at `t` (0 tail, 1 neck).
static func _turn(t: float) -> float:
	return TAU * (0.030 + 0.925 * t)


static func _thick(t: float) -> float:
	return lerpf(0.012, 0.078, minf(1.0, t * 2.0)) * (1.0 - 0.24 * smoothstep(0.86, 1.0, t))


## Every second band of the round body, `which` 0 or 1.
static func _body(which: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 132
	var sides := 10
	var at := func(u: int, v: int) -> Vector3:
		var t := u / float(rows)
		var a := _turn(t)
		var b := TAU * v / sides
		var k := _thick(t) * (1.0 + (0.05 if u % 3 == 1 else 0.0))
		var out := R + cos(b) * k
		return Vector3(sin(a) * out, _thick(t) + sin(b) * k, cos(a) * out)
	for u in rows:
		if (u / 6) % 2 != which:
			continue
		for v in sides:
			for q: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				st.set_smooth_group(0)
				st.add_vertex(at.call(u + q[0], v + q[1]))
	st.index()
	st.generate_normals()
	return st.commit()
