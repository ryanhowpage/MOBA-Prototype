extends RefCounted
## Lunar Moth's moon (SkinProps): she flies once round it and lands on its far
## side.

## The moon hangs behind her. "moon" is its middle: move or scale it to rise.
const PARTS := {"moon": ["moon"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var at := SkinProps._pivot(r, "moon", Vector3(0, 1.2, -0.9))
	# A shallow dome instead of a ball, so nothing reaches past 1.2 m.
	SkinProps._part(at, ChampionModel.sphere(1.0, 40), SkinProps._flat("CFEFDF"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.16))
	# Its seas and craters, pressed flat onto the face.
	for sea: Array in [[-0.34, 0.3, 0.3, "AEDCCB"], [0.1, 0.44, 0.2, "B8E2D2"], [0.36, 0.08, 0.27, "AEDCCB"], [-0.12, -0.22, 0.24, "B8E2D2"], [0.3, -0.48, 0.15, "AEDCCB"], [-0.52, -0.2, 0.13, "A3D3C2"], [0.62, 0.42, 0.08, "A3D3C2"], [-0.3, -0.62, 0.1, "A3D3C2"], [0.02, 0.76, 0.08, "A3D3C2"]]:
		var z := 0.16 * sqrt(maxf(1.0 - sea[0] * sea[0] - sea[1] * sea[1], 0.0))
		SkinProps._part(at, ChampionModel.sphere(1.0, 20), SkinProps._flat(sea[3]), Vector3(sea[0], sea[1], z), Vector3.ZERO, Vector3(sea[2], sea[2] * 0.92, 0.012))
	# A thin rim in her team's light: the moon stands behind her for a while.
	SkinProps._part(at, ChampionModel.torus(1.0, 1.035, 48), m.mat_team, Vector3.ZERO, Vector3(90, 0, 0))
