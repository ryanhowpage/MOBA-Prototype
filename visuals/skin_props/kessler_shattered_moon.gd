extends RefCounted
## The Shattered Moon, whole again (SkinProps): six pieces of shell that make a
## ball of 1.05 m radius when every pivot is at rest. Each pivot sits in the
## middle of its piece: p0 front, p1 left, p2 back, p3 right, p4 top, p5 bottom.

const PARTS := {"moon": ["p0", "p1", "p2", "p3", "p4", "p5"]}
const R := 1.05
const SIDES := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0)]
## Craters: which way, and how wide.
const PITS := [[Vector3(-0.5, 0.45, 0.8), 0.27], [Vector3(0.55, -0.2, 0.75), 0.2], [Vector3(0.2, 0.75, 0.6), 0.14], [Vector3(-0.25, -0.5, 0.8), 0.16], [Vector3(0.95, 0.3, -0.1), 0.26], [Vector3(-0.95, -0.1, -0.2), 0.24], [Vector3(0.2, 0.3, -0.95), 0.32], [Vector3(-0.4, -0.45, -0.8), 0.18], [Vector3(-0.2, 0.95, -0.3), 0.24], [Vector3(0.6, 0.6, -0.5), 0.13], [Vector3(-0.75, 0.5, -0.3), 0.12]]


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var crust := SkinProps._paint("FFFFFF")
	crust.vertex_color_use_as_albedo = true
	crust.vertex_color_is_srgb = true
	var cold := SkinProps._glow("5A9CFF", 0.7)
	for i in SIDES.size():
		var mid: Vector3 = _way(SIDES[i])
		var p := SkinProps._pivot(r, "p%d" % i, Vector3(0, R, 0) + mid * R)
		SkinProps._part(p, _shell(i, 1.0, false), crust, -mid * R)
		SkinProps._part(p, _shell(i, 0.93, true), cold, -mid * R)
		if i == 0:
			SkinProps._part(p, _seam(), m.mat_team, -mid * R)


## Where the jagged cracks run: every direction pushed aside a little, the same
## way for both pieces that share an edge.
static func _way(d: Vector3) -> Vector3:
	d = d.normalized()
	var push := Vector3(sin(d.y * 19.0) + sin(d.z * 11.0), sin(d.z * 17.0) + sin(d.x * 13.0), sin(d.x * 15.0) + sin(d.y * 9.0))
	return (d + push * 0.06).normalized()


static func _on(side: int, u: float, v: float) -> Vector3:
	var n: Vector3 = SIDES[side]
	var a := Vector3(0, 0, -n.y) if absf(n.y) > 0.5 else Vector3.UP
	return _way(n + a.cross(n) * tan(u * PI / 4.0) + a * tan(v * PI / 4.0))


static func _shell(side: int, k: float, inside: bool) -> ArrayMesh:
	const N := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in N + 1:
		for i in N + 1:
			# The last row turns in, so that the crust has a thick broken edge.
			var u := clampf((i - 1) / float(N - 2) * 2.0 - 1.0, -1.0, 1.0) * 0.975
			var v := clampf((j - 1) / float(N - 2) * 2.0 - 1.0, -1.0, 1.0) * 0.975
			var d := _on(side, u, v)
			var lip := i == 0 or j == 0 or i == N or j == N
			var h := 1.0
			var tint := Color("DDE0EA").lerp(Color("B4BACC"), clampf(0.5 + sin(d.x * 4.0 + 1.0) * sin(d.y * 5.0) * 0.9, 0.0, 1.0))
			for pit: Array in PITS:
				var x := d.distance_to((pit[0] as Vector3).normalized()) / float(pit[1])
				h += 0.035 * exp(-pow(absf(x - 1.0) / 0.22 + 0.0001, 2.0)) - (0.05 * (1.0 - x * x) if x < 1.0 else 0.0)
				tint = tint.lerp(Color("868EA6"), clampf((1.0 - x) * 2.4, 0.0, 0.85))
				tint = tint.lerp(Color("F6F8FF"), exp(-pow(absf(x - 1.06) / 0.14 + 0.0001, 2.0)) * 0.8)
			st.set_color(Color("7A84A0") if lip else tint)
			st.add_vertex(d * R * (0.93 if lip or inside else h * k))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			var b := a + N + 1
			var tris := [a, a + 1, b, a + 1, b + 1, b] if inside else [a, b, a + 1, a + 1, b, b + 1]
			for v in tris:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## The team's light in the crack round the front piece.
static func _seam() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	for e in 4:
		for i in N:
			var q: Array = []
			for s: float in [i / float(N), (i + 1) / float(N)]:
				var t := s * 2.0 - 1.0
				for w: float in [0.955, 1.03]:
					var uv: Vector2 = [Vector2(t, w), Vector2(w, -t), Vector2(-t, -w), Vector2(-w, t)][e]
					q.append(_on(0, uv.x, uv.y) * R * 1.012)
			for v in [0, 1, 2, 1, 3, 2]:
				st.add_vertex(q[v])
	st.generate_normals()
	return st.commit()
