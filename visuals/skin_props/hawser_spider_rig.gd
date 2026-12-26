extends RefCounted
## What Spider Rig brings out (SkinProps): one straight thread of silver. Its
## origin is the top end, 5 m up, so scale.y lets it down to the floor.

const PARTS := {"thread": ["line"]}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	var line := SkinProps._pivot(r, "line", Vector3(0, 5.0, 0))
	SkinProps._part(line, ChampionModel.cyl(0.007, 0.007, 5.0, 6), SkinProps._glow("EAF0FF", 1.1), Vector3(0, -2.5, 0))
	for i in 9:
		SkinProps._part(line, SkinProps._gem(0.016, 6), SkinProps._glow("FFFFFF", 1.8), Vector3(0, -0.35 - 0.55 * i, 0))
