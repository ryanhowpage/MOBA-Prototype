extends RefCounted
## What Last Aria brings out for her recall and death (SkinProps).

## curtain: a round gold rail 1.9 m up with two red velvet curtains on it.
## They hang open at her sides and meet in front of her:
##   curtain/l and curtain/r turn on rotation.y round her: 0 is shut (their
##   edges meet in front), +100 degrees for l and -100 for r is open.
const PARTS := {"curtain": ["l", "r"]}
const HIGH := 1.9
const RAIL := 0.62


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint("DDA42E", true)
	var velvet := SkinProps._paint("B3122E")
	var dark := SkinProps._paint("6E0B1E")
	SkinProps._part(r, ChampionModel.torus(RAIL - 0.02, RAIL + 0.02, 40), gold, Vector3(0, HIGH, 0))
	SkinProps._part(r, ChampionModel.torus(RAIL + 0.03, RAIL + 0.05, 40), m.mat_team, Vector3(0, HIGH, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
	# A gathered valance hangs from the rail, all the way round.
	for i in 16:
		var a := TAU * i / 16.0
		SkinProps._part(r, ChampionModel.sphere(0.13, 10), velvet, Vector3(sin(a) * RAIL, HIGH - 0.03, cos(a) * RAIL), Vector3(0, rad_to_deg(a), 0), Vector3(1, 0.62, 0.3))
		SkinProps._part(r, ChampionModel.sphere(0.025, 8), gold, Vector3(sin(a) * (RAIL + 0.01), HIGH - 0.13, cos(a) * (RAIL + 0.01)))
	for s: float in [1.0, -1.0]:
		var side := SkinProps._pivot(r, "l" if s > 0.0 else "r", Vector3.ZERO)
		# Nine folds, a quarter turn wide, from the front edge back.
		for i in 9:
			var a := deg_to_rad(5.0 + 10.5 * i) * s
			var out := RAIL - 0.035 + (0.03 if i % 2 == 0 else 0.0)
			var at := Vector3(sin(a) * out, 0, cos(a) * out)
			SkinProps._part(side, ChampionModel.cyl(0.052, 0.066, HIGH - 0.16, 10), velvet if i % 2 == 0 else dark, at + Vector3.UP * (HIGH * 0.5 + 0.03))
			SkinProps._part(side, ChampionModel.cyl(0.069, 0.074, 0.07, 10), gold, at + Vector3.UP * 0.105)
			SkinProps._part(side, ChampionModel.cyl(0.072, 0.072, 0.03, 10), m.mat_team, at + Vector3.UP * 0.2)
