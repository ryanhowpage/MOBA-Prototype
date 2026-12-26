extends RefCounted
## What Sun And Moon Dance leaves behind on her death (SkinProps): one round
## gold bell that rolls a small circle. Its middle is the prop's origin, so
## turn it freely and lift it by its radius, 0.04.

const PARTS := {"bell": []}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	var gold := SkinProps._paint("E6B24A", true)
	SkinProps._part(r, ChampionModel.sphere(0.04, 14), gold)
	SkinProps._part(r, ChampionModel.torus(0.036, 0.045, 16), gold)
	SkinProps._part(r, ChampionModel.torus(0.008, 0.015, 10), gold, Vector3(0, 0.05, 0), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.box(0.058, 0.009, 0.012), SkinProps._paint("3A2208"), Vector3(0, -0.034, 0))
