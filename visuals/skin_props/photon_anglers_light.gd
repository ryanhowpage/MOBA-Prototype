extends RefCounted
## The dark water Angler's Light sinks into (SkinProps): a round of it, 1 m
## across the middle, with two pale rings.

const PARTS := {"water": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.cyl(1.0, 1.08, 0.04, 40), SkinProps._ghost("0E4A5A", 0.82), Vector3(0, 0.025, 0))
	SkinProps._part(r, ChampionModel.torus(0.97, 1.03, 40), SkinProps._glow("6AE8D8", 1.0), Vector3(0, 0.046, 0), Vector3.ZERO, Vector3(1, 0.35, 1))
	SkinProps._part(r, ChampionModel.torus(0.55, 0.58, 32), SkinProps._glow("B8FFF0", 0.8), Vector3(0, 0.047, 0), Vector3.ZERO, Vector3(1, 0.35, 1))
	SkinProps._part(r, ChampionModel.torus(1.05, 1.08, 40), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
