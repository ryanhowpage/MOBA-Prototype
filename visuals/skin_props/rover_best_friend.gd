extends RefCounted
## What Best Friend chases on its recall (SkinProps): an old ball, 0.16 m
## across, centered on its own place, with a stripe in the team's color.

const PARTS := {"ball": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.sphere(0.08, 18), SkinProps._paint("F2B63C"))
	SkinProps._part(r, ChampionModel.torus(0.071, 0.087, 24), m.mat_team, Vector3.ZERO, Vector3(20, 0, 0))
	# Tooth marks: it is a very good ball.
	for i in 4:
		var a := 0.5 + 0.35 * i
		SkinProps._part(r, ChampionModel.sphere(0.012, 6), SkinProps._paint("A8741C"), Vector3(0.074 * sin(a), 0.03, 0.074 * cos(a)) * 0.98)
