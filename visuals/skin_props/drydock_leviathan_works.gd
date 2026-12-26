extends RefCounted
## What Leviathan Works brings out (SkinProps): the small steel whale that comes
## for him, and the round of sea it dives into.

## The whale stands for itself, nose along +Z, its middle at its own origin;
## tail beats by rotation.x.
const PARTS := {"whale": ["tail"], "water": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "water":
		SkinProps._part(r, ChampionModel.cyl(1.0, 1.06, 0.04, 40), SkinProps._ghost("0F4468", 0.82), Vector3(0, 0.025, 0))
		for ring: float in [0.98, 0.70, 0.40]:
			SkinProps._part(r, ChampionModel.torus(ring - 0.02, ring + 0.02, 40), SkinProps._glow("BFF4FA", 0.7), Vector3(0, 0.047, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
		SkinProps._part(r, ChampionModel.torus(1.04, 1.08, 40), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
		return
	var steel := SkinProps._paint("2C6E9E", true)
	var pale := SkinProps._paint("E6EDE6")
	var brass := SkinProps._paint("D8A544", true)
	SkinProps._part(r, ChampionModel.sphere(1.0, 20), steel, Vector3(0, 0, 0.04), Vector3.ZERO, Vector3(0.125, 0.12, 0.31))
	SkinProps._part(r, ChampionModel.sphere(1.0, 18), pale, Vector3(0, -0.022, 0.07), Vector3.ZERO, Vector3(0.112, 0.106, 0.27))
	SkinProps._part(r, ChampionModel.prism(0.11, 0.075, 0.022), steel, Vector3(0, 0.135, -0.06), Vector3(0, 90, 0))
	for z: float in [-0.10, 0.04, 0.18]:
		var wide := 0.127 * sqrt(1.0 - pow(absf(z - 0.04) / 0.31, 2.0))
		SkinProps._part(r, ChampionModel.torus(wide - 0.004, wide + 0.008, 24), brass, Vector3(0, 0, z), Vector3(90, 0, 0), Vector3(1, 1, 0.96))
	for s: float in [1.0, -1.0]:
		for z: float in [-0.03, 0.11]:
			SkinProps._part(r, ChampionModel.sphere(0.022, 10), m.mat_team, Vector3(0.118 * s, 0.022, z), Vector3.ZERO, Vector3(0.5, 1, 1))
		SkinProps._part(r, ChampionModel.sphere(0.016, 8), SkinProps._glow("FFE9A8", 1.2), Vector3(0.082 * s, 0.0, 0.262))
		var fin := SkinProps._part(r, ChampionModel.box(0.20, 0.016, 0.075), steel, Vector3(0.185 * s, -0.055, 0.07), Vector3(0, 28 * s, -22 * s))
		fin.name = "Fin%s" % ("L" if s > 0 else "R")
	var tail := SkinProps._pivot(r, "tail", Vector3(0, 0, -0.22))
	SkinProps._part(tail, ChampionModel.cyl(0.026, 0.072, 0.20, 12), steel, Vector3(0, 0, -0.08), Vector3(-90, 0, 0))
	SkinProps._part(tail, ChampionModel.torus(0.034, 0.050, 16), m.mat_team, Vector3(0, 0, -0.12), Vector3(90, 0, 0))
	for s: float in [1.0, -1.0]:
		SkinProps._part(tail, ChampionModel.prism(0.10, 0.19, 0.018), steel, Vector3(0.085 * s, 0, -0.21), Vector3(-90, 0, 62 * s))
