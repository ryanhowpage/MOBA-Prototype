extends RefCounted
## The Mammoth's cave (SkinProps): a slab of wall behind her with the herd
## painted on both sides of an empty place, and the snow that covers her.

const PARTS := {"wall": [], "snow": []}
## The painted face of the wall stands at this z; walk her back to it.
const FACE := -0.62
## A mammoth looking to the right, in red ocher.
const HERD := [[-0.27, 0.0], [-0.2, 0.0], [-0.17, 0.13], [-0.03, 0.12], [-0.02, 0.0], [0.05, 0.0], [0.08, 0.14], [0.13, 0.17], [0.15, 0.03], [0.2, -0.01], [0.24, 0.03], [0.21, 0.06], [0.22, 0.2], [0.21, 0.34], [0.14, 0.41], [0.07, 0.35], [-0.02, 0.39], [-0.12, 0.34], [-0.24, 0.27], [-0.29, 0.15]]
const TUSK := [[0.17, 0.13], [0.26, 0.05], [0.34, 0.08], [0.36, 0.16], [0.32, 0.12], [0.27, 0.1], [0.19, 0.17]]


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "snow":
		var white := SkinProps._paint("EAF1F8")
		SkinProps._heap(r, white, 0.6, 0.89)
		for i in 8:
			var a := TAU * (i + 0.4 * SkinProps._dice(i)) / 8.0
			var lump := 0.2 + 0.09 * SkinProps._dice(i + 9)
			SkinProps._part(r, ChampionModel.sphere(1.0, 12), white, Vector3(cos(a) * (0.68 - lump), 0.02, sin(a) * (0.6 - lump)), Vector3.ZERO, Vector3(lump, lump, lump))
		return
	var rock := SkinProps._paint("FFFFFF")
	rock.vertex_color_use_as_albedo = true
	rock.vertex_color_is_srgb = true
	SkinProps._part(r, _slab(), rock)
	var ocher := SkinProps._flat("A63A22")
	var dark := SkinProps._flat("5E2418")
	var bone := SkinProps._flat("F0E4CC")
	# Two big ones on each side and the calves under them, all walking the same way.
	for beast: Array in [[-0.72, 1.12, 1.15, ocher], [-0.66, 0.6, 0.85, dark], [0.68, 1.2, 1.1, ocher], [0.7, 0.62, 0.95, dark], [-0.62, 0.25, 0.5, ocher], [0.62, 0.27, 0.5, ocher]]:
		var at := Vector3(beast[0], beast[1], FACE)
		SkinProps._part(r, _shape(HERD, beast[2]), beast[3], at)
		SkinProps._part(r, _shape(TUSK, beast[2]), bone, at + Vector3(0, 0, 0.004))
	# The sun over them, and the small marks of whoever painted it.
	SkinProps._part(r, ChampionModel.torus(0.07, 0.092, 18), ocher, Vector3(0, 1.86, FACE), Vector3(90, 0, 0))
	for i in 8:
		var a := TAU * i / 8.0
		SkinProps._part(r, ChampionModel.box(0.02, 0.06, 0.012), ocher, Vector3(sin(a) * 0.14, 1.86 + cos(a) * 0.14, FACE), Vector3(0, 0, -rad_to_deg(a)))
	for i in 5:
		SkinProps._part(r, ChampionModel.sphere(0.022, 8), dark, Vector3(-0.34 + 0.17 * i, 1.64 + 0.03 * sin(i * 2.4), FACE), Vector3.ZERO, Vector3(1, 1, 0.4))
	# The team's light along the foot.
	SkinProps._part(r, ChampionModel.box(1.7, 0.045, 0.05), m.mat_team, Vector3(0, 0.07, FACE + 0.03))
	for i in 9:
		SkinProps._part(r, SkinProps._gem(0.09 + 0.06 * SkinProps._dice(i), 6), SkinProps._paint("8C7C6C"), Vector3(-0.95 + 0.237 * i, 0.02, FACE - 0.03), Vector3(0, 50 * i, 12 * sin(i)))


## A flat painted shape: `points` grown by `k`, a hair in front of the wall.
static func _shape(points: Array, k: float) -> ArrayMesh:
	var flat := PackedVector2Array()
	for p: Array in points:
		flat.append(Vector2(p[0], p[1]) * k)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := Geometry2D.triangulate_polygon(flat)
	for i in range(0, tris.size(), 3):
		var a := flat[tris[i]]
		var b := flat[tris[i + 1]]
		var c := flat[tris[i + 2]]
		for p: Vector2 in ([a, b, c] if (b - a).cross(c - a) < 0.0 else [a, c, b]):
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(p.x, p.y, 0.012))
	return st.commit()


## The rock: 2 m wide, 2.1 m high, a rough edge and a nearly flat face.
static func _slab() -> ArrayMesh:
	const ROUND := 40
	const RINGS := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Rings from the middle of the face out, over the edge and into the back.
	for j in RINGS + 1:
		var k: float = [0.02, 0.35, 0.65, 0.88, 0.97, 1.0, 0.94, 0.02][j]
		var z: float = [0.0, 0.0, 0.0, 0.0, -0.03, -0.12, -0.24, -0.28][j]
		for i in ROUND + 1:
			var a := TAU * (i % ROUND) / float(ROUND)
			var edge := 1.0 + 0.035 * sin(a * 5.0 + 1.0) + 0.025 * sin(a * 11.0) - 0.05 * SkinProps._dice(i % ROUND)
			var x := signf(cos(a)) * pow(absf(cos(a)) + 0.0001, 0.6) * k * edge
			var y := signf(sin(a)) * pow(absf(sin(a)) + 0.0001, 0.6) * k * edge
			var grain := sin(x * 7.0 + 2.0 * sin(y * 5.0)) * sin(y * 6.0 + 1.0)
			var tint := Color("9A8670").lerp(Color("C8B294"), 0.5 + 0.5 * grain)
			# The empty place is where the wall is darkest from touching.
			tint = tint.lerp(Color("6E5C4C"), clampf(1.2 - Vector2(x / 0.36, (y + 0.15) / 0.72).length(), 0.0, 1.0) * 0.55)
			st.set_color(tint.darkened(0.35) if j > 4 else tint)
			st.add_vertex(Vector3(x, maxf(1.05 + y * 1.06, 0.0), FACE + z - 0.012 * absf(grain)))
	for j in RINGS:
		for i in ROUND:
			var a := j * (ROUND + 1) + i
			var b := a + ROUND + 1
			for v in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()
