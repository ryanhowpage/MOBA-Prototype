extends RefCounted
## What Night Express Mail brings out for its recall and death (SkinProps): a
## post box, two paper cranes and three sealed letters.

const Shapes := preload("res://visuals/skin_props/winter_shapes.gd")
## postbox/flag turns round X: down against the side at 90 degrees, up at 0.
## cranes/l and /r are the cranes themselves, flying along +Z.
const PARTS := {"postbox": ["flag"], "cranes": ["l", "r"], "letters": ["a", "b", "c"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"postbox":
			_postbox(r, m)
		"cranes":
			_crane(SkinProps._pivot(r, "l", Vector3(0.62, 1.25, 0.05)))
			_crane(SkinProps._pivot(r, "r", Vector3(-0.62, 1.25, 0.05)))
		"letters":
			for i in 3:
				_letter(SkinProps._pivot(r, ["a", "b", "c"][i], [Vector3(-0.3, 0.12, 0.45), Vector3(0.05, 0.1, 0.55), Vector3(0.42, 0.12, 0.35)][i]))


## In front of him and a little to his left, its slot toward him.
static func _postbox(r: Node3D, m: ChampionModel) -> void:
	var at := SkinProps._pivot(r, "box", Vector3(0.12, 0, 0.72))
	var navy := SkinProps._paint("34406E")
	var gold := SkinProps._paint("E2AE48", true)
	SkinProps._part(at, ChampionModel.cyl(0.03, 0.04, 0.24, 10), SkinProps._paint("6A4A30"), Vector3(0, 0.12, 0))
	SkinProps._part(at, ChampionModel.box(0.3, 0.22, 0.26), navy, Vector3(0, 0.35, 0))
	SkinProps._part(at, ChampionModel.cyl(0.15, 0.15, 0.26, 18), navy, Vector3(0, 0.46, 0), Vector3(90, 0, 0))
	for z in [-0.13, 0.13]:
		SkinProps._part(at, ChampionModel.torus(0.135, 0.155, 20), gold, Vector3(0, 0.46, z), Vector3(90, 0, 0))
		SkinProps._part(at, ChampionModel.box(0.2, 0.03, 0.012), m.mat_team, Vector3(0, 0.47, z * 1.06))
		SkinProps._part(at, ChampionModel.box(0.24, 0.02, 0.02), gold, Vector3(0, 0.5, z * 1.05))
	for i in 6:
		SkinProps._part(at, ChampionModel.box(0.03, 0.035, 0.27), SkinProps._flat("F6E8C8" if i % 2 == 0 else "E07A3A"), Vector3(-0.125 + 0.05 * i, 0.27, 0))
	var flag := SkinProps._pivot(at, "flag", Vector3(0.17, 0.4, 0))
	SkinProps._part(flag, ChampionModel.box(0.014, 0.2, 0.018), gold, Vector3(0, 0.09, 0))
	SkinProps._part(flag, ChampionModel.box(0.014, 0.08, 0.1), SkinProps._paint("F2A23A"), Vector3(0, 0.15, 0.05))


static func _crane(at: Node3D) -> void:
	var paper := Shapes.thin("FFF6E2")
	var shade := Shapes.thin("E9D3AC")
	var fold := func(a: Vector3, b: Vector3, c: Vector3, mat: Material) -> void:
		SkinProps._part(at, Shapes.sheet(func(u: float, v: float) -> Vector3: return a.lerp(b, u).lerp(c, v), 1, 1), mat)
	for q: float in [-1.0, 1.0]:
		fold.call(Vector3(0, 0.0, 0.11), Vector3(0, 0.02, -0.11), Vector3(0.24 * q, 0.2, -0.02), paper)
		fold.call(Vector3(0.0, 0.05, 0.08), Vector3(0.05 * q, -0.05, 0), Vector3(0, 0.04, -0.09), shade)
		fold.call(Vector3(0.018 * q, -0.01, 0.05), Vector3(0, -0.04, 0.03), Vector3(0, 0.17, 0.2), paper)
		fold.call(Vector3(0.018 * q, -0.01, -0.05), Vector3(0, -0.04, -0.03), Vector3(0, 0.15, -0.22), shade)
	fold.call(Vector3(0, 0.17, 0.2), Vector3(0, 0.13, 0.17), Vector3(0, 0.12, 0.27), paper)
	SkinProps._part(at, ChampionModel.sphere(0.018, 8), SkinProps._glow("FFD27A", 1.6), Vector3(0, 0.03, 0))


static func _letter(at: Node3D) -> void:
	SkinProps._part(at, ChampionModel.box(0.16, 0.11, 0.01), SkinProps._paint("F6E8C8"))
	for q: float in [-1.0, 1.0]:
		SkinProps._part(at, ChampionModel.box(0.09, 0.008, 0.004), SkinProps._flat("B99A68"), Vector3(0.037 * q, 0.028, 0.007), Vector3(0, 0, 34 * q))
	SkinProps._part(at, ChampionModel.cyl(0.02, 0.02, 0.008, 12), SkinProps._glow("FFB84A", 1.4), Vector3(0, 0.004, 0.009), Vector3(90, 0, 0))
