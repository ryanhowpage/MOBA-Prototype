extends RefCounted
## What the Drill Dragon brings out for its recall (SkinProps).
## rubble: broken stones round a dark hole, 0.95 m in radius. Grow it by scale,
## turn it round Y. stones: the ring alone, to lift or turn over the hole.
const PARTS := {"rubble": ["stones"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var hole := SkinProps._part(r, ChampionModel.cyl(0.62, 0.62, 0.012, 28), SkinProps._flat("120C08"), Vector3(0, 0.012, 0))
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Rock still hot from the drill, and the team's light under it.
	SkinProps._part(r, ChampionModel.torus(0.57, 0.63, 32), SkinProps._glow("FF8A2A", 1.3), Vector3(0, 0.015, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	SkinProps._part(r, ChampionModel.torus(0.91, 0.95, 36), m.mat_team, Vector3(0, 0.015, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	var stones := SkinProps._pivot(r, "stones", Vector3.ZERO)
	var paints := [SkinProps._paint("7A5C40"), SkinProps._paint("C09868"), SkinProps._paint("A07C52")]
	for i in 30:
		var a := TAU * i / 30.0 + SkinProps._dice(i) * 0.15
		var outer := i % 2 == 0
		var size := 0.08 + 0.06 * SkinProps._dice(i + 40)
		if not outer:
			size *= 0.75
		var far := (0.74 if outer else 0.64) + 0.06 * SkinProps._dice(i + 80)
		SkinProps._part(stones, SkinProps._gem(1.0, 5), paints[i % 3], Vector3(sin(a) * far, size * 0.55, cos(a) * far),
			Vector3(SkinProps._dice(i + 9) * 60.0 - 30.0, i * 71.0, SkinProps._dice(i + 21) * 50.0 - 25.0), Vector3(size, size * 1.25, size * 0.85))
