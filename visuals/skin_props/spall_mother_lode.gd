extends RefCounted
## What the Mother Lode is in the end (SkinProps).
## geode: a round gray rock, 0.75 m in radius, standing on the floor. half_l and
## half_r are its halves, each on a pivot on the floor under the middle: shut at
## rotation 0, half_l falls open to his left with a negative Z, half_r with a
## positive one. Inside is purple crystal, some of it in the team's light.
const PARTS := {"geode": ["half_l", "half_r"]}
const R := 0.75


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var rock := SkinProps._paint("9A9696")
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rind := SkinProps._paint("F3E9FF")
	var band := SkinProps._paint("8A3FD0")
	# The hollow behind the crystals, seen from the open side only.
	var hollow := SkinProps._flat("2E1260")
	hollow.cull_mode = BaseMaterial3D.CULL_FRONT
	var gems := [SkinProps._paint("7A2FC0"), SkinProps._paint("A85CEC"), SkinProps._glow("D49AFF", 0.9)]
	for side in [1.0, -1.0]:
		var half := SkinProps._pivot(r, "half_l" if side > 0.0 else "half_r", Vector3.ZERO)
		SkinProps._part(half, _shell(side), rock)
		var mid := Vector3(0, R * 0.96, 0)
		var cup := ChampionModel.sphere(R * 0.8, 20)
		cup.is_hemisphere = true
		cup.height = R * 0.8
		SkinProps._part(half, cup, hollow, mid, Vector3(0, 0, -90.0 * side), Vector3(1, 0.75, 1))
		# The cut face: pale rind, violet band, then the crystals.
		var face := Vector3(0, 0, 90)
		SkinProps._part(half, ChampionModel.torus(R * 0.86, R * 0.97, 30), rind, mid + Vector3(0.02 * side, 0, 0), face, Vector3(1, 0.35, 1))
		SkinProps._part(half, ChampionModel.torus(R * 0.76, R * 0.88, 30), band, mid + Vector3(0.03 * side, 0, 0), face, Vector3(1, 0.35, 1))
		for i in 26:
			var t := sqrt((i + 0.5) / 26.0)
			var a := i * 2.39996
			var at := Vector3(0, cos(a) * t, sin(a) * t) * R * 0.72
			var deep := sqrt(maxf(1.0 - t * t, 0.0)) * R * 0.5
			var size := lerpf(0.13, 0.085, t) * (0.8 + 0.4 * SkinProps._dice(i))
			var mat: Material = m.mat_team if i % 9 == 4 else gems[i % 3]
			SkinProps._part(half, SkinProps._gem(1.0, 6), mat, mid + at + Vector3((deep + 0.06) * side, 0, 0),
				Vector3(at.z * 60.0, 0, 90.0 * side + at.y * 50.0), Vector3(size * 0.55, size * 1.9, size * 0.55))
		# His team on the plain outside too.
		for z in [-1.0, 1.0]:
			SkinProps._part(half, ChampionModel.box(0.03, 0.62, 0.03), m.mat_team, mid + Vector3(0.07 * side, 0, R * 0.985 * z))


## Half of a lumpy ball, the half on `side` of X.
static func _shell(side: float) -> ArrayMesh:
	const N := 12
	const M := 9
	var at := func(i: int, j: int) -> Vector3:
		var around := PI * i / N  # from the front, over his side, to the back
		var up := PI * j / M - PI * 0.5
		var lump := 1.0 + 0.05 * sin(around * 5.0 + up * 3.0 + side) + 0.04 * cos(up * 7.0 + around * 2.0)
		var v := Vector3(sin(around) * cos(up) * side, sin(up), cos(around) * cos(up)) * R * lump
		if i == 0 or i == N:
			v.x = 0.0
		return v + Vector3(0, R * 0.96, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in N:
		for j in M:
			var quad := [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			var order := [0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]
			for k: int in order:
				st.add_vertex(quad[k])
	st.generate_normals()
	return st.commit()
