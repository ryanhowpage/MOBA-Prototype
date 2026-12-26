extends RefCounted
## What the War Rhino brings out for his recall (SkinProps).
## wall: a gate wall of cut stone 0.9 m in front of him, 1.8 m wide and 1.9 m
## high. left, right and top fly apart, each round its own middle.
const PARTS := {"wall": ["left", "right", "top"]}

const PAINTS := ["8A8478", "A8A192", "C0B8A6"]


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	for s: float in [1.0, -1.0]:
		var side := SkinProps._pivot(r, "left" if s > 0.0 else "right", Vector3(0.6 * s, 0.65, 0.9))
		_courses(side, Vector2(0.6, 1.3), 6, 2, 5 if s > 0.0 else 11)
		# Team light down both faces of the jamb.
		for z: float in [0.125, -0.125]:
			SkinProps._part(side, ChampionModel.box(0.035, 1.2, 0.02), m.mat_team, Vector3(0.25 * s, 0, z))
		# Half of the iron gate.
		for i in 3:
			SkinProps._part(side, ChampionModel.box(0.03, 1.28, 0.03), SkinProps._paint("3A4150", true), Vector3((-0.36 - 0.1 * i) * s, 0, 0))
		for y: float in [-0.35, 0.05, 0.45]:
			SkinProps._part(side, ChampionModel.box(0.3, 0.035, 0.035), SkinProps._paint("3A4150", true), Vector3(-0.45 * s, y, 0))
	var top := SkinProps._pivot(r, "top", Vector3(0, 1.5, 0.9))
	_courses(top, Vector2(1.8, 0.4), 2, 6, 23)
	for i in 4:
		SkinProps._part(top, ChampionModel.box(0.26, 0.2, 0.26), SkinProps._paint(PAINTS[i % 3]), Vector3(-0.72 + 0.48 * i, 0.3, 0))
	for z: float in [0.13, -0.13]:
		SkinProps._part(top, ChampionModel.box(1.7, 0.035, 0.02), m.mat_team, Vector3(0, -0.005, z))


## A block of wall `size` big round the origin: `rows` courses of `n` stones.
static func _courses(at: Node3D, size: Vector2, rows: int, n: int, seed: int) -> void:
	var tall := size.y / rows
	for j in rows:
		# Every second course starts with half a stone.
		var cuts := [0.0]
		for i in n:
			cuts.append((i + (0.5 if j % 2 == 0 else 1.0)) / n)
		if cuts[-1] < 1.0:
			cuts.append(1.0)
		for i in cuts.size() - 1:
			var wide: float = (cuts[i + 1] - cuts[i]) * size.x
			var lump := SkinProps._dice(seed + j * 7 + i)
			SkinProps._part(at, ChampionModel.box(wide - 0.018, tall - 0.018, 0.2 + 0.04 * lump), SkinProps._paint(PAINTS[int(lump * 2.99)]),
				Vector3(((cuts[i] + cuts[i + 1]) * 0.5 - 0.5) * size.x, (j + 0.5) * tall - size.y * 0.5, 0))
