extends RefCounted
## What Sand King brings out for her recall and death (SkinProps): the heap of
## gold sand she pours out into. Grow it by scale.

const PARTS := {"sand": []}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	# A cone with soft foot: three rings, the lightest sand on top.
	SkinProps._heap(r, SkinProps._paint("C98B40"), 0.42, 0.12)
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.34, 0.3, 20), SkinProps._paint("E2AC5A"), Vector3(0, 0.17, 0))
	SkinProps._heap(r, SkinProps._paint("EBC27A"), 0.24, 0.27)
	SkinProps._part(r, ChampionModel.sphere(0.06, 12), SkinProps._paint("FFE3A0"), Vector3(0, 0.31, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
