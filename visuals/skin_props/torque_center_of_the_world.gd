extends RefCounted
## What Center Of The World digs for its recall (SkinProps).
## hole: a ring of broken ground round a dark middle, 0.8 m in radius, its cracks
## in the team's light. lid: the round plug of ground that shuts it, in place at
## position 0; hide it by scale, turn it round Y, lift it on Y.
const PARTS := {"hole": ["lid"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var dark := SkinProps._part(r, ChampionModel.cyl(0.56, 0.56, 0.012, 28), SkinProps._flat("140A06"), Vector3(0, 0.012, 0))
	dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SkinProps._part(r, ChampionModel.torus(0.5, 0.57, 32), SkinProps._glow("FFA632", 1.4), Vector3(0, 0.016, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	var paints := [SkinProps._paint("5A3A2C"), SkinProps._paint("8E6A48"), SkinProps._paint("3A2E2E")]
	# Dry grass: a bright green would read as the green team.
	var grass := SkinProps._paint("8C8448")
	for i in 16:
		var a := TAU * i / 16.0
		var tall := 0.13 + 0.09 * SkinProps._dice(i)
		var out := Vector3(sin(a), 0, cos(a))
		var turn := rad_to_deg(a)
		SkinProps._part(r, ChampionModel.box(0.25, tall, 0.17), paints[i % 3], out * (0.67 + 0.03 * SkinProps._dice(i + 30)) + Vector3(0, tall * 0.42, 0), Vector3(-16.0 - 12.0 * SkinProps._dice(i + 50), turn, 14.0 * SkinProps._dice(i + 70) - 7.0))
		if i % 3 == 0:
			SkinProps._part(r, ChampionModel.box(0.2, 0.03, 0.12), grass, out * 0.7 + Vector3(0, tall * 0.92, 0), Vector3(-16, turn, 0))
	# Cracks that run out from it.
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		SkinProps._part(r, ChampionModel.box(0.035, 0.014, 0.2), m.mat_team, out * 0.84 + Vector3(0, 0.012, 0), Vector3(0, rad_to_deg(a) + 12.0 * (1.0 if i % 2 == 0 else -1.0), 0))
	var lid := SkinProps._pivot(r, "lid", Vector3.ZERO)
	SkinProps._part(lid, ChampionModel.cyl(0.55, 0.5, 0.12, 14), paints[1], Vector3(0, 0.1, 0))
	SkinProps._part(lid, ChampionModel.cyl(0.53, 0.54, 0.05, 14), grass, Vector3(0, 0.18, 0))
	SkinProps._part(lid, ChampionModel.torus(0.545, 0.575, 28), m.mat_team, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
	# One pine and one lit window, to say how big that plug is.
	SkinProps._part(lid, ChampionModel.cyl(0.0, 0.055, 0.17, 7), SkinProps._paint("4F9E4A"), Vector3(0.2, 0.28, 0.05))
	SkinProps._part(lid, ChampionModel.box(0.08, 0.065, 0.08), SkinProps._paint("F0E6CE"), Vector3(-0.14, 0.235, 0.12))
	SkinProps._part(lid, ChampionModel.prism(0.11, 0.055, 0.1), SkinProps._paint("B5663A"), Vector3(-0.14, 0.295, 0.12))
	SkinProps._part(lid, ChampionModel.box(0.03, 0.03, 0.01), SkinProps._glow("FFD98A", 1.6), Vector3(-0.14, 0.235, 0.163))
