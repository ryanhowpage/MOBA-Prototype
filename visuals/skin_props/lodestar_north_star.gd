extends RefCounted
## North Star's street lamp (SkinProps). `rays` is the star at its top, eight
## long rays round the lamp's middle: scale it from nothing to open them.

const PARTS := {"post": ["rays"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var iron := SkinProps._paint("1F2A3A", true)
	var brass := SkinProps._paint("C99A45", true)
	SkinProps._part(r, ChampionModel.cyl(0.13, 0.17, 0.09, 8), iron, Vector3(0, 0.045, 0))
	SkinProps._part(r, ChampionModel.cyl(0.06, 0.11, 0.16, 8), iron, Vector3(0, 0.17, 0))
	SkinProps._part(r, ChampionModel.cyl(0.025, 0.04, 0.96, 10), iron, Vector3(0, 0.7, 0))
	SkinProps._part(r, ChampionModel.torus(0.03, 0.055, 16), brass, Vector3(0, 0.26, 0))
	SkinProps._part(r, ChampionModel.torus(0.025, 0.05, 16), brass, Vector3(0, 1.1, 0))
	SkinProps._part(r, ChampionModel.box(0.3, 0.022, 0.022), iron, Vector3(0, 1.04, 0))
	# The lantern: a small flame of a bulb behind team lit panes.
	SkinProps._part(r, ChampionModel.cyl(0.11, 0.05, 0.05, 6), iron, Vector3(0, 1.18, 0))
	SkinProps._part(r, ChampionModel.sphere(0.055, 12), SkinProps._glow("FFE0A0", 2.0), Vector3(0, 1.31, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(sin(a), 0, cos(a))
		SkinProps._part(r, ChampionModel.box(0.014, 0.25, 0.014), iron, Vector3(0, 1.32, 0) + out * 0.118, Vector3(0, rad_to_deg(a), 0))
	for y: float in [1.215, 1.425]:
		SkinProps._part(r, ChampionModel.torus(0.108, 0.13, 24), m.mat_team, Vector3(0, y, 0))
	SkinProps._part(r, ChampionModel.cyl(0.03, 0.16, 0.1, 6), iron, Vector3(0, 1.49, 0))
	SkinProps._part(r, ChampionModel.sphere(0.028, 10), brass, Vector3(0, 1.565, 0))
	var rays := SkinProps._pivot(r, "rays", Vector3(0, 1.32, 0))
	var light := SkinProps._glow("FFF0C8", 1.8)
	for i in 8:
		var tall := 0.5 if i % 2 == 0 else 0.3
		var turn := TAU * i / 8.0
		SkinProps._part(rays, ChampionModel.cyl(0.0, 0.022, tall, 4), light, Vector3(-sin(turn), cos(turn), 0) * (0.15 + tall * 0.5), Vector3(0, 0, rad_to_deg(turn)))
