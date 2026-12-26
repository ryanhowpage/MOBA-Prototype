extends RefCounted
## What Falling Star brings out (SkinProps). `pod`: the drop pod he closes
## himself into. Each half turns on a hinge at the back (half_l: rotation.y
## positive opens it) and `line` is the cable that comes tight above it.
## `plate`: the one wing plate that is left standing when he burns up.

const PARTS := {"pod": ["half_l", "half_r", "line"], "plate": []}
## Radius of the shell by height.
const SHELL := [[0.06, 0.40], [0.22, 0.53], [0.70, 0.55], [1.20, 0.48], [1.55, 0.32], [1.76, 0.12]]


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "pod":
		_pod(r, m)
	else:
		_plate(r, m)


static func _pod(r: Node3D, m: ChampionModel) -> void:
	var skin := [SkinProps._paint("1E1A1C"), SkinProps._paint("3A302C"), SkinProps._paint("8E7A62"), SkinProps._paint("E2CDA4"), SkinProps._paint("F2DDB0")]
	var steel := SkinProps._paint("7A7C86", true)
	for s: float in [1.0, -1.0]:
		var half := SkinProps._pivot(r, "half_l" if s > 0.0 else "half_r", Vector3(0, 0, -0.5))
		for i in SHELL.size() - 1:
			var a: Array = SHELL[i]
			var b: Array = SHELL[i + 1]
			SkinProps._part(half, _shell(a, b, s), skin[i], Vector3(0, 0, 0.5))
			# The seam down the front and the back, lit in the team's color.
			for z: float in [1.0, -1.0]:
				var low := Vector3(0.015 * s, a[0], a[1] * z)
				var high := Vector3(0.015 * s, b[0], b[1] * z)
				var mid := (low + high) * 0.5 + Vector3(0, 0, 0.5)
				SkinProps._part(half, ChampionModel.box(0.03, low.distance_to(high), 0.03), m.mat_team, mid, Vector3(rad_to_deg(atan2(high.z - low.z, high.y - low.y)), 0, 0))
		SkinProps._part(half, ChampionModel.box(0.2, 0.05, 0.04), m.mat_team, Vector3(0.38 * s, 1.0, 0.86), Vector3(0, 46 * s, 0))
		SkinProps._part(half, ChampionModel.box(0.06, 0.16, 0.05), steel, Vector3(0.03 * s, 0.9, -0.06))
	SkinProps._part(r, ChampionModel.cyl(0.42, 0.3, 0.08, 24), SkinProps._glow("FF9A2E", 1.4), Vector3(0, 0.05, 0))
	var line := SkinProps._pivot(r, "line", Vector3(0, 1.76, 0))
	SkinProps._part(line, ChampionModel.torus(0.05, 0.08, 16), steel, Vector3(0, 0.07, 0), Vector3(90, 0, 0))
	SkinProps._part(line, ChampionModel.cyl(0.018, 0.018, 1.0, 8), SkinProps._paint("C9CDD4", true), Vector3(0, 0.62, 0))


## Half a band of the shell, from the front round one side to the back.
static func _shell(a: Array, b: Array, s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	for inner: float in [0.0, 1.0]:
		for i in n:
			var q := []
			for k in 2:
				var t := PI * (i + k) / n
				for e: Array in [a, b]:
					var rad: float = e[1] - 0.03 * inner
					q.append(Vector3(sin(t) * rad * s, e[0], cos(t) * rad))
			var out := (s > 0.0) != (inner > 0.0)
			for j: int in ([0, 1, 2, 2, 1, 3] if out else [0, 2, 1, 2, 3, 1]):
				var v: Vector3 = q[j]
				st.set_normal(Vector3(v.x, 0.15, v.z).normalized() * (1.0 if inner == 0.0 else -1.0))
				st.add_vertex(v)
	return st.commit()


static func _plate(r: Node3D, m: ChampionModel) -> void:
	var shape := [[-0.05, 0.0], [0.05, 0.0], [0.11, 0.3], [0.1, 0.68], [0.02, 0.9], [-0.06, 0.8], [-0.11, 0.42]]
	SkinProps._part(r, SkinProps._slab(shape, 1.0, 0.035), SkinProps._paint("1B1924"), Vector3(0, -0.02, 0))
	SkinProps._part(r, SkinProps._slab(shape, 1.0, 0.02), SkinProps._glow("FF9A2E", 1.6), Vector3(0.012, -0.012, 0))
	SkinProps._part(r, ChampionModel.box(0.022, 0.62, 0.05), m.mat_team, Vector3(0, 0.42, 0))
	for i in 5:
		var a := TAU * i / 5.0
		SkinProps._part(r, SkinProps._gem(0.05, 5), SkinProps._paint("3A302C"), Vector3(cos(a) * 0.12, 0.02, sin(a) * 0.1), Vector3(20 * i, 50 * i, 0))
