extends RefCounted
## What Top Of The World plants (SkinProps): the small flag, 0.6 m tall.

const PARTS := {"flag": ["cloth"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"flag":
			SkinProps._part(r, ChampionModel.cyl(0.011, 0.014, 0.6, 8), SkinProps._paint("E9DFC8"), Vector3(0, 0.3, 0))
			SkinProps._part(r, ChampionModel.sphere(0.024, 10), m.mat_team, Vector3(0, 0.61, 0))
			# A little heap of snow round its foot.
			SkinProps._part(r, ChampionModel.sphere(0.13, 14), SkinProps._paint("FFFFFF"), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.4, 1))
			SkinProps._part(r, ChampionModel.sphere(0.07, 10), SkinProps._paint("D8E8FA"), Vector3(0.11, 0, 0.05), Vector3.ZERO, Vector3(1, 0.45, 1))
			# rotation.y waves it, rotation.z -1.4 lets it hang.
			var cloth := SkinProps._pivot(r, "cloth", Vector3(0.012, 0.565, 0))
			for i in 4:
				var x := 0.03 + 0.06 * i
				var z := 0.012 * sin(i * 1.7)
				SkinProps._part(cloth, ChampionModel.box(0.064, 0.15 - 0.012 * i, 0.008), SkinProps._paint("FF9A2E"), Vector3(x, -0.07, z), Vector3(0, 14.0 * cos(i * 1.7), 0))
				SkinProps._part(cloth, ChampionModel.box(0.064, 0.032, 0.012), SkinProps._paint("FFFFFF"), Vector3(x, -0.07, z), Vector3(0, 14.0 * cos(i * 1.7), 0))
