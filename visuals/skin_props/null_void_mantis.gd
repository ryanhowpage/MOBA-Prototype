extends RefCounted
## Void Mantis's props (SkinProps): the slit it steps through on its recall, and
## the empty shell it leaves when it dies.

## The slit stands at its left side; open and shut it with "slit"'s scale.x.
## The shell stands where the mantis stood, split down the back: "half_l" and
## "half_r" hinge at the feet, so rotation.z lets them fall (left: negative,
## right: positive).
const PARTS := {"slit": ["slit"], "shell": ["half_l", "half_r"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"slit":
			_slit(r, m)
		"shell":
			_shell(r, m)


static func _slit(r: Node3D, m: ChampionModel) -> void:
	var at := SkinProps._pivot(r, "slit", Vector3(0.5, 1.05, 0))
	var outline := func(wide: float, tall: float) -> Array:
		var pts := []
		for i in 24:
			var a := TAU * i / 24.0
			pts.append([wide * cos(a) * absf(cos(a)), tall * sin(a)])
		return pts
	SkinProps._part(at, SkinProps._slab(outline.call(0.3, 1.0), 1.0, 0.012), SkinProps._glow("B45CFF", 2.2))
	SkinProps._part(at, SkinProps._slab(outline.call(0.25, 0.93), 1.0, 0.02), SkinProps._flat("07040C"))
	SkinProps._part(at, ChampionModel.box(0.16, 0.025, 0.03), m.mat_team, Vector3(0, -1.01, 0))


static func _shell(r: Node3D, m: ChampionModel) -> void:
	var out := SkinProps._paint("2FA878")
	var dark := SkinProps._paint("135B48")
	var hollow := SkinProps._flat("0A1411")
	for s: float in [1.0, -1.0]:
		var at := SkinProps._pivot(r, "half_l" if s > 0.0 else "half_r", Vector3(0.05 * s, 0.03, 0))
		# Each half: [height, half width, half depth] rings from the foot up, open
		# and dark on the inside.
		for part: Array in [[0.18, 0.085, 0.19, 0.12, dark], [0.42, 0.09, 0.27, 0.13, out], [0.72, 0.13, 0.2, 0.15, dark], [1.0, 0.17, 0.25, 0.16, out], [1.27, 0.2, 0.19, 0.17, dark], [1.5, 0.16, 0.15, 0.15, out]]:
			SkinProps._part(at, half(part[1], part[2], part[3], s), part[4], Vector3(0, part[0], 0))
			SkinProps._part(at, ChampionModel.box(0.006, part[2] * 1.7, part[3] * 1.7), hollow, Vector3(0.012 * s, part[0], 0))
		SkinProps._part(at, ChampionModel.box(0.012, 0.5, 0.02), m.mat_team, Vector3(0.172 * s, 1.05, 0.05), Vector3(0, 0, 0))


## Half a rounded shell, bulging to +X (`s` 1) or -X, its cut face at X 0.
static func half(wide: float, tall: float, deep: float, s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const UP := 6
	const ROUND := 8
	var at := func(i: int, j: int) -> Vector3:
		var a := -PI * 0.5 + PI * i / UP
		var b := -PI * 0.5 + PI * j / ROUND
		return Vector3(wide * cos(a) * cos(b) * s, tall * sin(a), deep * cos(a) * sin(b))
	for i in UP:
		for j in ROUND:
			var q := [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]
			for n: int in ([0, 1, 2, 0, 2, 3] if s < 0.0 else [0, 2, 1, 0, 3, 2]):
				st.add_vertex(q[n])
	st.index()
	st.generate_normals()
	return st.commit()
