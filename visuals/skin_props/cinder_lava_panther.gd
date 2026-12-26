extends RefCounted
## What the Lava Panther brings out for her recall (SkinProps).
## crack: a jagged crack in the floor along X, 1.1 m by 0.35 m. Open it with scale.z.
const PARTS := {"crack": []}

const EDGE := [[-0.55, 0.0], [-0.38, -0.07], [-0.24, -0.04], [-0.1, -0.16], [0.06, -0.1], [0.2, -0.175], [0.34, -0.06], [0.55, 0.01],
	[0.4, 0.05], [0.27, 0.14], [0.12, 0.09], [-0.02, 0.175], [-0.17, 0.08], [-0.33, 0.12], [-0.42, 0.04]]


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	# Three layers, one inside the other: glass, molten rock, white heat.
	for row: Array in [[1.0, "1A1220", 0.012], [0.86, "FF6A14", 0.018], [0.5, "FFE08A", 0.024]]:
		var mat := SkinProps._paint(row[1]) if row[0] == 1.0 else SkinProps._glow(row[1], 1.6)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var flat := SkinProps._part(r, _patch(row[0]), mat, Vector3(0, row[2], 0))
		flat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Splinters of black glass pushed up along the edge.
	for i in EDGE.size():
		var tall := 0.07 + 0.07 * SkinProps._dice(i)
		var out := Vector3(EDGE[i][0], 0, EDGE[i][1])
		SkinProps._part(r, SkinProps._gem(1.0, 4), SkinProps._paint("2A2230", true), out * 1.04 + Vector3(0, tall * 0.4, 0),
			Vector3(EDGE[i][1] * 120.0, i * 47.0, -EDGE[i][0] * 30.0), Vector3(0.035, tall, 0.025))


## A star-shaped patch on the floor: the edge, pulled in to `k`.
static func _patch(k: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# Fans from the long middle line, so the narrow ends stay narrow.
	for i in EDGE.size():
		var a: Array = EDGE[i]
		var b: Array = EDGE[(i + 1) % EDGE.size()]
		var mid := Vector3((a[0] + b[0]) * 0.5 * k, 0, 0)
		var pa := Vector3(a[0] * k, 0, a[1] * k)
		var pb := Vector3(b[0] * k, 0, b[1] * k)
		for v in [mid, pa, pb, mid, pb, Vector3(b[0] * k, 0, 0), mid, Vector3(a[0] * k, 0, 0), pa]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()
