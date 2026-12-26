extends RefCounted
## Owl Strike's feather (SkinProps): it floats down late, after he has fallen.

## Its middle is at the prop's own origin, so it turns and rocks in place; the
## quill lies along Z. Lift it to where it should start and let it fall.
const PARTS := {"feather": []}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	var edge := [[-0.012, -0.10], [0.012, -0.10], [0.032, -0.05], [0.037, 0.05], [0.026, 0.14], [0.0, 0.175], [-0.026, 0.14], [-0.037, 0.05], [-0.032, -0.05]]
	SkinProps._part(r, SkinProps._slab(edge, 1.0, 0.006), SkinProps._paint("FFF3DC"), Vector3.ZERO, Vector3(90, 0, 0))
	for z: float in [-0.02, 0.05, 0.115]:  # the bars of a barn owl
		var wide := 0.07 if z < 0.1 else 0.052
		SkinProps._part(r, ChampionModel.box(wide, 0.008, 0.016), SkinProps._paint("B98550"), Vector3(0, 0, z))
	SkinProps._part(r, ChampionModel.box(0.006, 0.012, 0.33), SkinProps._paint("FFFFFF"), Vector3(0, 0.001, -0.01))
