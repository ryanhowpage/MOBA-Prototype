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
	# Cold ash fills the bowl up to its rim, so the team light is only an edge.
	SkinProps._part(r, ChampionModel.cyl(0.46, 0.47, 0.03, 24), SkinProps._flat("1D1714"), Vector3(0, 0.497, 0))
	for i in 8:
		# Laurel leaves in relief round the bowl.
		var a := TAU * (i + 0.5) / 8.0
		SkinProps._part(r, ChampionModel.sphere(0.05, 8), SkinProps._paint("FFD36A", true), Vector3(sin(a) * 0.43, 0.41, cos(a) * 0.43), Vector3(0, rad_to_deg(a), 0), Vector3(1.3, 0.7, 0.35))
	var coals := SkinProps._pivot(r, "coals", Vector3(0, 0.505, 0))
	# Black coals lying close, with the fire showing in the cracks between them.
	SkinProps._part(coals, ChampionModel.cyl(0.41, 0.41, 0.012, 24), SkinProps._glow("F08A1E", 1.3), Vector3(0, 0.012, 0))
	var coal := SkinProps._paint("4A3E37")
	var ash := SkinProps._paint("6B5C50")
	for row in range(-2, 3):
		for k in 5 - absi(row):
			var n := row * 5 + k + 12
			var x := (k - (4 - absi(row)) * 0.5) * 0.182 + 0.026 * sin(n * 2.3)
			var z := row * 0.158 + 0.026 * cos(n * 3.7)
			var big := 1.25 + 0.16 * sin(n * 5.1)
			SkinProps._part(coals, ChampionModel.sphere(0.088, 5 + n % 3), ash if n % 3 == 0 else coal, Vector3(x, 0.014, z), Vector3(0, n * 47, 0), Vector3(big, 0.85, big * (0.86 + 0.14 * (n % 2))))
