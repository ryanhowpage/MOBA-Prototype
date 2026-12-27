extends RefCounted
## Bone Digger's hole and his label (SkinProps): the earth he throws up round
## himself as he recalls, and the museum card that stands by the bones.

const PARTS := {"dirt": [], "tag": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"dirt":
			var soil := [SkinProps._paint("5A4130"), SkinProps._paint("745640"), SkinProps._paint("8F8274")]
			for i in 18:
				var a := TAU * i / 18.0
				var tall := 0.17 + 0.12 * SkinProps._dice(i)
				SkinProps._part(r, ChampionModel.sphere(1.0, 10), soil[i % 2], Vector3(cos(a), 0.02 / 0.85, sin(a)) * (0.8 + 0.08 * SkinProps._dice(i + 50)), Vector3(0, -rad_to_deg(a), 0), Vector3(0.2, tall, 0.3 + 0.08 * SkinProps._dice(i + 7)))
			for i in 13:
				var a := TAU * i / 13.0 + 0.2
				var far := 0.74 + 0.26 * SkinProps._dice(i + 30)
				SkinProps._part(r, SkinProps._gem(0.05 + 0.05 * SkinProps._dice(i + 4), 6), soil[2], Vector3(cos(a) * far, 0.17 + 0.06 * SkinProps._dice(i), sin(a) * far), Vector3(90 * SkinProps._dice(i), 70 * i, 0))
			# A bone he has not claimed yet.
			SkinProps._part(r, ChampionModel.cyl(0.022, 0.03, 0.3, 7), SkinProps._paint("EFE4CC"), Vector3(0.62, 0.26, 0.5), Vector3(20, 0, -58))
			for s in [-0.028, 0.028]:
				SkinProps._part(r, ChampionModel.sphere(0.04, 8), SkinProps._paint("EFE4CC"), Vector3(0.75, 0.34, 0.55 + s))
		"tag":
			var brass := SkinProps._paint("C8953A", true)
			SkinProps._part(r, ChampionModel.cyl(0.09, 0.11, 0.025, 16), brass, Vector3(0, 0.012, 0))
			SkinProps._part(r, ChampionModel.cyl(0.011, 0.011, 0.36, 8), brass, Vector3(0, 0.19, 0))
			SkinProps._part(r, ChampionModel.box(0.3, 0.19, 0.018), brass, Vector3(0, 0.42, 0), Vector3(-18, 0, 0))
			SkinProps._part(r, ChampionModel.box(0.27, 0.16, 0.02), SkinProps._paint("F6EBCF"), Vector3(0, 0.42, 0.004), Vector3(-18, 0, 0))
			SkinProps._part(r, ChampionModel.box(0.27, 0.02, 0.022), m.mat_team, Vector3(0, 0.489, -0.018), Vector3(-18, 0, 0))
			for i in 4:
				SkinProps._part(r, ChampionModel.box([0.17, 0.2, 0.14, 0.18][i], 0.011, 0.022), SkinProps._flat("4A3A30"), Vector3(-0.115 + [0.17, 0.2, 0.14, 0.18][i] * 0.5, 0.461 - 0.027 * i, 0.0 + 0.009 * i), Vector3(-18, 0, 0))
