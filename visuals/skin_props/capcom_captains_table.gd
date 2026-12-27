extends RefCounted
## What Captain's Table stands at and on for its recall (SkinProps): a ship's
## wheel on a post, held out in front, and the round piece of deck it belongs to.

const PARTS := {"helm": ["wheel"], "deck": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var wood := SkinProps._paint("8A4524")
	var dark := SkinProps._paint("54260F")
	var brass := SkinProps._paint("F2B63C", true)
	match id:
		"helm":
			# 0.62 m in front, its hub at chest height.
			var z := 0.62
			SkinProps._part(r, ChampionModel.box(0.34, 0.06, 0.26), dark, Vector3(0, 0.03, z))
			SkinProps._part(r, ChampionModel.box(0.27, 0.05, 0.2), brass, Vector3(0, 0.08, z))
			SkinProps._part(r, ChampionModel.box(0.13, 0.92, 0.11), wood, Vector3(0, 0.55, z))
			SkinProps._part(r, ChampionModel.box(0.2, 0.05, 0.16), brass, Vector3(0, 1.0, z))
			SkinProps._part(r, ChampionModel.box(0.15, 0.03, 0.13), m.mat_team, Vector3(0, 0.24, z))
			SkinProps._part(r, ChampionModel.cyl(0.035, 0.035, 0.16, 12), brass, Vector3(0, 1.0, z - 0.05), Vector3(90, 0, 0))
			var wheel := SkinProps._pivot(r, "wheel", Vector3(0, 1.0, z - 0.11))
			SkinProps._part(wheel, ChampionModel.torus(0.25, 0.31, 32), wood, Vector3.ZERO, Vector3(90, 0, 0))
			for side: float in [-1.0, 1.0]:
				SkinProps._part(wheel, ChampionModel.torus(0.27, 0.29, 32), brass, Vector3(0, 0, 0.024 * side), Vector3(90, 0, 0))
			for i in 8:
				var spoke := SkinProps._pivot(wheel, "spoke%d" % i, Vector3.ZERO)
				spoke.rotation.z = TAU * i / 8.0
				SkinProps._part(spoke, ChampionModel.cyl(0.013, 0.017, 0.24, 8), wood, Vector3(0, 0.14, 0))
				SkinProps._part(spoke, ChampionModel.cyl(0.02, 0.012, 0.1, 8), wood, Vector3(0, 0.35, 0))
				SkinProps._part(spoke, ChampionModel.box(0.034, 0.07, 0.058), brass, Vector3(0, 0.28, 0))
			SkinProps._part(wheel, ChampionModel.cyl(0.07, 0.07, 0.07, 18), brass, Vector3.ZERO, Vector3(90, 0, 0))
			SkinProps._part(wheel, ChampionModel.torus(0.05, 0.064, 20), m.mat_team, Vector3(0, 0, 0.036), Vector3(90, 0, 0))
		"deck":
			SkinProps._part(r, ChampionModel.cyl(1.06, 1.0, 0.08, 40), dark, Vector3(0, 0.04, 0))
			# Planks run fore and aft, each cut to the round.
			for i in 11:
				var x := -0.95 + 0.19 * i
				var long := 2.0 * sqrt(maxf(0.05, 1.045 * 1.045 - pow(absf(x) + 0.09, 2.0)))
				SkinProps._part(r, ChampionModel.box(0.18, 0.024, long), SkinProps._paint(["B87A44", "A86A38", "C08A54"][i % 3]), Vector3(x, 0.088, 0))
			SkinProps._part(r, ChampionModel.torus(1.03, 1.1, 48), brass, Vector3(0, 0.075, 0))
			SkinProps._part(r, ChampionModel.torus(1.085, 1.115, 48), m.mat_team, Vector3(0, 0.045, 0))
