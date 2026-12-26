extends RefCounted
## What Sleeping Giant pulls over himself (SkinProps): the hill he becomes.

const PARTS := {"hill": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"hill":
			# Dark dry grass, so it never reads as the green team.
			# 1 m round and 0.8 m high, with a fence of team lanterns round its foot.
			SkinProps._part(r, ChampionModel.sphere(1.0, 26), SkinProps._paint("5F6035"), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.8, 1))
			SkinProps._part(r, ChampionModel.sphere(0.62, 20), SkinProps._paint("75723F"), Vector3(0.12, 0.27, 0.05), Vector3.ZERO, Vector3(1, 0.88, 1))
			SkinProps._part(r, ChampionModel.cyl(1.0, 1.03, 0.07, 26), SkinProps._paint("7A5F40"), Vector3(0, 0.035, 0))
			var colors := ["FFFFFF", "FFD84A", "FF9AC0", "9AD0FF"]
			for i in 14:
				var a := i * 2.4
				var up := 0.35 + 0.045 * i
				var out := sqrt(maxf(1.0 - up * up, 0.0))
				SkinProps._part(r, ChampionModel.sphere(0.028, 7), SkinProps._paint(colors[i % 4]), Vector3(sin(a) * out, up * 0.8 + 0.015, cos(a) * out))
			for i in 10:
				var a := TAU * i / 10.0
				var at := Vector3(sin(a), 0, cos(a)) * 0.98
				SkinProps._part(r, ChampionModel.cyl(0.014, 0.016, 0.2, 6), SkinProps._paint("6A4A30"), at + Vector3(0, 0.16, 0))
				SkinProps._part(r, ChampionModel.sphere(0.034, 8), m.mat_team, at + Vector3(0, 0.28, 0), Vector3.ZERO, Vector3(1, 1.25, 1))
			# One small tree on top, leaning in its sleep.
			SkinProps._part(r, ChampionModel.cyl(0.02, 0.035, 0.24, 7), SkinProps._paint("6A4A30"), Vector3(-0.2, 0.84, 0), Vector3(0, 0, 12))
			for i in 3:
				SkinProps._part(r, ChampionModel.sphere([0.13, 0.09, 0.09][i], 10), SkinProps._paint("4A5230"), Vector3(-0.24 + [0.0, 0.1, -0.09][i], 1.02 - 0.05 * mini(i, 1), [0.0, 0.05, -0.04][i]))
