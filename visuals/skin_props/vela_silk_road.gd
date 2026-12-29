extends RefCounted
## What Silk Road brings out for her recall and death (SkinProps): her best
## carpet, flat and rolled up, and the three coins that roll out of her sails.

const PARTS := {"carpet": ["flat", "roll"], "coins": ["a", "b", "c"]}
const RED := "B8283C"
const BLUE := "2350A8"
const GOLD := "E2AC3C"
const CREAM := "FFEFD6"


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"carpet":
			_carpet(r, m)
		"coins":
			var gold := SkinProps._paint("F2C44A", true)
			var rim := SkinProps._paint("B8862A", true)
			var i := 0
			for p in ["a", "b", "c"]:
				# Each stands on its edge, its axle along z: roll it on z.
				var c := SkinProps._pivot(r, p, Vector3(0.22 * (i - 1), 0.045, 0.45 + 0.06 * (i % 2)))
				SkinProps._part(c, ChampionModel.cyl(0.045, 0.045, 0.014, 18), gold, Vector3.ZERO, Vector3(90, 0, 0))
				SkinProps._part(c, ChampionModel.torus(0.037, 0.046, 18), rim, Vector3.ZERO, Vector3(90, 0, 0))
				SkinProps._part(c, ChampionModel.box(0.024, 0.024, 0.018), rim, Vector3.ZERO, Vector3(0, 0, 45))
				i += 1


## 1.7 m wide (x) and 1.1 m deep, lying on the floor. "flat" is the laid out
## part, held at its left edge: shrink its scale.x as she rolls up. "roll" is
## the rolled part, a tube along z, shown and moved with the flat part's end.
static func _carpet(r: Node3D, m: ChampionModel) -> void:
	var flat := SkinProps._pivot(r, "flat", Vector3(0.85, 0.02, 0))
	var y := 0.0
	for b in [[1.7, 1.1, GOLD], [1.64, 1.04, BLUE], [1.5, 0.9, GOLD], [1.46, 0.86, RED]]:
		SkinProps._part(flat, ChampionModel.box(b[0], 0.02, b[1]), SkinProps._paint(b[2]), Vector3(-0.85, y, 0))
		y += 0.004
	for s in [-1.0, 1.0]:
		SkinProps._part(flat, ChampionModel.box(1.3, 0.02, 0.03), m.mat_team, Vector3(-0.85, y, 0.34 * s))
		for i in 11:
			SkinProps._part(flat, ChampionModel.box(0.07, 0.012, 0.03), SkinProps._paint(CREAM), Vector3(-0.85 + 0.88 * s, 0, -0.5 + 0.1 * i))
	for i in 3:
		for k in 2:  # an eight-pointed star tile is two squares
			var size: float = [0.2, 0.32, 0.2][i]
			SkinProps._part(flat, ChampionModel.box(size, 0.02, size), SkinProps._paint(CREAM), Vector3(-0.35 - 0.5 * i, y + 0.001 * k, 0), Vector3(0, 45 * k, 0))
			SkinProps._part(flat, ChampionModel.box(size * 0.6, 0.02, size * 0.6), SkinProps._paint("22A7A8"), Vector3(-0.35 - 0.5 * i, y + 0.005 + 0.001 * k, 0), Vector3(0, 45 * k, 0))
	var roll := SkinProps._pivot(r, "roll", Vector3(-0.72, 0.19, 0))
	SkinProps._part(roll, ChampionModel.cyl(0.19, 0.19, 1.08, 18), SkinProps._paint(RED), Vector3.ZERO, Vector3(90, 0, 0))
	for z in [-0.5, -0.36, 0.36, 0.5]:
		SkinProps._part(roll, ChampionModel.cyl(0.194, 0.194, 0.06, 18), SkinProps._paint(BLUE if absf(z) > 0.4 else GOLD), Vector3(0, 0, z), Vector3(90, 0, 0))
	for z in [-0.2, 0.2]:
		SkinProps._part(roll, ChampionModel.cyl(0.2, 0.2, 0.04, 18), m.mat_team, Vector3(0, 0, z), Vector3(90, 0, 0))
	for s in [-1.0, 1.0]:
		for k in 3:
			SkinProps._part(roll, ChampionModel.torus(0.045 + 0.05 * k, 0.06 + 0.05 * k, 18), SkinProps._paint(CREAM), Vector3(0, 0, 0.54 * s), Vector3(90, 0, 0))
