extends RefCounted
## What Smoke And Mirrors brings out (SkinProps): a top hat big enough to stand
## in, brim on the floor and open below, and his cane lying loose. The cane
## lies along X with its middle at the root, so it rolls about X.

const PARTS := {"hat": [], "cane": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "hat":
		var felt := SkinProps._paint("2A1A52")
		felt.cull_mode = BaseMaterial3D.CULL_DISABLED
		var gold := SkinProps._paint("C9A04A", true)
		var tall := ChampionModel.cyl(0.62, 0.54, 1.44, 36)
		tall.cap_bottom = false
		SkinProps._part(r, tall, felt, Vector3(0, 0.76, 0))
		SkinProps._part(r, ChampionModel.torus(0.53, 0.8, 40), felt, Vector3(0, 0.045, 0), Vector3.ZERO, Vector3(1, 0.24, 1))
		SkinProps._part(r, ChampionModel.torus(0.775, 0.805, 40), gold, Vector3(0, 0.05, 0))
		SkinProps._part(r, ChampionModel.torus(0.6, 0.63, 36), gold, Vector3(0, 1.48, 0))
		var band := ChampionModel.cyl(0.562, 0.556, 0.15, 36)
		band.cap_top = false
		band.cap_bottom = false
		SkinProps._part(r, band, m.mat_team, Vector3(0, 0.2, 0))
		# A card tucked in the band.
		var card := SkinProps._pivot(r, "card", Vector3(-0.2, 0.36, 0.55))
		card.rotation_degrees = Vector3(0, -20, 12)
		SkinProps._part(card, ChampionModel.box(0.2, 0.29, 0.012), SkinProps._paint("F2EEE4"))
		SkinProps._part(card, ChampionModel.box(0.075, 0.075, 0.006), SkinProps._flat("6B3FC4"), Vector3(0, 0, 0.008), Vector3(0, 0, 45))
	else:
		var side := Vector3(0, 0, 90)
		SkinProps._part(r, ChampionModel.cyl(0.0125, 0.0125, 0.74, 10), SkinProps._paint("17131F"), Vector3(0, 0.033, 0), side)
		SkinProps._part(r, ChampionModel.cyl(0.015, 0.015, 0.07, 10), SkinProps._paint("F2EEE4"), Vector3(-0.35, 0.033, 0), side)
		SkinProps._part(r, ChampionModel.cyl(0.016, 0.016, 0.06, 10), SkinProps._paint("C9A04A", true), Vector3(0.34, 0.033, 0), side)
		SkinProps._part(r, ChampionModel.sphere(0.033, 14), SkinProps._glow("D9B0FF", 1.6), Vector3(0.39, 0.033, 0))
