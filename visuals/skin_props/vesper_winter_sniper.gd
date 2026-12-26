extends RefCounted
## Winter Sniper's snow (SkinProps): a long low mound over Vesper and the rifle.

const PARTS := {"snow": []}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	# 0.8 m wide and 1.1 m long, along the way she faces.
	var snow := SkinProps._paint("F6FAFF")
	SkinProps._part(r, ChampionModel.sphere(1.0, 24), snow, Vector3(0, 0.03, -0.1), Vector3.ZERO, Vector3(0.38, 0.33, 0.44))
	SkinProps._part(r, ChampionModel.sphere(1.0, 20), snow, Vector3(0.05, 0.02, 0.22), Vector3.ZERO, Vector3(0.28, 0.24, 0.36))
	SkinProps._part(r, ChampionModel.sphere(1.0, 20), snow, Vector3(-0.14, 0.01, -0.3), Vector3.ZERO, Vector3(0.26, 0.2, 0.28))
	SkinProps._part(r, ChampionModel.sphere(1.0, 24), SkinProps._paint("DCE9F8"), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(0.5, 0.09, 0.66))
