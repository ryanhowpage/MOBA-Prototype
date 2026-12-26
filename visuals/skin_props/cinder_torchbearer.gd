extends RefCounted
## Torchbearer's prop (SkinProps): the great fire bowl at the end of the relay.
## She lights it and steps up into it. `coals` glow; scale them to make the fire
## take (the flames themselves are the skin's effect).

const PARTS := {"bowl": ["coals"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var bronze := SkinProps._paint("C98A3C", true)
	var pale := SkinProps._paint("F1DFAE")
	SkinProps._part(r, ChampionModel.cyl(0.30, 0.34, 0.06, 18), pale, Vector3(0, 0.03, 0))
	SkinProps._part(r, ChampionModel.cyl(0.24, 0.28, 0.06, 18), pale, Vector3(0, 0.09, 0))
	SkinProps._part(r, ChampionModel.cyl(0.10, 0.16, 0.14, 14), bronze, Vector3(0, 0.19, 0))
	SkinProps._part(r, ChampionModel.cyl(0.36, 0.12, 0.12, 20), bronze, Vector3(0, 0.31, 0))
	SkinProps._part(r, ChampionModel.cyl(0.50, 0.36, 0.11, 24), bronze, Vector3(0, 0.42, 0))
	SkinProps._part(r, ChampionModel.cyl(0.512, 0.512, 0.03, 24), m.mat_team, Vector3(0, 0.485, 0))
	for i in 8:
		# Laurel leaves in relief round the bowl.
		var a := TAU * (i + 0.5) / 8.0
		SkinProps._part(r, ChampionModel.sphere(0.05, 8), SkinProps._paint("FFD36A", true), Vector3(sin(a) * 0.43, 0.41, cos(a) * 0.43), Vector3(0, rad_to_deg(a), 0), Vector3(1.3, 0.7, 0.35))
	var coals := SkinProps._pivot(r, "coals", Vector3(0, 0.505, 0))
	SkinProps._part(coals, ChampionModel.cyl(0.46, 0.46, 0.02, 24), SkinProps._flat("5A1E0C"), Vector3(0, 0.0, 0))
	for i in 14:
		var a := i * 2.4
		var d := 0.40 * sqrt((i + 0.5) / 14.0)
		SkinProps._part(coals, ChampionModel.sphere(0.07, 6), SkinProps._glow("FF8A1E" if i % 3 else "FFD25A", 1.6), Vector3(sin(a) * d, 0.015, cos(a) * d), Vector3(0, i * 50, 0), Vector3(1.2, 0.55, 0.9))
