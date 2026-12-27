extends RefCounted
## The Pegasus's fairground roof (SkinProps), brought out for the recall. It
## hangs over the horse with its edge 1.9 m up, one ring of bulbs in the team's
## color. `roof` is all of it that turns: use rotation.y.

const PARTS := {"carousel": ["roof"]}
const EDGE := 0.9
const SIDES := 16


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint("D9A441", true)
	var roof := SkinProps._pivot(r, "roof", Vector3(0, 1.9, 0))
	var cream := SkinProps._paint("F1E4C8")
	var plum := SkinProps._paint("6B4468")
	for mat in [cream, plum]:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in SIDES:
		var cloth := cream if i % 2 == 0 else plum
		_part(roof, _gore(TAU * i / SIDES, TAU * (i + 1) / SIDES), cloth)
	# The board round the edge, a mirror on every second panel.
	_part(roof, ChampionModel.torus(EDGE - 0.02, EDGE + 0.03, 32), gold, Vector3(0, 0.12, 0))
	_part(roof, ChampionModel.torus(EDGE - 0.012, EDGE + 0.018, 32), gold, Vector3(0, 0.0, 0))
	_part(roof, ChampionModel.torus(EDGE - 0.10, EDGE - 0.045, 32), m.mat_team, Vector3(0, 0.0, 0))
	var bulb := SkinProps._glow("FFE3A0", 0.9)
	var lamp := ChampionModel.sphere(0.026, 10)
	for i in SIDES:
		var a := TAU * i / SIDES
		_part(roof, lamp, bulb, Vector3(cos(a) * (EDGE + 0.03), 0.12, sin(a) * (EDGE + 0.03)))
		_part(roof, lamp, m.mat_team, Vector3(cos(a) * (EDGE + 0.022), -0.005, sin(a) * (EDGE + 0.022)))
		_part(roof, ChampionModel.sphere(0.018, 8), gold, Vector3(cos(a + TAU / SIDES * 0.5) * EDGE, -0.085, sin(a + TAU / SIDES * 0.5) * EDGE))
	# The crown on top and the hub below it.
	_part(roof, ChampionModel.cyl(0.03, 0.09, 0.08, 16), gold, Vector3(0, 0.46, 0))
	_part(roof, ChampionModel.sphere(0.05, 14), gold, Vector3(0, 0.53, 0))
	_part(roof, ChampionModel.cyl(0.0, 0.016, 0.09, 8), gold, Vector3(0, 0.60, 0))
	_part(roof, ChampionModel.cyl(0.10, 0.07, 0.06, 16), gold, Vector3(0, 0.36, 0))
	for i in 8:
		var a := TAU * i / 8.0
		var arm := _part(roof, ChampionModel.box(0.016, 0.016, EDGE - 0.1), gold, Vector3(cos(a) * EDGE * 0.5, 0.22, sin(a) * EDGE * 0.5))
		arm.basis = Basis.looking_at(Vector3(cos(a), -0.36, sin(a)))


static func _part(at: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := SkinProps._part(at, mesh, mat, pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## One panel of the roof from the crown to the edge, with its scallop.
static func _gore(a: float, b: float) -> ArrayMesh:
	const N := 6
	var rows: Array[Vector2] = [Vector2(0.05, 0.45), Vector2(0.45, 0.27), Vector2(EDGE, 0.12), Vector2(EDGE, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var u := float(i) / N
		var t := lerpf(a, b, u)
		var p := rows[j] if j < rows.size() else Vector2(EDGE, -0.075 * sin(PI * u))
		return Vector3(cos(t) * p.x, p.y, sin(t) * p.x)
	for i in N:
		for j in rows.size():
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.add_vertex(at.call(i + k.x, j + k.y))
	st.generate_normals()
	return st.commit()
