extends RefCounted
## What Longbow brings out for her recall and death (SkinProps).

## arrow: one very long arrow, 2.2 m, that she rides. It rests upright with its
## fletching at the floor and its head at the top; arrow/shaft holds all of it
## and turns about the middle, 1.1 m up (rotation.x 90 lays it along +Z).
const PARTS := {"arrow": ["shaft"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var shaft := SkinProps._pivot(r, "shaft", Vector3(0, 1.1, 0))
	var wood := SkinProps._paint("C9A070")
	var steel := SkinProps._paint("E4E8EE", true)
	var gold := SkinProps._paint("D8B060", true)
	SkinProps._part(shaft, ChampionModel.cyl(0.035, 0.035, 1.86, 10), wood, Vector3(0, -0.1, 0))
	SkinProps._part(shaft, ChampionModel.cyl(0.046, 0.05, 0.08, 10), gold, Vector3(0, -1.06, 0))
	SkinProps._part(shaft, ChampionModel.cyl(0.052, 0.052, 0.05, 12), m.mat_team, Vector3(0, -0.4, 0))
	SkinProps._part(shaft, ChampionModel.cyl(0.052, 0.052, 0.05, 12), m.mat_team, Vector3(0, 0.66, 0))
	SkinProps._part(shaft, ChampionModel.cyl(0.05, 0.05, 0.06, 10), gold, Vector3(0, 0.76, 0))
	var head := SkinProps._slab([[0.0, 0.36], [-0.13, -0.02], [-0.05, 0.03], [0.05, 0.03], [0.13, -0.02]], 1.0, 0.03)
	var vane := SkinProps._slab([[0.02, 0.0], [0.17, -0.08], [0.17, 0.3], [0.02, 0.5]], 1.0, 0.014)
	for i in 2:
		SkinProps._part(shaft, head, steel, Vector3(0, 0.76, 0), Vector3(0, 90 * i, 0))
	SkinProps._part(shaft, SkinProps._gem(0.05, 8), SkinProps._glow("FF6A50", 1.6), Vector3(0, 0.9, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
	for i in 3:
		SkinProps._part(shaft, vane, SkinProps._paint("E8503C" if i > 0 else "FFE9DC"), Vector3(0, -1.0, 0), Vector3(0, 120 * i, 0))
