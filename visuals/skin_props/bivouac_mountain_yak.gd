extends RefCounted
## The Mountain Yak's tea (SkinProps): a round cup, and the snow that covers
## them once they sit. The cup stands on the prop's own middle, so moving the
## prop moves the cup; the snow grows by scale.

const PARTS := {"cup": [], "snow": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "cup":
		var clay := SkinProps._paint("B8442E")
		SkinProps._part(r, ChampionModel.cyl(0.075, 0.09, 0.03, 16), SkinProps._paint("5A3A28"), Vector3(0, 0.015, 0))
		SkinProps._part(r, ChampionModel.cyl(0.115, 0.07, 0.11, 16), clay, Vector3(0, 0.085, 0))
		SkinProps._part(r, ChampionModel.torus(0.1, 0.125, 18), SkinProps._paint("E8B84A", true), Vector3(0, 0.14, 0))
		SkinProps._part(r, ChampionModel.cyl(0.104, 0.104, 0.012, 16), SkinProps._glow("FFB04A", 1.4), Vector3(0, 0.137, 0))
		for i in 8:
			var a := TAU * i / 8.0
			SkinProps._part(r, SkinProps._gem(0.018, 4), SkinProps._flat("F2E2C0"), Vector3(cos(a) * 0.1, 0.09, sin(a) * 0.1))
		return
	var white := SkinProps._paint("EAF3FA")
	SkinProps._heap(r, white, 0.55, 1.0)
	# Whose recall it is still shows once the snow has covered their own light.
	SkinProps._part(r, ChampionModel.torus(0.43, 0.47, 32), m.mat_team, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(1, 1, 0.86))
	for i in 7:
		var a := TAU * (i + 0.4 * SkinProps._dice(i)) / 7.0
		var lump := 0.2 + 0.1 * SkinProps._dice(i + 9)
		SkinProps._part(r, ChampionModel.sphere(1.0, 12), white, Vector3(cos(a) * (0.62 - lump), 0.02, sin(a) * (0.55 - lump)), Vector3.ZERO, Vector3(lump, lump * 1.1, lump))
