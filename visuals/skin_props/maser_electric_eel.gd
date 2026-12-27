extends RefCounted
## The Electric Eel's cave (SkinProps), brought out for the recall: a low arch
## of rock with sea grass before its mouth and a crack that glows in the team's
## color. It opens toward +Z, so stand it a little behind them and let them
## back in tail first. `weed` is the grass: sway it with rotation.x and
## rotation.z, or lay it aside as they pass.

const PARTS := {"cave": ["weed"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var rock := SkinProps._paint("5E5A4C")
	var dark := SkinProps._paint("14140F")
	var moss := SkinProps._paint("7C7A3C")
	SkinProps._part(r, _arch(0.56, 0.98, 0.84, 1.36, 0.40, -0.52, 0.07), rock)
	SkinProps._part(r, _arch(0.50, 0.70, 0.78, 1.0, 0.30, -0.50, 0.03), dark)
	# The rock closes behind it.
	SkinProps._part(r, ChampionModel.sphere(0.5, 12), dark, Vector3(0, 0.3, -0.42), Vector3.ZERO, Vector3(1.45, 1.6, 0.3))
	SkinProps._part(r, _back(), rock)
	for i in 9:
		var a := PI * (0.02 + 0.96 * SkinProps._dice(i))
		var z := lerpf(-0.45, 0.42, SkinProps._dice(i + 30))
		var size := 0.07 + 0.07 * SkinProps._dice(i + 60)
		var at := Vector3(cos(a) * 0.92, maxf(0.03, sin(a) * 1.22), z)
		SkinProps._part(r, ChampionModel.sphere(size, 7), rock if i % 3 else moss, at, Vector3(40 * i, 70 * i, 0), Vector3(1.2, 0.75, 1.0))
	# The crack: a bent row of slabs in the team's color, over the mouth and down both sides.
	var crack: Array[Vector2] = [Vector2(2.75, 0.0), Vector2(2.45, 0.05), Vector2(2.2, -0.04), Vector2(1.9, 0.05), Vector2(1.62, -0.03), Vector2(1.35, 0.04), Vector2(1.0, -0.05), Vector2(0.7, 0.03), Vector2(0.4, 0.0)]
	for i in crack.size() - 1:
		var a := _on(crack[i])
		var b := _on(crack[i + 1])
		var bar := SkinProps._part(r, ChampionModel.box(0.035, 0.05, a.distance_to(b) + 0.02), m.mat_team, (a + b) * 0.5)
		bar.basis = Basis.looking_at(b - a, Vector3.BACK)
	var weed := SkinProps._pivot(r, "weed", Vector3(0, 0, 0.5))
	for i in 11:
		var x := lerpf(-0.6, 0.6, (i + 0.5 * SkinProps._dice(i + 90)) / 10.5)
		var tall := (0.34 + 0.34 * SkinProps._dice(i + 7)) * (0.7 + 0.6 * absf(x))
		var blade := SkinProps._paint(["8A8A3A", "A89A46", "6C6A34"][i % 3])
		blade.cull_mode = BaseMaterial3D.CULL_DISABLED
		SkinProps._part(weed, _blade(tall, 0.028, 0.10 * (1.0 if i % 2 else -1.0)), blade, Vector3(x, 0, 0.09 * sin(i * 2.4)), Vector3(0, 50.0 * sin(i * 1.7), 0))


## A point on the front lip of the rock: angle and how far it strays inward.
static func _on(p: Vector2) -> Vector3:
	return Vector3(cos(p.x) * (0.80 + p.y), sin(p.x) * (1.12 + p.y), 0.455)


## Half a tunnel: `x` and `y` are its half width and height inside, `xo` and
## `yo` outside, from z `front` to `back`, roughened by `rough`.
static func _arch(x: float, xo: float, y: float, yo: float, front: float, back: float, rough: float) -> ArrayMesh:
	const N := 18
	const RIM := 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	# The cut through the wall, walked round: outside back to front, then inside.
	var cut: Array[Vector2] = [Vector2(1, back), Vector2(1, lerpf(back, front, 0.35)), Vector2(1, lerpf(back, front, 0.7)), Vector2(0.86, front), Vector2(0.2, front + 0.06), Vector2(0, front - 0.03), Vector2(0, back)]
	var at := func(i: int, j: int) -> Vector3:
		var a := PI * i / N
		var c := cut[j]
		var n := rough * (SkinProps._dice(i * 7 + j * 31) - 0.5) * 2.0
		var out := c.x * (1.0 + 0.0)
		var taper := 1.0 - 0.22 * smoothstep(front, back, c.y)
		return Vector3(cos(a) * (lerpf(x, xo, out) + n) * taper, sin(a) * (lerpf(y, yo, out) + n) * taper, c.y + n * 0.6)
	for i in N:
		for j in RIM - 1:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				st.add_vertex(at.call(i + k.x, j + k.y))
	st.generate_normals()
	return st.commit()


## The round back of the rock, from the arch's last edge down to the floor.
static func _back() -> ArrayMesh:
	const N := 18
	const ROWS := 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var at := func(i: int, j: int) -> Vector3:
		var a := PI * i / N
		var t := float(j) / ROWS
		var n := 0.10 * (SkinProps._dice(i * 13 + j * 17 + 5) - 0.5) * (1.0 if j > 0 else 0.0)
		var k := 0.80 * cos(t * PI * 0.5) + n
		return Vector3(cos(a) * 0.98 * k, sin(a) * 1.36 * k, -0.48 - 0.30 * sin(t * PI * 0.5) + n * 0.5)
	for i in N:
		for j in ROWS:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.add_vertex(at.call(i + k.x, j + k.y))
	st.generate_normals()
	return st.commit()


## One blade of grass, standing up and leaning by `lean` at its tip.
static func _blade(tall: float, wide: float, lean: float) -> ArrayMesh:
	return SkinProps._sheet(func(u: float, v: float) -> Vector3:
		return Vector3(u * wide * (1.0 - v * v) + lean * v * v + 0.02 * sin(v * 9.0), v * tall, 0.03 * sin(v * 7.0)), 0.0, 1.0)
