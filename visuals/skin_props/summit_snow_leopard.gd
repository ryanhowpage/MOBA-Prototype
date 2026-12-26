extends RefCounted
## Snow Leopard's snowdrift (SkinProps): it settles over the curled up leopard.

const PARTS := {"snow": []}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	# One soft hump, 0.9 m wide and 0.5 m high, with drifts at its foot.
	var snow := SkinProps._paint("F6FAFF")
	SkinProps._part(r, ChampionModel.sphere(1.0, 24), snow, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(0.45, 0.44, 0.43))
	SkinProps._part(r, ChampionModel.sphere(1.0, 20), snow, Vector3(0.2, 0.02, 0.1), Vector3.ZERO, Vector3(0.36, 0.28, 0.34))
	SkinProps._part(r, ChampionModel.sphere(1.0, 20), snow, Vector3(-0.22, 0.02, -0.04), Vector3.ZERO, Vector3(0.34, 0.24, 0.36))
	SkinProps._part(r, ChampionModel.sphere(1.0, 24), SkinProps._paint("DCE9F8"), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(0.62, 0.1, 0.56))
