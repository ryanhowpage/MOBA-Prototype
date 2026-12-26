extends RefCounted
## Sunken Temple's crab (SkinProps): it lives under Accretor and wears one of
## his temple blocks for a shell. It walks off sideways (along X) with it.

const PARTS := {"crab": ["claw_l", "claw_r"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var shell := SkinProps._paint("E0705A")
	var pale := SkinProps._paint("F6C9A8")
	var stone := SkinProps._paint("EDE8D8")
	SkinProps._part(r, ChampionModel.sphere(0.12, 14), shell, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(1.3, 0.6, 0.95))
	SkinProps._part(r, ChampionModel.sphere(0.1, 12), pale, Vector3(0, 0.075, 0.015), Vector3.ZERO, Vector3(1.3, 0.5, 0.95))
	# The block on its back: two steps, two short columns and a gable, lit with the team's color.
	SkinProps._part(r, ChampionModel.box(0.24, 0.035, 0.2), stone, Vector3(0, 0.18, -0.01))
	SkinProps._part(r, ChampionModel.box(0.215, 0.02, 0.175), m.mat_team, Vector3(0, 0.205, -0.01))
	SkinProps._part(r, ChampionModel.box(0.1, 0.09, 0.12), SkinProps._paint("4B7C78"), Vector3(0, 0.26, -0.015))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.07, 0.05]:
			SkinProps._part(r, ChampionModel.cyl(0.015, 0.018, 0.09, 8), stone, Vector3(0.08 * s, 0.26, z))
	SkinProps._part(r, ChampionModel.box(0.22, 0.02, 0.18), stone, Vector3(0, 0.312, -0.01))
	SkinProps._part(r, ChampionModel.prism(0.24, 0.07, 0.2), SkinProps._paint("4FA890"), Vector3(0, 0.355, -0.01))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.cyl(0.009, 0.011, 0.07, 6), shell, Vector3(0.045 * s, 0.17, 0.1))
		SkinProps._part(r, ChampionModel.sphere(0.021, 8), SkinProps._paint("14303A"), Vector3(0.045 * s, 0.212, 0.1))
		for i in 4:
			var z := -0.075 + 0.045 * i
			SkinProps._part(r, ChampionModel.box(0.12, 0.022, 0.022), shell, Vector3(0.17 * s, 0.1, z), Vector3(0, 0, 18 * s))
			SkinProps._part(r, ChampionModel.box(0.024, 0.1, 0.02), shell, Vector3(0.235 * s, 0.06, z), Vector3(0, 0, 14 * s))
		var claw := SkinProps._pivot(r, "claw_l" if s > 0.0 else "claw_r", Vector3(0.12 * s, 0.11, 0.08))
		SkinProps._part(claw, ChampionModel.box(0.09, 0.03, 0.03), shell, Vector3(0.04 * s, 0.01, 0.025), Vector3(0, -35 * s, 0))
		SkinProps._part(claw, ChampionModel.sphere(0.05, 10), shell, Vector3(0.09 * s, 0.03, 0.075), Vector3.ZERO, Vector3(0.75, 0.75, 1.15))
		for up: float in [-1.0, 1.0]:
			SkinProps._part(claw, ChampionModel.cyl(0.003, 0.02, 0.07, 6), pale if up < 0.0 else shell, Vector3((0.09 - 0.018 * up) * s, 0.03, 0.14), Vector3(78, 0, 10 * up * s))
