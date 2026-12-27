extends RefCounted
## What Core Breach brings out (SkinProps). `board`: her checklist on its clip
## board, held upright and facing +Z. `rings`: three ring shields at chest
## height, each on a pivot of its own, that slide over her or drop round her.

const PARTS := {"board": [], "rings": ["a", "b", "c"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "board":
		SkinProps._part(r, ChampionModel.box(0.18, 0.25, 0.014), SkinProps._paint("F6BC1E"), Vector3(0, 0.125, 0))
		SkinProps._part(r, ChampionModel.box(0.155, 0.205, 0.004), SkinProps._paint("FBFAF4"), Vector3(0, 0.112, 0.009))
		SkinProps._part(r, ChampionModel.box(0.07, 0.03, 0.022), SkinProps._paint("A9B2BC", true), Vector3(0, 0.235, 0.006))
		for i in 3:
			var y := 0.175 - 0.055 * i
			SkinProps._part(r, ChampionModel.box(0.024, 0.024, 0.004), SkinProps._paint("30353F"), Vector3(-0.055, y, 0.012))
			SkinProps._part(r, ChampionModel.box(0.075, 0.009, 0.004), SkinProps._paint("7E8894"), Vector3(0.012, y, 0.012))
			SkinProps._part(r, ChampionModel.box(0.006, 0.028, 0.004), SkinProps._glow("7FE4FF", 1.6), Vector3(-0.05, y + 0.003, 0.016), Vector3(0, 0, -38))
		return
	for i in 3:
		var p := SkinProps._pivot(r, ["a", "b", "c"][i], Vector3(0, 1.25, 0))
		var rad: float = [0.55, 0.65, 0.75][i]
		var wall := CylinderMesh.new()
		wall.top_radius = rad
		wall.bottom_radius = rad
		wall.height = 0.075
		wall.cap_top = false
		wall.cap_bottom = false
		wall.radial_segments = 48
		wall.rings = 1
		SkinProps._part(p, wall, SkinProps._ghost("8FE8FF", 0.35))
		for y: float in [-0.04, 0.04]:
			SkinProps._part(p, ChampionModel.torus(rad - 0.012, rad + 0.012, 48), SkinProps._glow("D8F8FF", 1.6), Vector3(0, y, 0))
		for k in 6:
			var a := TAU * k / 6.0
			var at := Vector3(sin(a) * rad, 0, cos(a) * rad)
			SkinProps._part(p, ChampionModel.box(0.09, 0.115, 0.035), SkinProps._paint("2A2F3C"), at, Vector3(0, rad_to_deg(a), 0))
			SkinProps._part(p, ChampionModel.box(0.06, 0.05, 0.045), m.mat_team if k % 2 == 0 else SkinProps._paint("F6BC1E"), at, Vector3(0, rad_to_deg(a), 0))
