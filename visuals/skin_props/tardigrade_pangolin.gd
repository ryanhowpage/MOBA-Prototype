extends RefCounted
## Pangolin's burrow (SkinProps): a low mound of sand behind him, 1.7 m wide,
## with a round hole facing forward and a woven cloth on a rail over it.
## "flap" is that cloth, hinged at the left end of the rail: scale.x 0.2 is
## gathered to the side (hole open), 1 is drawn across (hole shut). The whole
## prop sinks flat with scale.y.

const PARTS := {"burrow": ["flap"]}
const MID := Vector3(0, 0, -0.95)  ## The middle of the mound.
const HOLE := Vector3(0, 0.44, -0.16)  ## The middle of the hole.
const WIDE := 0.40  ## The hole's radius.


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var sand := SkinProps._paint("D2A468")
	var dark := SkinProps._paint("A87A48")
	SkinProps._part(r, _mound(), sand, MID)
	# The hole: a dark way in, sand banked up round it and spilled in front.
	SkinProps._part(r, ChampionModel.cyl(WIDE, WIDE, 0.05, 28), SkinProps._flat("1C100A"), HOLE + Vector3(0, 0, -0.02), Vector3(78, 0, 0))
	SkinProps._part(r, ChampionModel.torus(WIDE - 0.02, WIDE + 0.13, 28), dark, HOLE, Vector3(78, 0, 0))
	for i in 9:
		var a := TAU * SkinProps._dice(i)
		var far := 0.12 + 0.36 * SkinProps._dice(i + 20)
		var size := 0.05 + 0.07 * SkinProps._dice(i + 40)
		SkinProps._part(r, ChampionModel.sphere(1.0, 10), sand if i % 2 else dark, Vector3(cos(a) * far * 1.3, size * 0.2, 0.12 + absf(sin(a)) * 0.16), Vector3.ZERO, Vector3(size * 1.5, size * 0.7, size))
	# The rail on two sticks, a bell and the team's lantern at its ends.
	var wood := SkinProps._paint("6B4426")
	var high := HOLE.y + WIDE + 0.10
	for s: float in [1.0, -1.0]:
		SkinProps._part(r, ChampionModel.cyl(0.018, 0.026, high + 0.04, 7), wood, Vector3(0.56 * s, high * 0.5, 0.02), Vector3(0, 0, 4 * s))
	SkinProps._part(r, ChampionModel.cyl(0.016, 0.016, 1.26, 7), wood, Vector3(0, high, 0.02), Vector3(0, 0, 90))
	SkinProps._part(r, ChampionModel.cyl(0.018, 0.05, 0.07, 10), SkinProps._paint("C99A4A", true), Vector3(0.62, high - 0.07, 0.02))
	SkinProps._part(r, ChampionModel.cyl(0.04, 0.05, 0.10, 8), m.mat_team, Vector3(-0.62, high - 0.09, 0.02))
	SkinProps._part(r, ChampionModel.cyl(0.02, 0.055, 0.035, 8), wood, Vector3(-0.62, high - 0.025, 0.02))
	var flap := SkinProps._pivot(r, "flap", Vector3(0.50, high, 0.03))
	SkinProps._part(flap, _cloth(1.0, high - 0.04), _woven())


## A heap of sand with wind ripples, steeper toward the hole.
static func _mound() -> ArrayMesh:
	var at := func(i: int, j: int) -> Vector3:
		var u := i / 9.0
		var a := TAU * j / 30.0
		var tall := 0.80 * (0.5 + 0.5 * cos(PI * pow(maxf(u, 0.0001), 1.15)))
		tall += 0.014 * sin(u * 34.0 + 2.0 * sin(a * 2.0)) * (1.0 - u) * minf(u * 4.0, 1.0)
		var far := 0.86 * u * (1.0 + 0.05 * sin(a * 3.0 + 1.0))
		return Vector3(cos(a) * far, tall, sin(a) * far * 1.02)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		for j in 30:
			st.add_vertex(at.call(i, j))
	for i in 9:
		for j in 30:
			var a := i * 30 + j
			var b := i * 30 + (j + 1) % 30
			for k: int in [a, a + 30, b, b, a + 30, b + 30]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## The desert cloth: hangs from y 0 down and from x 0 to the right (-X), in folds.
static func _cloth(wide: float, tall: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var u := i / 20.0
		var v := j / 10.0
		return Vector3(-wide * u, -tall * v, (0.022 + 0.03 * v) * sin(u * TAU * 4.0) + 0.05 * v)
	for i in 20:
		for j in 10:
			var tone := "EDE0C8"
			if j in [1, 8]:
				tone = "2F8488"
			elif j in [4, 5]:
				tone = "6A4470" if (i / 2 + j) % 2 else "E0A848"
			st.set_color(Color(tone))
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.add_vertex(at.call(i + q.x, j + q.y))
	st.generate_normals()
	return st.commit()


static func _woven() -> StandardMaterial3D:
	var m := SkinProps._paint("FFFFFF")
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
