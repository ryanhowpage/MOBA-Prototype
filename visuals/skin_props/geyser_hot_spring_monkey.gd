extends RefCounted
## Hot Spring Monkey's last bubble (SkinProps): it comes up where he went under.

const PARTS := {"bubble": []}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.sphere(0.16, 20), SkinProps._ghost("CFF6FF", 0.24))
	SkinProps._part(r, ChampionModel.torus(0.146, 0.16, 28), SkinProps._ghost("FFFFFF", 0.5), Vector3.ZERO, Vector3(55, 20, 0))
	SkinProps._part(r, ChampionModel.sphere(0.03, 8), SkinProps._flat("FFFFFF"), Vector3(-0.07, 0.09, 0.09), Vector3(0, 0, 35), Vector3(1.5, 0.8, 0.6))
	SkinProps._part(r, ChampionModel.sphere(0.012, 6), SkinProps._flat("FFFFFF"), Vector3(-0.02, 0.115, 0.1))
