extends RefCounted
## The Wooden Horse's prop (SkinProps): a city's wooden gate that rises behind
## Hoo-Ahn for the recall, with room for all four legs between its towers. It
## faces +Z like the horse and stands at z -1.55 behind it. `leaf_l` and
## `leaf_r` turn on their outer edges (rotation.y: 0 is shut, -1.7 on the left
## and 1.7 on the right is open, away from the horse and into the city).

const PARTS := {"city": ["leaf_l", "leaf_r"]}
const BACK := -1.55
const HALF := 0.98


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var wood := SkinProps._paint("C79A5E")
	var dark := SkinProps._paint("7A5430")
	var stone := SkinProps._paint("CDBE9E")
	var bronze := SkinProps._paint("BE8238", true)
	var lamp := SkinProps._glow("FFC766", 1.6)
	for q: float in [1.0, -1.0]:
		var x := (HALF + 0.23) * q
		SkinProps._part(r, ChampionModel.box(0.46, 2.1, 0.50), stone, Vector3(x, 1.05, BACK))
		SkinProps._part(r, ChampionModel.box(0.56, 0.12, 0.60), stone, Vector3(x, 0.06, BACK))
		SkinProps._part(r, ChampionModel.box(0.58, 0.14, 0.62), dark, Vector3(x, 2.14, BACK))
		for i in 3:
			SkinProps._part(r, ChampionModel.box(0.14, 0.18, 0.62), stone, Vector3(x + 0.21 * (i - 1), 2.30, BACK))
		SkinProps._part(r, ChampionModel.box(0.34, 0.05, 0.03), m.mat_team, Vector3(x, 1.72, BACK + 0.26))
		SkinProps._part(r, ChampionModel.box(0.34, 0.05, 0.03), m.mat_team, Vector3(x, 1.72, BACK - 0.26))
		# A bowl of light on each tower's front.
		SkinProps._part(r, ChampionModel.cyl(0.11, 0.05, 0.10, 12), bronze, Vector3(x, 1.28, BACK + 0.33))
		SkinProps._part(r, ChampionModel.sphere(0.075, 10), lamp, Vector3(x, 1.36, BACK + 0.33), Vector3.ZERO, Vector3(1, 0.8, 1))
		var leaf := SkinProps._pivot(r, "leaf_l" if q > 0.0 else "leaf_r", Vector3(HALF * q, 0.0, BACK + 0.10))
		for i in 4:
			SkinProps._part(leaf, ChampionModel.box(0.236, 1.92, 0.08), wood if i % 2 == 0 else dark, Vector3((-0.122 - 0.243 * i) * q, 0.98, 0))
		for y: float in [0.34, 1.0, 1.62]:
			SkinProps._part(leaf, ChampionModel.box(0.93, 0.09, 0.11), bronze, Vector3(-0.485 * q, y, 0))
			for i in 4:
				SkinProps._part(leaf, ChampionModel.sphere(0.030, 8), bronze, Vector3((-0.122 - 0.243 * i) * q, y, 0.06))
		SkinProps._part(leaf, ChampionModel.cyl(0.09, 0.09, 0.03, 14), bronze, Vector3(-0.80 * q, 1.22, 0.05), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.box(2.0, 0.20, 0.34), dark, Vector3(0, 2.05, BACK))
	SkinProps._part(r, ChampionModel.box(1.5, 0.05, 0.03), m.mat_team, Vector3(0, 2.05, BACK + 0.18))
