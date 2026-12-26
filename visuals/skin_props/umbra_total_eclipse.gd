extends RefCounted
## What Total Eclipse brings out (SkinProps). `sun`: a pale upright ring of
## light behind his head, facing +Z. `moon` is a black disc of the same size
## in front of it, over the sun at position.x 0: slide it along X.

const PARTS := {"sun": ["moon"]}
const AT := Vector3(0, 1.72, -0.45)
const R := 0.65


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.cyl(R, R, 0.012, 56), SkinProps._ghost("FFE9B0", 0.45), AT, Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.torus(R - 0.02, R + 0.025, 56), SkinProps._glow("FFF2CC", 1.8), AT, Vector3(90, 0, 0))
	for i in 24:
		var a := TAU * i / 24.0
		var ln := 0.2 if i % 3 == 0 else 0.11
		SkinProps._part(r, ChampionModel.cyl(0.0, 0.022, ln, 4), SkinProps._glow("FFF2CC", 1.4), AT + Vector3(sin(a), cos(a), 0) * (R + 0.03 + ln * 0.5), Vector3(0, 0, -rad_to_deg(a)))
	var moon := SkinProps._pivot(r, "moon", AT + Vector3(0, 0, 0.05))
	SkinProps._part(moon, ChampionModel.cyl(R, R, 0.02, 56), SkinProps._flat("06070B"), Vector3.ZERO, Vector3(90, 0, 0))
	SkinProps._part(moon, ChampionModel.torus(R - 0.012, R + 0.012, 56), m.mat_team, Vector3(0, 0, 0.004), Vector3(90, 0, 0))
