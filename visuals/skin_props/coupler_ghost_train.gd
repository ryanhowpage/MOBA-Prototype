extends RefCounted
## What Ghost Train brings out for its recall (SkinProps): a tunnel mouth of
## old stone, 0.7 behind him and open toward him, with nothing in it but dark.

const PARTS := {"tunnel": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var stone := SkinProps._paint("6E7378")
	var worn := SkinProps._paint("565B62")
	var moss := SkinProps._paint("4A6A5C")
	var box := ChampionModel.box(1, 1, 1)
	var at := -0.7
	# The dark: a flat black arch, set a little back in the stone.
	var hole := [[-0.7, 0.0], [0.7, 0.0]]
	for i in 11:
		var a := PI * i / 10.0
		hole.append([cos(a) * 0.7, 1.15 + sin(a) * 0.7])
	SkinProps._part(r, SkinProps._slab(hole, 1.0, 0.04), SkinProps._flat("050709"), Vector3(0, 0, at - 0.12))
	for s: float in [-1.0, 1.0]:
		for i in 4:
			SkinProps._part(r, box, stone if i % 2 == 0 else worn, Vector3(0.79 * s, 0.145 + 0.29 * i, at), Vector3.ZERO, Vector3(0.24 if i % 2 == 0 else 0.2, 0.28, 0.32))
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		if i == 4:
			continue
		SkinProps._part(r, box, worn if i % 2 == 0 else stone, Vector3(cos(a) * 0.8, 1.15 + sin(a) * 0.8, at), Vector3(0, 0, rad_to_deg(a)), Vector3(0.22, 0.27, 0.32))
	# The keystone carries his team's light.
	SkinProps._part(r, box, stone, Vector3(0, 1.97, at + 0.01), Vector3.ZERO, Vector3(0.24, 0.3, 0.36))
	SkinProps._part(r, box, m.mat_team, Vector3(0, 1.97, at + 0.2), Vector3.ZERO, Vector3(0.12, 0.17, 0.03))
	for spot: Array in [[-0.78, 0.6, 0.2], [0.74, 1.32, 0.16], [-0.46, 1.86, 0.18], [0.8, 0.05, 0.22]]:
		SkinProps._part(r, ChampionModel.sphere(spot[2], 8), moss, Vector3(spot[0], spot[1], at + 0.12), Vector3.ZERO, Vector3(0.7, 0.35, 0.4))
	# Two rails and the sleepers under them, out to his feet.
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, box, SkinProps._paint("7A5A48", true), Vector3(0.3 * s, 0.03, at + 0.4), Vector3.ZERO, Vector3(0.05, 0.05, 1.0))
	for i in 4:
		SkinProps._part(r, box, SkinProps._paint("3E2C22"), Vector3(0, 0.012, at + 0.02 + 0.25 * i), Vector3.ZERO, Vector3(0.86, 0.024, 0.1))
