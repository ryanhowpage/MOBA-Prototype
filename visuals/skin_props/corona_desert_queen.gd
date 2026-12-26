extends RefCounted
## What Desert Queen brings out for her recall and death (SkinProps): the gold
## shrine that closes around her, and the sand that covers her headdress.

const PARTS := {"shrine": ["door_l", "door_r"], "sand": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"shrine":
			_shrine(r, m)
		"sand":
			SkinProps._heap(r, SkinProps._paint("D9A94E"), 0.5, 0.2)
			SkinProps._heap(r, SkinProps._paint("F0CB7A"), 0.3, 0.27)


## 1.5 m wide and 2.45 m high, open in front, a sun disk on the roof. The doors
## are hinged at the front corners and shut at rotation 0; door_l opens with
## rotation.y above 0, door_r below.
static func _shrine(r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint("E3AE3E", true)
	var dark := SkinProps._paint("B07F28", true)
	var blue := SkinProps._paint("2350B8")
	var red := SkinProps._paint("C9563A")
	SkinProps._part(r, ChampionModel.box(1.6, 0.1, 1.44), dark, Vector3(0, 0.05, 0))
	SkinProps._part(r, ChampionModel.box(1.5, 0.06, 1.34), blue, Vector3(0, 0.13, 0))
	SkinProps._part(r, ChampionModel.box(1.4, 2.0, 0.06), gold, Vector3(0, 1.15, -0.6))
	for s in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(0.06, 2.0, 1.2), gold, Vector3(0.69 * s, 1.15, 0))
		# A tall blue panel on each side, and a round post on each corner.
		SkinProps._part(r, ChampionModel.box(0.02, 1.5, 0.8), blue, Vector3(0.73 * s, 1.15, 0))
		SkinProps._part(r, ChampionModel.box(0.02, 0.05, 0.84), m.mat_team, Vector3(0.745 * s, 1.45, 0))
		for z in [-0.6, 0.6]:
			SkinProps._part(r, ChampionModel.cyl(0.06, 0.075, 2.0, 10), dark, Vector3(0.7 * s, 1.15, z))
	# The roof: a flared cornice, a band of red and a low vault.
	SkinProps._part(r, ChampionModel.box(1.52, 0.1, 1.36), red, Vector3(0, 2.18, 0))
	SkinProps._part(r, ChampionModel.box(1.68, 0.08, 1.5), gold, Vector3(0, 2.27, 0))
	SkinProps._part(r, ChampionModel.cyl(0.74, 0.74, 1.4, 20), gold, Vector3(0, 2.28, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.24))
	SkinProps._part(r, ChampionModel.cyl(0.2, 0.2, 0.06, 22), dark, Vector3(0, 2.46, 0.68), Vector3(90, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.155, 0.155, 0.08, 20), SkinProps._glow("FFDF90", 1.8), Vector3(0, 2.46, 0.68), Vector3(90, 0, 0))
	for s in [-1.0, 1.0]:
		for i in 4:  # the sun's wings
			SkinProps._part(r, ChampionModel.box(0.15, 0.13 - 0.02 * i, 0.03), [gold, blue, red, gold][i], Vector3((0.26 + 0.13 * i) * s, 2.45 - 0.035 * i, 0.68), Vector3(0, 0, -14 * s))
		var door := SkinProps._pivot(r, "door_l" if s > 0.0 else "door_r", Vector3(0.68 * s, 0.16, 0.62))
		SkinProps._part(door, ChampionModel.box(0.66, 1.94, 0.05), gold, Vector3(-0.34 * s, 0.98, 0))
		for i in 3:
			SkinProps._part(door, ChampionModel.box(0.46, 0.46, 0.02), [blue, red, blue][i], Vector3(-0.35 * s, 0.38 + 0.6 * i, 0.03))
			SkinProps._part(door, SkinProps._gem(0.09, 6), SkinProps._glow("FFD27A", 1.2), Vector3(-0.35 * s, 0.38 + 0.6 * i, 0.04), Vector3.ZERO, Vector3(1, 1.3, 0.4))
		# The team light runs down the edge where the two doors meet.
		SkinProps._part(door, ChampionModel.box(0.045, 1.8, 0.03), m.mat_team, Vector3(-0.63 * s, 0.98, 0.035))
