extends RefCounted
## What Longest Day brings out for her recall (SkinProps):
##   arc  a sun and a moon on arms of 0.85 m, both turning round a point at her
##        chest (1.25 m up). Turn "sun" and "moon" round Z: 0 points straight
##        up, +90 degrees to her right (-X), -90 to her left (+X).

const PARTS := {"arc": ["sun", "moon"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	for name: String in ["sun", "moon"]:
		var arm := SkinProps._pivot(r, name, Vector3(0, 1.25, 0.05))
		var at := SkinProps._pivot(arm, name + "_disc", Vector3(0, 0.85, 0))
		if name == "sun":
			SkinProps._part(at, ChampionModel.sphere(0.115, 18), SkinProps._glow("FFC64A", 2.4))
			for i in 12:
				var a := TAU * i / 12.0
				var long := 0.11 if i % 2 == 0 else 0.075
				SkinProps._part(at, ChampionModel.prism(0.05, long, 0.018), SkinProps._glow("FFDF8A", 1.6), Vector3(sin(a), cos(a), 0) * (0.145 + long * 0.5), Vector3(0, 0, -rad_to_deg(a)))
		else:
			SkinProps._part(at, ChampionModel.sphere(0.1, 18), SkinProps._glow("C9D2FF", 1.5))
			for c: Vector3 in [Vector3(-0.03, 0.03, 0.022), Vector3(0.035, -0.02, 0.02), Vector3(0.0, -0.05, 0.016), Vector3(0.04, 0.045, 0.014)]:
				var p := Vector3(c.x, c.y, sqrt(maxf(0.0098 - c.x * c.x - c.y * c.y, 0.0)))
				for s in [-1.0, 1.0]:
					SkinProps._part(at, ChampionModel.sphere(c.z, 8), SkinProps._paint("8F9BD8"), p * Vector3(1, 1, s), Vector3.ZERO, Vector3(1, 1, 0.35))
		SkinProps._part(at, ChampionModel.torus(0.165 if name == "moon" else 0.128, 0.176 if name == "moon" else 0.140, 28), m.mat_team, Vector3.ZERO, Vector3(90, 0, 0))
