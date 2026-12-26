extends RefCounted
## What Moon Rabbit brings out for his recall and death (SkinProps): the big
## gold moon behind him and his mortar full of rice dough.

const PARTS := {"moon": [], "mortar": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"moon":
			# Flat colors that take no shadow, so he reads dark against it.
			for d: Array in [[1.1, "FFDC7A", Vector3(0, 1.2, -0.95)], [1.04, "FFEBB4", Vector3(0, 1.2, -0.93)],
					[0.26, "F2D084", Vector3(-0.42, 1.62, -0.91)], [0.18, "F2D084", Vector3(0.5, 1.7, -0.91)],
					[0.22, "F2D084", Vector3(0.55, 0.85, -0.91)], [0.15, "F2D084", Vector3(-0.6, 0.8, -0.91)]]:
				var disc := SkinProps._part(r, ChampionModel.cyl(d[0], d[0], 0.02, 40), SkinProps._flat(d[1]), d[2], Vector3(90, 0, 0))
				disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			SkinProps._part(r, ChampionModel.torus(1.09, 1.13, 48), m.mat_team, Vector3(0, 1.2, -0.95), Vector3(90, 0, 0))
		"mortar":
			SkinProps._part(r, ChampionModel.cyl(0.2, 0.15, 0.24, 18), SkinProps._paint("C98B4C"), Vector3(0, 0.23, 0))
			SkinProps._part(r, ChampionModel.cyl(0.13, 0.19, 0.11, 18), SkinProps._paint("A86C34"), Vector3(0, 0.055, 0))
			for y in [0.12, 0.3]:
				SkinProps._part(r, ChampionModel.torus(0.17 if y < 0.2 else 0.18, 0.205, 20), SkinProps._paint("DE3A32"), Vector3(0, y, 0))
			SkinProps._part(r, ChampionModel.sphere(0.165, 16), SkinProps._paint("FFFFFF"), Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(1, 0.42, 1))
