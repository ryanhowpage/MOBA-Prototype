extends RefCounted
## What Master Builder brings out (SkinProps): his big blue drawing, which rolls
## up from both sides, and the pencil that rolls away.

const PARTS := {"plan": ["sheet", "roll_l", "roll_r"], "pencil": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"plan":
			# 1.8 m wide. The rolls lie at x 0.9 and -0.9: slide them in to 0.06
			# and scale the sheet in x with them.
			var sheet := SkinProps._pivot(r, "sheet", Vector3.ZERO)
			SkinProps._part(sheet, ChampionModel.box(1.8, 0.008, 1.3), SkinProps._paint("2A5CC0"), Vector3(0, 0.008, 0))
			var white := SkinProps._flat("DDEEFF")
			for i in 9:
				SkinProps._part(sheet, ChampionModel.box(0.004, 0.003, 1.22), SkinProps._flat("5C8CE4"), Vector3(-0.8 + 0.2 * i, 0.0135, 0))
			for i in 7:
				SkinProps._part(sheet, ChampionModel.box(1.7, 0.003, 0.004), SkinProps._flat("5C8CE4"), Vector3(0, 0.0135, -0.6 + 0.2 * i))
			# The castle's ground plan: walls, four round towers and the keep.
			for s in [-1.0, 1.0]:
				SkinProps._part(sheet, ChampionModel.box(0.9, 0.004, 0.014), white, Vector3(0, 0.016, 0.36 * s))
				SkinProps._part(sheet, ChampionModel.box(0.014, 0.004, 0.72), white, Vector3(0.45 * s, 0.016, 0))
				for z in [-1.0, 1.0]:
					SkinProps._part(sheet, ChampionModel.torus(0.085, 0.1, 20), white, Vector3(0.45 * s, 0.016, 0.36 * z), Vector3.ZERO, Vector3(1, 0.2, 1))
				SkinProps._part(sheet, ChampionModel.box(1.8, 0.006, 0.02), m.mat_team, Vector3(0, 0.016, 0.63 * s))
			SkinProps._part(sheet, ChampionModel.torus(0.155, 0.17, 24), white, Vector3(0, 0.016, 0), Vector3.ZERO, Vector3(1, 0.2, 1))
			for s in [-1.0, 1.0]:
				var roll := SkinProps._pivot(r, "roll_l" if s > 0.0 else "roll_r", Vector3(0.9 * s, 0.05, 0))
				SkinProps._part(roll, ChampionModel.cyl(0.05, 0.05, 1.34, 14), SkinProps._paint("F4EBD8"), Vector3.ZERO, Vector3(90, 0, 0))
				for z in [-1.0, 1.0]:
					SkinProps._part(roll, ChampionModel.cyl(0.03, 0.03, 0.02, 12), SkinProps._paint("2A5CC0"), Vector3(0, 0, 0.672 * z), Vector3(90, 0, 0))
					SkinProps._part(roll, ChampionModel.torus(0.046, 0.058, 16), m.mat_team, Vector3(0, 0, 0.45 * z), Vector3(90, 0, 0))
		"pencil":
			# Lies along X with its point to -X; rotation.x rolls it.
			SkinProps._part(r, ChampionModel.cyl(0.022, 0.022, 0.21, 6), SkinProps._paint("FFC23A"), Vector3(0, 0.022, 0), Vector3(0, 0, 90))
			SkinProps._part(r, ChampionModel.cyl(0.022, 0.006, 0.05, 6), SkinProps._paint("EBCB9A"), Vector3(-0.13, 0.022, 0), Vector3(0, 0, -90))
			SkinProps._part(r, ChampionModel.cyl(0.006, 0.001, 0.015, 6), SkinProps._paint("2B3A5E"), Vector3(-0.162, 0.022, 0), Vector3(0, 0, -90))
			SkinProps._part(r, ChampionModel.cyl(0.023, 0.023, 0.03, 10), SkinProps._paint("FF8FA8"), Vector3(0.12, 0.022, 0), Vector3(0, 0, 90))
