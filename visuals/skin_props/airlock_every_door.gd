extends RefCounted
## What Every Door brings out for its recall (SkinProps): `door`, a free
## standing front door in its frame, 1.9 m high, facing +Z, with light under it
## in the team's color. `leaf` hangs on its left edge (+X): rotation.y 1.5
## opens it toward the front, 0 shuts it. Scale the whole prop's x to fold it
## to a line.

const PARTS := {"door": ["leaf"]}
const W := 0.43  ## Half the opening.


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var cream := SkinProps._paint("F3E9D2")
	var wood := SkinProps._paint("C98A2E")
	var deep := SkinProps._paint("8E5A1E")
	var brass := SkinProps._paint("E0B257", true)
	for q: float in [1.0, -1.0]:
		SkinProps._part(r, ChampionModel.box(0.10, 1.80, 0.16), cream, Vector3((W + 0.05) * q, 0.90, 0))
		SkinProps._part(r, ChampionModel.box(0.13, 0.12, 0.19), cream, Vector3((W + 0.05) * q, 0.06, 0))
	SkinProps._part(r, ChampionModel.box(1.12, 0.11, 0.18), cream, Vector3(0, 1.80, 0))
	SkinProps._part(r, ChampionModel.box(1.22, 0.05, 0.22), cream, Vector3(0, 1.875, 0))
	SkinProps._part(r, ChampionModel.box(1.0, 0.03, 0.30), deep, Vector3(0, 0.015, 0.02))
	# Light under the door and round its edge.
	SkinProps._part(r, ChampionModel.box(W * 2.0, 0.035, 0.05), m.mat_team, Vector3(0, 0.045, 0))
	for z: float in [0.093, -0.093]:
		SkinProps._part(r, ChampionModel.box(0.70, 0.026, 0.01), m.mat_team, Vector3(0, 1.80, z))
	# What waits behind it: warm light and a far garden path of stars.
	SkinProps._part(r, ChampionModel.box(W * 2.0, 1.72, 0.01), SkinProps._glow("FFDFA0", 0.9), Vector3(0, 0.90, -0.05))
	var far := SkinProps._flat("FFFBEA")
	for i in 14:
		SkinProps._part(r, ChampionModel.sphere(0.010 + 0.008 * SkinProps._dice(i), 6), far, Vector3((SkinProps._dice(i + 9) - 0.5) * 0.74, 0.35 + 1.3 * SkinProps._dice(i + 30), -0.04))
	# The leaf: two tall panels over two short ones, a letter slot, a knob on both sides.
	var leaf := SkinProps._pivot(r, "leaf", Vector3(W, 0, 0.03))
	SkinProps._part(leaf, ChampionModel.box(W * 2.0 - 0.01, 1.66, 0.05), wood, Vector3(-W, 0.90, 0))
	for z: float in [0.028, -0.028]:
		for q: float in [1.0, -1.0]:
			SkinProps._part(leaf, ChampionModel.box(0.27, 0.62, 0.012), deep, Vector3(-W + 0.19 * q, 1.32, z))
			SkinProps._part(leaf, ChampionModel.box(0.22, 0.57, 0.016), wood, Vector3(-W + 0.19 * q, 1.32, z))
			SkinProps._part(leaf, ChampionModel.box(0.27, 0.48, 0.012), deep, Vector3(-W + 0.19 * q, 0.42, z))
			SkinProps._part(leaf, ChampionModel.box(0.22, 0.43, 0.016), wood, Vector3(-W + 0.19 * q, 0.42, z))
		SkinProps._part(leaf, ChampionModel.box(0.24, 0.055, 0.016), brass, Vector3(-W, 0.84, z))
		SkinProps._part(leaf, ChampionModel.sphere(0.038, 10), brass, Vector3(-W * 2.0 + 0.075, 0.86, z * 2.0))
		SkinProps._part(leaf, ChampionModel.cyl(0.03, 0.03, 0.02, 10), brass, Vector3(-W * 2.0 + 0.075, 0.74, z), Vector3(90, 0, 0))
	SkinProps._part(leaf, ChampionModel.torus(0.045, 0.065, 16), brass, Vector3(-W, 1.18, 0.045), Vector3(90, 0, 0))
	for y: float in [0.25, 0.90, 1.55]:
		SkinProps._part(leaf, ChampionModel.cyl(0.018, 0.018, 0.11, 8), brass, Vector3(0, y, 0.015))
