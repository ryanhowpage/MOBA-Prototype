extends RefCounted
## Ice Palace's snow globe (SkinProps): it closes round Albedo as he recalls.

const PARTS := {"globe": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	# Clear glass, with a bright line where it meets the light.
	SkinProps._part(r, ChampionModel.sphere(1.15, 32), SkinProps._ghost("DDF4FF", 0.1), Vector3(0, 1.0, 0))
	for shine: Array in [[-38.0, 1.12, 0.5], [-52.0, 1.12, 0.26]]:
		var arc := SkinProps._part(r, ChampionModel.box(0.035, shine[2], 0.012), SkinProps._ghost("FFFFFF", 0.55), Vector3(0, 1.0, 0) + Vector3(sin(deg_to_rad(shine[0])) * 0.86, 0.72, cos(deg_to_rad(shine[0])) * 0.86) * 1.0)
		arc.rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(shine[0]), 0)
	# The base ring: white, with the team's light all the way round.
	SkinProps._part(r, ChampionModel.cyl(0.74, 0.86, 0.12, 28), SkinProps._paint("F4FAFF"), Vector3(0, 0.06, 0))
	SkinProps._part(r, ChampionModel.torus(0.8, 0.87, 32), m.mat_team, Vector3(0, 0.1, 0))
	SkinProps._heap(r, SkinProps._paint("E8F4FF"), 0.66, 0.2)
	# Snowflakes hang still in it.
	for i in 14:
		var a := TAU * i / 14.0 * 5.0
		var h := 0.42 + 1.36 * SkinProps._dice(i)
		var wide := sqrt(maxf(0.1, 1.0 - pow((h - 1.0) / 1.15, 2.0))) * 0.98
		var flake := SkinProps._pivot(r, "flake%d" % i, Vector3(cos(a) * wide, h, sin(a) * wide))
		flake.rotation = Vector3(SkinProps._dice(i + 20) * 2.0, a, 0)
		for k in 3:
			SkinProps._part(flake, ChampionModel.box(0.075, 0.011, 0.008), SkinProps._flat("FFFFFF"), Vector3.ZERO, Vector3(0, 0, 60 * k))
