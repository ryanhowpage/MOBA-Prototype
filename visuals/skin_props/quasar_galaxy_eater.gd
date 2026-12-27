extends RefCounted
## What Galaxy Eater brings out for its recall and death (SkinProps).
## stars: three small stars at arm's reach, each on its own pivot (a left, b in
## front, c right), to pluck out of the air and eat.
## spark: the hungry spark she began as, 0.18 m, round its own middle.

const PARTS := {"stars": ["a", "b", "c"], "spark": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "spark":
		SkinProps._part(r, SkinProps._gem(0.05, 4), SkinProps._glow("FFF3DC", 2.4))
		for i in 3:
			SkinProps._part(r, SkinProps._gem(0.09, 4), m.mat_team, Vector3.ZERO, Vector3([0, 90, 0][i], 0, [0, 0, 90][i]), Vector3(0.22, 1.0, 0.22))
		return
	var at := [Vector3(0.52, 1.5, 0.3), Vector3(0.08, 1.72, 0.55), Vector3(-0.5, 1.38, 0.34)]
	for i in 3:
		var p := SkinProps._pivot(r, "abc"[i], at[i])
		SkinProps._part(p, ChampionModel.sphere(0.036, 10), SkinProps._glow("FFFFFF", 2.2))
		var ray := SkinProps._glow(["FFD9A0", "C9B4FF", "FFB8E6"][i], 1.6)
		SkinProps._part(p, SkinProps._gem(0.07, 4), ray, Vector3.ZERO, Vector3.ZERO, Vector3(0.26, 1.0, 0.26))
		SkinProps._part(p, SkinProps._gem(0.07, 4), ray, Vector3.ZERO, Vector3(0, 0, 90), Vector3(0.26, 1.0, 0.26))
