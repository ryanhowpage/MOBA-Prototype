extends RefCounted
## What Dragonfly leaves behind (SkinProps): two faint rings in the air, where
## the wings were a moment ago.

const PARTS := {"ripple": []}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	for i in 2:
		var ring := ChampionModel.torus([0.29, 0.17][i], [0.302, 0.18][i], 40)
		SkinProps._part(r, ring, SkinProps._ghost("BFFFEA", [0.3, 0.45][i]), Vector3(0, 1.45, -0.03 * i), Vector3(90, 0, 0))
