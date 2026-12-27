extends RefCounted
## Turtle Island's shallow water (SkinProps): it spreads out under the turtle,
## the island dives into it, and it closes. Scale the root in x and z from 0.05
## to 1 to let it spread. The foam ring swells and shrinks on its own pivot.

const PARTS := {"sea": ["foam"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.cyl(0.97, 1.0, 0.03, 40), SkinProps._ghost("2FA79A", 0.55), Vector3(0, 0.018, 0))
	SkinProps._part(r, ChampionModel.cyl(0.62, 0.7, 0.012, 32), SkinProps._ghost("8FE6D2", 0.35), Vector3(0, 0.04, 0))
	for q: Array in [[0.44, 0.012, 0.0], [0.24, 0.009, 0.05]]:
		SkinProps._part(r, ChampionModel.torus(q[0] - q[1], q[0] + q[1], 32), SkinProps._ghost("EFFFF6", 0.6), Vector3(q[2], 0.048, -q[2]), Vector3.ZERO, Vector3(1, 0.4, 1))
	var foam := SkinProps._pivot(r, "foam", Vector3(0, 0.03, 0))
	SkinProps._part(foam, ChampionModel.torus(0.945, 1.0, 40), m.mat_team, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.45, 1))
	var white := SkinProps._paint("F6FFF4")
	for i in 22:
		var a := TAU * i / 22.0 + 0.1 * SkinProps._dice(i)
		var s := 0.022 + 0.02 * SkinProps._dice(i + 40)
		SkinProps._part(foam, ChampionModel.sphere(s, 8), white, Vector3(sin(a) * 0.93, 0.004, cos(a) * 0.93), Vector3.ZERO, Vector3(1.5, 0.6, 1.1))
