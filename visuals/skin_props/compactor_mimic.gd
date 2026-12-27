extends RefCounted
## The Mimic's pile of coins (SkinProps): an ordinary chest sits on it. The
## `lid` pivot is a small jewel box half buried in front, its lid hinged at the
## back (rotation.x -1.1 opens it). Scale the root from 0.05 to 1 to spread it.

const PARTS := {"dungeon": ["lid"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold: Array[Material] = [SkinProps._paint("FFC93C", true), SkinProps._paint("F2A92A", true), SkinProps._paint("FFDD6E", true)]
	SkinProps._part(r, ChampionModel.cyl(0.42, 0.8, 0.08, 28), SkinProps._paint("E0A02E", true), Vector3(0, 0.04, 0))
	SkinProps._part(r, ChampionModel.torus(0.79, 0.83, 40), m.mat_team, Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	var flat := ChampionModel.cyl(0.068, 0.068, 0.016, 10)
	for i in 120:
		var q := sqrt((i + 0.5) / 120.0)
		var a := i * 2.39996
		var lean := Vector3(SkinProps._dice(i) * 40.0 - 20.0, a * 57.0, SkinProps._dice(i + 90) * 40.0 - 20.0)
		SkinProps._part(r, flat, gold[i % 3], Vector3(sin(a) * q * 0.77, 0.09 - 0.074 * smoothstep(0.5, 1.0, q) + 0.02 * SkinProps._dice(i + 50), cos(a) * q * 0.77), lean)
	# A cup and a crown, half buried.
	var cup := Vector3(-0.52, 0.06, 0.34)
	SkinProps._part(r, ChampionModel.cyl(0.075, 0.04, 0.11, 14), gold[2], cup + Vector3(0, 0.1, 0), Vector3(18, 0, 24))
	SkinProps._part(r, ChampionModel.cyl(0.016, 0.024, 0.1, 8), gold[1], cup + Vector3(0.03, 0.01, -0.02), Vector3(18, 0, 24))
	var crown := SkinProps._pivot(r, "crown", Vector3(0.5, 0.07, 0.38))
	crown.rotation_degrees = Vector3(-20, 0, -16)
	SkinProps._part(crown, ChampionModel.cyl(0.1, 0.095, 0.05, 16), gold[0], Vector3(0, 0.02, 0))
	for i in 5:
		var a := TAU * i / 5.0
		SkinProps._part(crown, ChampionModel.cyl(0.0, 0.03, 0.08, 5), gold[0], Vector3(sin(a) * 0.09, 0.08, cos(a) * 0.09))
		SkinProps._part(crown, ChampionModel.sphere(0.014, 8), SkinProps._paint("E84FA8"), Vector3(sin(a) * 0.09, 0.125, cos(a) * 0.09))
	# The jewel box.
	SkinProps._part(r, ChampionModel.box(0.2, 0.1, 0.14), SkinProps._paint("7A4526"), Vector3(0, 0.1, 0.62), Vector3(-8, 0, 0))
	SkinProps._part(r, ChampionModel.box(0.16, 0.02, 0.1), SkinProps._glow("FFC24A", 1.6), Vector3(0, 0.146, 0.615), Vector3(-8, 0, 0))
	var lid := SkinProps._pivot(r, "lid", Vector3(0, 0.158, 0.545))
	SkinProps._part(lid, ChampionModel.box(0.21, 0.045, 0.15), SkinProps._paint("A3663A"), Vector3(0, 0.02, 0.075))
	SkinProps._part(lid, ChampionModel.box(0.03, 0.05, 0.156), gold[0], Vector3(0, 0.02, 0.077))
