extends RefCounted
## What World Anchor brings out (SkinProps): an anchor on its chain with stars
## caught in it, and the dark water it goes down into.

## hook carries the anchor and its chain, at the ring; water is the round of
## sea on the floor.
const PARTS := {"anchor": ["hook", "water"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var iron := SkinProps._paint("4C6488", true)
	var edge := SkinProps._paint("B8CCE4", true)
	var star := SkinProps._glow("8FD0FF", 1.3)
	var hook := SkinProps._pivot(r, "hook", Vector3(0, 1.0, 0.55))
	SkinProps._part(hook, ChampionModel.torus(0.045, 0.072, 18), m.mat_team, Vector3.ZERO, Vector3(90, 0, 0))
	SkinProps._part(hook, ChampionModel.box(0.055, 0.72, 0.055), iron, Vector3(0, -0.42, 0))
	SkinProps._part(hook, ChampionModel.cyl(0.024, 0.024, 0.42, 8), edge, Vector3(0, -0.16, 0), Vector3(0, 0, 90))
	# The arms: a bow of short bars.
	for s: float in [1.0, -1.0]:
		for i in 4:
			var a := deg_to_rad(12.0 + 22.0 * i)
			SkinProps._part(hook, ChampionModel.box(0.118, 0.062 - 0.008 * i, 0.050), iron, Vector3(sin(a) * 0.30 * s, -0.50 - cos(a) * 0.30, 0), Vector3(0, 0, rad_to_deg(a) * s))
		SkinProps._part(hook, ChampionModel.prism(0.12, 0.15, 0.035), edge, Vector3(0.305 * s, -0.42, 0), Vector3(0, 0, 6 * s))
		SkinProps._part(hook, SkinProps._gem(0.032, 4), star, Vector3(0.215 * s, -0.16, 0))
		SkinProps._part(hook, SkinProps._gem(0.036, 4), star, Vector3(0.205 * s, -0.715, 0.04))
	SkinProps._part(hook, SkinProps._gem(0.058, 4), star, Vector3(0, -0.80, 0.04), Vector3.ZERO, Vector3(0.7, 1.2, 0.7))
	SkinProps._part(hook, SkinProps._gem(0.034, 4), star, Vector3(0, -0.40, 0.04))
	for i in 5:
		SkinProps._part(hook, ChampionModel.torus(0.022, 0.038, 12), edge, Vector3(0, 0.085 + 0.078 * i, 0), Vector3(90, 90 * (i % 2) + 20, 0), Vector3(1, 1, 1.55))
	var water := SkinProps._pivot(r, "water", Vector3.ZERO)
	SkinProps._part(water, ChampionModel.cyl(0.9, 0.96, 0.04, 40), SkinProps._ghost("0C1E48", 0.88), Vector3(0, 0.025, 0))
	SkinProps._part(water, ChampionModel.torus(0.86, 0.90, 40), SkinProps._glow("6FB8FF", 0.8), Vector3(0, 0.046, 0), Vector3.ZERO, Vector3(1, 0.35, 1))
	SkinProps._part(water, ChampionModel.torus(0.94, 0.98, 40), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	for i in 9:
		var a := i * 2.4
		SkinProps._part(water, SkinProps._gem(0.016 + 0.012 * SkinProps._dice(i), 4), star, Vector3(cos(a), 0, sin(a)) * (0.15 + 0.62 * SkinProps._dice(i + 9)) + Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
