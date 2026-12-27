extends RefCounted
## Whom Twin Blades bow to (SkinProps). "twin": a flat ink figure of a duelist,
## 1.7 m, dark and see-through, 0.7 m ahead and facing them. blade_l and
## blade_r are its two swords, turning at the hands (about X to raise them).

const PARTS := {"twin": ["blade_l", "blade_r"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var at := SkinProps._pivot(r, "body", Vector3(0, 0, 0.7))
	at.rotation.y = PI
	var ink := SkinProps._ghost("1E1640", 0.72)
	var flat := Vector3(1, 1, 0.35)
	SkinProps._part(at, ChampionModel.cyl(0.13, 0.3, 0.86, 16), ink, Vector3(0, 0.5, 0), Vector3.ZERO, flat)
	SkinProps._part(at, ChampionModel.cyl(0.22, 0.14, 0.44, 16), ink, Vector3(0, 1.15, 0), Vector3.ZERO, flat)
	SkinProps._part(at, ChampionModel.sphere(0.13, 16), ink, Vector3(0, 1.54, 0), Vector3.ZERO, Vector3(0.95, 1.15, 0.5))
	SkinProps._part(at, ChampionModel.box(0.36, 0.05, 0.12), m.mat_team, Vector3(0, 0.92, 0))
	for s in [-1.0, 1.0]:
		SkinProps._part(at, ChampionModel.box(0.05, 0.014, 0.01), SkinProps._glow("FFFFFF", 1.4), Vector3(0.048 * s, 1.56, 0.066), Vector3(0, 0, 16 * s))
		SkinProps._part(at, ChampionModel.cyl(0.05, 0.12, 0.44, 12), ink, Vector3(0.27 * s, 1.1, 0.02), Vector3(0, 0, 14 * s), flat)
		var blade := SkinProps._pivot(at, "blade_l" if s > 0.0 else "blade_r", Vector3(0.33 * s, 0.86, 0.04))
		SkinProps._part(blade, ChampionModel.cyl(0.045, 0.045, 0.02, 12), SkinProps._paint("4A3F78"), Vector3.ZERO, Vector3(90, 0, 0))
		SkinProps._part(blade, ChampionModel.box(0.035, 0.012, 0.7), SkinProps._paint("2E2650" if s > 0.0 else "FFFFFF"), Vector3(0, 0, 0.38))
		SkinProps._part(blade, ChampionModel.box(0.008, 0.016, 0.7), SkinProps._glow("D9CCFF", 1.0), Vector3(0.02, 0, 0.38))
