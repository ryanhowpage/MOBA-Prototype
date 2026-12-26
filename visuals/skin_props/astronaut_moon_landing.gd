extends RefCounted
## What Moon Landing brings out for his recall (SkinProps): the flag he plants.
## `cloth` hangs from the pole's top on a cross rod: rotation.y swings it round
## the pole. The star on it was drawn by hand, a long time ago.

const PARTS := {"flag": ["cloth"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var metal := SkinProps._paint("DCE2EA", true)
	var white := SkinProps._paint("F6F3E8")
	var blue := SkinProps._paint("3F5FA8")
	SkinProps._part(r, ChampionModel.cyl(0.014, 0.016, 1.1, 8), metal, Vector3(0, 0.55, 0))
	SkinProps._part(r, ChampionModel.sphere(0.03, 10), SkinProps._glow("FFE9A8", 1.4), Vector3(0, 1.12, 0))
	for y: float in [0.35, 0.6]:
		SkinProps._part(r, ChampionModel.cyl(0.021, 0.021, 0.05, 8), m.mat_team, Vector3(0, y, 0))
	var cloth := SkinProps._pivot(r, "cloth", Vector3(0, 1.07, 0))
	SkinProps._part(cloth, ChampionModel.cyl(0.008, 0.008, 0.56, 6), metal, Vector3(0.28, 0, 0), Vector3(0, 0, 90))
	# Three strips a little out of line, so that it looks like cloth.
	for i in 3:
		SkinProps._part(cloth, ChampionModel.box(0.19, 0.36, 0.012), white if i > 0 else blue, Vector3(0.1 + 0.18 * i, -0.18, 0), Vector3(0, 10.0 if i % 2 == 0 else -10.0, 0))
	SkinProps._part(cloth, ChampionModel.box(0.55, 0.03, 0.03), m.mat_team, Vector3(0.28, -0.355, 0))
	var star := SkinProps._flat("FFC23A")
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var a := TAU * i / 5.0
			SkinProps._part(cloth, ChampionModel.prism(0.055, 0.1, 0.008), star, Vector3(0.36 + 0.052 * sin(a), -0.17 + 0.052 * cos(a), 0.026 * side), Vector3(0, 0, -rad_to_deg(a)))
