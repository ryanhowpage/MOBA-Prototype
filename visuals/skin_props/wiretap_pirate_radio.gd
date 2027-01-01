extends RefCounted
## What Pirate Radio brings out for its recall (SkinProps): a ship's mast, 0.55
## in front of it to its right, with a round antenna that turns, a plain black
## flag with a radio wave and a lamp in the team's light.

const PARTS := {"mast": ["dish", "flag"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var wood := SkinProps._paint("9C5E32")
	var dark := SkinProps._paint("5E3218")
	var brass := SkinProps._paint("E8B452", true)
	var at := Vector3(-0.42, 0, 0.42)
	SkinProps._part(r, ChampionModel.cyl(0.13, 0.17, 0.09, 12), dark, at + Vector3(0, 0.045, 0))
	SkinProps._part(r, ChampionModel.cyl(0.032, 0.05, 1.8, 10), wood, at + Vector3(0, 0.95, 0))
	for y: float in [0.12, 0.7, 1.28]:
		SkinProps._part(r, ChampionModel.cyl(0.058 - 0.01 * y, 0.058 - 0.01 * y, 0.04, 12), brass, at + Vector3(0, y, 0))
	# The yard, and two stays down to the foot.
	SkinProps._part(r, ChampionModel.cyl(0.016, 0.022, 0.62, 8), wood, at + Vector3(0, 1.36, 0), Vector3(0, 0, 90))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.cyl(0.007, 0.007, 1.3, 5), SkinProps._paint("C8A66A"), at + Vector3(0.21 * s, 0.72, 0), Vector3(0, 0, 13.0 * s))
	# The team's lamp under the yard, where every side sees it.
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.05, 0.1, 10), m.mat_team, at + Vector3(0.26, 1.27, 0))
	for y: float in [1.21, 1.33]:
		SkinProps._part(r, ChampionModel.cyl(0.058, 0.058, 0.02, 10), brass, at + Vector3(0.26, y, 0))
	# The antenna: a shallow bowl that looks along +Z and turns about Y.
	var dish := SkinProps._pivot(r, "dish", at + Vector3(0, 1.62, 0))
	SkinProps._part(dish, ChampionModel.cyl(0.24, 0.07, 0.09, 24), brass, Vector3(0, 0, 0.05), Vector3(68, 0, 0))
	SkinProps._part(dish, ChampionModel.torus(0.225, 0.25, 26), SkinProps._paint("F4CE74", true), Vector3(0, 0.017, 0.092), Vector3(68, 0, 0))
	SkinProps._part(dish, ChampionModel.cyl(0.2, 0.2, 0.006, 24), dark, Vector3(0, 0.018, 0.094), Vector3(68, 0, 0))
	SkinProps._part(dish, ChampionModel.cyl(0.006, 0.006, 0.2, 5), brass, Vector3(0, 0.05, 0.18), Vector3(68, 0, 0))
	SkinProps._part(dish, ChampionModel.sphere(0.024, 8), SkinProps._glow("FFD08A", 2.0), Vector3(0, 0.09, 0.27))
	# The flag flies from the top, toward -X at rest.
	var flag := SkinProps._pivot(r, "flag", at + Vector3(0, 1.83, 0))
	SkinProps._part(flag, ChampionModel.box(0.36, 0.2, 0.012), SkinProps._paint("17131C"), Vector3(-0.2, -0.02, 0))
	var white := SkinProps._flat("F6F3EC")
	for side: float in [-1.0, 1.0]:
		SkinProps._part(flag, ChampionModel.sphere(0.014, 8), white, Vector3(-0.12, -0.02, 0.008 * side), Vector3.ZERO, Vector3(1, 1, 0.3))
		for i in 3:
			for j in 5:
				var a := deg_to_rad(-44.0 + 22.0 * j)
				var far := 0.045 + 0.04 * i
				SkinProps._part(flag, ChampionModel.box(0.009, far * 0.42, 0.004), white, Vector3(-0.12 - far * cos(a), -0.02 + far * sin(a) * 0.9, 0.008 * side), Vector3(0, 0, -rad_to_deg(a)))
