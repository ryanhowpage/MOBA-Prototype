extends RefCounted
## What Chain Reaction brings out for its recall and death (SkinProps): the one
## loose bolt it all started with, 0.2 m long. Its middle is the prop's own
## place, its head up and its thread down, so it turns and rolls round itself.

const PARTS := {"bolt": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var steel := SkinProps._paint("E8D9B4", true)
	_hex(r, 0.075, 0.055, steel, 0.068)
	_hex(r, 0.058, 0.012, SkinProps._glow("FFC46A", 1.4), 0.1)
	SkinProps._part(r, ChampionModel.cyl(0.082, 0.082, 0.012, 20), steel, Vector3(0, 0.036, 0))
	SkinProps._part(r, ChampionModel.cyl(0.034, 0.03, 0.14, 14), SkinProps._paint("8A7A5E", true), Vector3(0, -0.035, 0))
	for i in 5:
		SkinProps._part(r, ChampionModel.torus(0.03, 0.044, 16), m.mat_team if i % 2 == 0 else steel, Vector3(0, 0.012 - 0.025 * i, 0), Vector3(7, 0, 0))


static func _hex(r: Node3D, wide: float, tall: float, mat: Material, y: float) -> void:
	SkinProps._part(r, ChampionModel.cyl(wide, wide, tall, 6), mat, Vector3(0, y, 0))
