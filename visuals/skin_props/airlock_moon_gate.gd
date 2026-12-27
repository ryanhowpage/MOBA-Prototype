extends RefCounted
## What Moon Gate brings out for its recall (SkinProps): `gate`, a round stone
## gate standing on the floor with a garden's night behind it, facing +Z. The
## opening is 1.42 m wide, its middle 0.95 m up. `moon` slides on its local X
## behind the front rim: 0 shuts the gate, 0.75 with scale.x near 0 is out of
## the way at the left edge.

const PARTS := {"gate": ["moon"]}
const MID := 0.95


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var pale := SkinProps._paint("CFCDC4")
	var shade := SkinProps._paint("A9A9A4")
	var tile := SkinProps._paint("2C2D38")
	var gold := SkinProps._paint("D9A84E", true)
	var bark := SkinProps._paint("3A2A2C")
	var petal := SkinProps._paint("F4C6D4")
	for i in 20:
		var a := TAU * i / 20.0
		SkinProps._part(r, ChampionModel.box(0.225, 0.20, 0.20), pale if i % 2 == 0 else shade, Vector3(sin(a) * 0.825, MID + cos(a) * 0.825, 0), Vector3(0, 0, -rad_to_deg(a)))
	# Dark round tiles along the top, their ends in gold.
	for i in 11:
		var a := deg_to_rad(-60.0 + 12.0 * i)
		SkinProps._part(r, ChampionModel.box(0.13, 0.05, 0.27), tile, Vector3(sin(a) * 0.925, MID + cos(a) * 0.925, 0), Vector3(0, 0, -rad_to_deg(a)))
		SkinProps._part(r, ChampionModel.cyl(0.03, 0.03, 0.28, 8), gold, Vector3(sin(a) * 0.93, MID + cos(a) * 0.93, 0), Vector3(90, 0, 0))
	# Its team shows round the opening, from both sides.
	for z: float in [0.105, -0.105]:
		SkinProps._part(r, ChampionModel.torus(0.715, 0.74, 36), m.mat_team, Vector3(0, MID, z), Vector3(90, 0, 0))
	# The garden at night: a deep sky, stars, a pine and stepping stones.
	SkinProps._part(r, ChampionModel.cyl(0.72, 0.72, 0.01, 36), SkinProps._flat("1D1E46"), Vector3(0, MID, -0.075), Vector3(90, 0, 0))
	var star := SkinProps._flat("FFF1C4")
	for i in 12:
		var a := TAU * SkinProps._dice(i)
		var d := 0.22 + 0.42 * SkinProps._dice(i + 40)
		SkinProps._part(r, ChampionModel.sphere(0.010 + 0.006 * SkinProps._dice(i + 80), 6), star, Vector3(sin(a) * d, MID + 0.1 + absf(cos(a)) * d * 0.8, -0.065))
	var leaf := SkinProps._flat("0F1130")
	for at: Array in [[-0.42, 0.52, 0.30], [-0.30, 0.72, 0.22], [-0.44, 0.88, 0.17]]:
		SkinProps._part(r, ChampionModel.sphere(1.0, 14), leaf, Vector3(at[0], at[1], -0.06), Vector3.ZERO, Vector3(at[2], at[2] * 0.36, 0.006))
	SkinProps._part(r, ChampionModel.box(0.05, 0.6, 0.008), leaf, Vector3(-0.40, 0.56, -0.062), Vector3(0, 0, -8))
	for i in 3:
		SkinProps._part(r, ChampionModel.cyl(0.13 - 0.02 * i, 0.14 - 0.02 * i, 0.02, 12), pale, Vector3(0.05 * (i % 2), 0.012, 0.22 + 0.27 * i), Vector3.ZERO, Vector3(1.3, 1, 0.8))
	# A plum branch over the right shoulder of the stone.
	SkinProps._part(r, ChampionModel.cyl(0.012, 0.022, 0.62, 7), bark, Vector3(0.52, MID + 0.52, 0.13), Vector3(0, 0, 58))
	SkinProps._part(r, ChampionModel.cyl(0.007, 0.012, 0.26, 6), bark, Vector3(0.40, MID + 0.66, 0.13), Vector3(0, 0, 15))
	for at: Array in [[0.28, 0.67], [0.40, 0.79], [0.50, 0.55], [0.63, 0.46], [0.36, 0.60], [0.74, 0.37]]:
		for p in 5:
			var b := TAU * p / 5.0
			SkinProps._part(r, ChampionModel.sphere(0.022, 7), petal, Vector3(at[0] + sin(b) * 0.026, MID + at[1] + cos(b) * 0.026, 0.155), Vector3.ZERO, Vector3(1, 1, 0.5))
		SkinProps._part(r, ChampionModel.sphere(0.013, 6), gold, Vector3(at[0], MID + at[1], 0.166))
	# The moon.
	var moon := SkinProps._pivot(r, "moon", Vector3(0, MID, 0))
	SkinProps._part(moon, ChampionModel.cyl(0.715, 0.715, 0.05, 40), SkinProps._glow("F2DCA2", 0.55), Vector3.ZERO, Vector3(90, 0, 0))
	var sea := SkinProps._flat("D6BC82")
	for at: Array in [[-0.20, 0.22, 0.17], [0.16, 0.06, 0.22], [-0.10, -0.24, 0.13], [0.30, -0.28, 0.09], [0.06, 0.42, 0.08]]:
		for z: float in [0.026, -0.026]:
			SkinProps._part(moon, ChampionModel.cyl(at[2], at[2], 0.004, 16), sea, Vector3(at[0], at[1], z), Vector3(90, 0, 0), Vector3(1.25, 1, 0.8))
