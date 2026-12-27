extends RefCounted
## What Last Light brings out (SkinProps): a small lighthouse lamp on a low
## foot, with a beam that turns round it.

## beam turns by rotation.y, pointing along +Z at rest. It sits at the lamp.
const PARTS := {"lamp": ["beam"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var white := SkinProps._paint("FBF7EC")
	var red := SkinProps._paint("E0483C")
	var brass := SkinProps._paint("E0AC44", true)
	SkinProps._part(r, ChampionModel.cyl(0.115, 0.145, 0.07, 14), white, Vector3(0, 0.035, 0))
	SkinProps._part(r, ChampionModel.torus(0.118, 0.140, 24), m.mat_team, Vector3(0, 0.075, 0))
	SkinProps._part(r, ChampionModel.cyl(0.095, 0.11, 0.06, 14), red, Vector3(0, 0.105, 0))
	SkinProps._part(r, ChampionModel.cyl(0.12, 0.12, 0.016, 14), brass, Vector3(0, 0.142, 0))
	SkinProps._part(r, ChampionModel.sphere(0.055, 12), SkinProps._glow("FFE9A0", 1.6), Vector3(0, 0.23, 0), Vector3.ZERO, Vector3(1, 1.25, 1))
	SkinProps._part(r, ChampionModel.cyl(0.085, 0.085, 0.16, 8), SkinProps._ghost("FFE09A", 0.22), Vector3(0, 0.23, 0))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		SkinProps._part(r, ChampionModel.box(0.009, 0.16, 0.009), brass, Vector3(sin(a) * 0.087, 0.23, cos(a) * 0.087))
	SkinProps._part(r, ChampionModel.cyl(0.02, 0.115, 0.09, 8), red, Vector3(0, 0.355, 0))
	SkinProps._part(r, ChampionModel.sphere(0.024, 8), brass, Vector3(0, 0.415, 0))
	var beam := SkinProps._pivot(r, "beam", Vector3(0, 0.23, 0))
	SkinProps._part(beam, ChampionModel.cyl(0.13, 0.03, 1.0, 14), SkinProps._ghost("FFE9A8", 0.2), Vector3(0, 0, 0.60), Vector3(90, 0, 0))
	SkinProps._part(beam, ChampionModel.cyl(0.05, 0.014, 1.0, 10), SkinProps._ghost("FFF8DC", 0.28), Vector3(0, 0, 0.60), Vector3(90, 0, 0))
