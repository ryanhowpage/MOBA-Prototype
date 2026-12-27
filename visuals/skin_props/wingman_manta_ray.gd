extends RefCounted
## What Manta Ray opens for its recall (SkinProps): a round of sea, seen from
## below, that they leap up through. The prop's own origin is the middle of the
## water, so hold it at y 1.9 over their heads and open or close it with
## scale.x and scale.z. `ripple` is the net of light on it: turn it slowly and
## breathe its scale.x and scale.z between 0.94 and 1.06.

const PARTS := {"surface": ["ripple"]}
const WIDE := 0.86


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var sea := SkinProps._paint("6FA89C")
	sea.roughness = 0.25
	sea.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(r, _round(0.0, WIDE, 7, 0.016), sea)
	var deep := SkinProps._paint("467F78")
	deep.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(r, _round(WIDE * 0.8, WIDE + 0.01, 2, 0.02), deep, Vector3(0, 0.004, 0))
	_part(r, ChampionModel.torus(WIDE - 0.005, WIDE + 0.03, 40), m.mat_team)
	# Drops thrown up along the rim.
	var foam := SkinProps._glow("F4F3DC", 0.3)
	for i in 14:
		var a := TAU * (i + 0.6 * SkinProps._dice(i)) / 14.0
		var up := 0.02 + 0.05 * SkinProps._dice(i + 20)
		_part(r, ChampionModel.sphere(0.014 + 0.014 * SkinProps._dice(i + 40), 8), foam, Vector3(cos(a) * WIDE, up, sin(a) * WIDE))
	var net := SkinProps._pivot(r, "ripple", Vector3.ZERO)
	var light := SkinProps._glow("FFF3C9", 0.35)
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 4:
		# Once for each side of the water.
		for y: float in [0.0, 0.026]:
			_part(net, _line(0.17 + 0.17 * i, 0.05 + 0.012 * i, 5 + i, 1.7 * i, 0.012 + 0.002 * i), light, Vector3(0, y, 0))


static func _part(at: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> void:
	SkinProps._part(at, mesh, mat, pos).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _wave(x: float, z: float) -> float:
	return 0.6 * sin(9.0 * x + 2.0 * z) + 0.4 * sin(11.0 * z - 5.0 * x + 1.0)


## A flat ring from `near` to `far`, a little wavy.
static func _round(near: float, far: float, rings: int, high: float) -> ArrayMesh:
	const N := 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings + 1:
		var d := lerpf(near, far, float(j) / rings)
		for i in N + 1:
			var a := TAU * i / N
			var x := cos(a) * d
			var z := sin(a) * d
			st.add_vertex(Vector3(x, high * _wave(x, z), z))
	return _weave(st, rings, N)


## A closed line of light: a circle pulled in and out into cells.
static func _line(d: float, pull: float, cells: int, turn: float, wide: float) -> ArrayMesh:
	const N := 60
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 2:
		for i in N + 1:
			var a := TAU * i / N
			var bent := d + pull * absf(sin(a * cells * 0.5 + turn)) - pull * 0.5 + 0.02 * sin(a * 3.0 + turn)
			var e := bent + (j - 0.5) * 2.0 * wide * (0.7 + 0.5 * sin(a * cells + turn))
			var x := cos(a) * e
			var z := sin(a) * e
			st.add_vertex(Vector3(x, 0.016 * _wave(x, z) - 0.012, z))
	return _weave(st, 1, N)


static func _weave(st: SurfaceTool, rows: int, n: int) -> ArrayMesh:
	for j in rows:
		for i in n:
			var a := j * (n + 1) + i
			var b := a + n + 1
			for k in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()
