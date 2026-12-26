extends RefCounted
## What City That Walks leaves behind (SkinProps): a street mailbox.

const PARTS := {"mailbox": ["flag"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"mailbox":
			var blue := SkinProps._paint("3F7FC4")
			SkinProps._part(r, ChampionModel.box(0.2, 0.03, 0.2), SkinProps._paint("B9B4BE"), Vector3(0, 0.015, 0))
			SkinProps._part(r, ChampionModel.cyl(0.022, 0.026, 0.32, 8), SkinProps._paint("7A5236"), Vector3(0, 0.18, 0))
			SkinProps._part(r, ChampionModel.box(0.15, 0.11, 0.26), blue, Vector3(0, 0.385, 0))
			SkinProps._part(r, ChampionModel.cyl(0.075, 0.075, 0.26, 14), blue, Vector3(0, 0.44, 0), Vector3(90, 0, 0))
			SkinProps._part(r, ChampionModel.box(0.1, 0.014, 0.012), SkinProps._paint("F4EBD8"), Vector3(0, 0.43, 0.13))
			for s in [-1.0, 1.0]:
				SkinProps._part(r, ChampionModel.box(0.008, 0.02, 0.2), m.mat_team, Vector3(0.077 * s, 0.35, 0))
			# Up at rest; rotation.x 1.6 lets it fall.
			var flag := SkinProps._pivot(r, "flag", Vector3(0.086, 0.43, -0.02))
			SkinProps._part(flag, ChampionModel.box(0.012, 0.15, 0.016), SkinProps._paint("FFC93A"), Vector3(0, 0.07, 0))
			SkinProps._part(flag, ChampionModel.box(0.012, 0.05, 0.075), SkinProps._paint("FFC93A"), Vector3(0, 0.125, 0.04))
