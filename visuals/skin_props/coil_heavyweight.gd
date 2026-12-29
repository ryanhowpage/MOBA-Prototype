extends RefCounted
## What Heavyweight brings out for his recall and death (SkinProps).

## mic: the old ring microphone that comes down on its cord. The top of the
## cord is 2.6 m up, the head hangs at 1.5 m, 0.45 m in front of him.
##   mic/cord holds the cord and the head, hinged at the top: it swings on
##   rotation.x and rotation.z, and comes down on position.y.
## stool: the round stool from his corner, 0.4 m high, a towel over one side.
const PARTS := {"mic": ["cord"], "stool": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var steel := SkinProps._paint("D8DEE8", true)
	var dark := SkinProps._paint("23252E")
	if id == "mic":
		var cord := SkinProps._pivot(r, "cord", Vector3(0, 2.6, 0.45))
		SkinProps._part(cord, ChampionModel.cyl(0.011, 0.011, 0.86, 8), dark, Vector3(0, -0.43, 0))
		SkinProps._part(cord, ChampionModel.cyl(0.028, 0.02, 0.07, 10), steel, Vector3(0, -0.89, 0))
		var head := Vector3(0, -1.1, 0)
		SkinProps._part(cord, ChampionModel.sphere(0.1, 16), steel, head, Vector3.ZERO, Vector3(0.85, 1.65, 0.8))
		for i in 5:
			SkinProps._part(cord, ChampionModel.box(0.125, 0.014, 0.17), dark, head + Vector3(0, 0.095 - 0.032 * i, 0))
		SkinProps._part(cord, ChampionModel.box(0.03, 0.31, 0.175), steel, head)
		SkinProps._part(cord, ChampionModel.torus(0.092, 0.112, 24), m.mat_team, head + Vector3(0, -0.055, 0), Vector3.ZERO, Vector3(0.95, 1.2, 0.95))
		SkinProps._part(cord, ChampionModel.cyl(0.05, 0.036, 0.05, 12), steel, head + Vector3(0, -0.175, 0))
		return
	var copper := SkinProps._paint("D9773A", true)
	SkinProps._part(r, ChampionModel.cyl(0.19, 0.19, 0.05, 24), SkinProps._paint("0E7C8A"), Vector3(0, 0.375, 0))
	SkinProps._part(r, ChampionModel.torus(0.185, 0.205, 28), m.mat_team, Vector3(0, 0.35, 0))
	SkinProps._part(r, ChampionModel.cyl(0.03, 0.03, 0.12, 10), steel, Vector3(0, 0.29, 0))
	for i in 3:
		var a := TAU * i / 3.0
		SkinProps._part(r, ChampionModel.cyl(0.018, 0.022, 0.34, 8), copper, Vector3(sin(a) * 0.1, 0.165, cos(a) * 0.1), Vector3(-22.0 * cos(a), 0, 22.0 * sin(a)))
	SkinProps._part(r, ChampionModel.torus(0.115, 0.135, 24), copper, Vector3(0, 0.12, 0))
	var towel := SkinProps._paint("F4F1EA")
	SkinProps._part(r, ChampionModel.box(0.15, 0.02, 0.22), towel, Vector3(0.13, 0.41, 0))
	SkinProps._part(r, ChampionModel.box(0.02, 0.24, 0.22), towel, Vector3(0.215, 0.3, 0), Vector3(0, 0, 4))
	SkinProps._part(r, ChampionModel.box(0.024, 0.02, 0.222), SkinProps._paint("3E78C8"), Vector3(0.222, 0.215, 0), Vector3(0, 0, 4))
