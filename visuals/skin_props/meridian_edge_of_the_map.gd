extends RefCounted
## Edge Of The Map's paper (SkinProps): the map Meridian rolls themselves up
## in, and the blank page that is left of them.

const PARTS := {"map": ["roll_l", "roll_r"], "page": []}


## `map` stands upright behind the model, 1.7 m high and 1.6 m wide, its face
## to +Z. `roll_l` and `roll_r` slide in to x = 0. `page` lies flat, 0.5 m.
static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var paper := SkinProps._paint("F3E3B4")
	var ink := SkinProps._paint("1E2A6A")
	if id == "page":
		SkinProps._part(r, ChampionModel.box(0.38, 0.008, 0.5), paper, Vector3(0, 0.004, 0))
		SkinProps._part(r, ChampionModel.box(0.38, 0.009, 0.02), m.mat_team, Vector3(0, 0.005, 0.24))
		return
	var brown := SkinProps._paint("C9A25A")
	var z := -0.42
	SkinProps._part(r, ChampionModel.box(1.5, 1.6, 0.012), paper, Vector3(0, 0.9, z))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(1.44, 0.02, 0.016), brown, Vector3(0, 0.9 + 0.76 * s, z))
	# Coasts as short ink strokes, a route, and a compass rose in the corner.
	var coast := [Vector2(-0.62, 0.5), Vector2(-0.42, 0.56), Vector2(-0.3, 0.42), Vector2(-0.38, 0.22), Vector2(-0.56, 0.12), Vector2(-0.6, -0.1), Vector2(-0.44, -0.24), Vector2(-0.5, -0.46), Vector2(-0.3, -0.6)]
	_stroke(r, coast, ink, 0.016, z)
	_stroke(r, [Vector2(0.6, 0.6), Vector2(0.44, 0.48), Vector2(0.5, 0.3), Vector2(0.34, 0.14), Vector2(0.46, -0.04), Vector2(0.62, -0.1)], ink, 0.016, z)
	for i in 9:
		SkinProps._part(r, ChampionModel.box(0.045, 0.014, 0.006), SkinProps._paint("2F4FA8"), Vector3(-0.3 + 0.085 * i, 1.0 - 0.3 * sin(i * 0.5) + 0.05 * i, z + 0.01), Vector3(0, 0, -25 + 14 * i))
	for i in 8:
		var long := 0.15 if i % 2 == 0 else 0.09
		var a := TAU * i / 8.0
		SkinProps._part(r, ChampionModel.box(0.02, long, 0.006), ink if i % 2 == 0 else brown, Vector3(0.46 + sin(a) * long * 0.5, 0.4 + cos(a) * long * 0.5, z + 0.01), Vector3(0, 0, -rad_to_deg(a)))
	for s: float in [-1.0, 1.0]:
		var roll := SkinProps._pivot(r, "roll_l" if s > 0.0 else "roll_r", Vector3(0.76 * s, 0.9, z + 0.05))
		SkinProps._part(roll, ChampionModel.cyl(0.055, 0.055, 1.6, 16), paper)
		SkinProps._part(roll, ChampionModel.cyl(0.022, 0.022, 1.76, 10), SkinProps._paint("7A4526"))
		for y: float in [-0.84, 0.84]:
			SkinProps._part(roll, ChampionModel.cyl(0.036, 0.036, 0.05, 12), m.mat_team, Vector3(0, y, 0))
		SkinProps._part(roll, ChampionModel.cyl(0.058, 0.058, 0.05, 16), m.mat_team)


static func _stroke(r: Node3D, pts: Array, mat: Material, wide: float, z: float) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		SkinProps._part(r, ChampionModel.box(wide, a.distance_to(b) + wide * 0.6, 0.006), mat, Vector3((a.x + b.x) * 0.5, 0.9 + (a.y + b.y) * 0.5, z + 0.01), Vector3(0, 0, -rad_to_deg(atan2(b.x - a.x, b.y - a.y))))
