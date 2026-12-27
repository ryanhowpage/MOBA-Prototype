extends RefCounted
## What is left of Wish when he folds up (SkinProps): a paper star, 0.3 m
## across, its middle on its own place, standing up and facing +Z.

const PARTS := {"star": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint("FFD23F")
	var fold := SkinProps._paint("FFB43A")
	var rim: Array[Vector2] = []
	for i in 10:
		var a := TAU * i / 10.0
		rim.append(Vector2(sin(a), cos(a)) * (0.15 if i % 2 == 0 else 0.075))
	# Ten folds, light and dark by turns.
	for i in 10:
		SkinProps._part(r, SkinProps._slab([[0.0, 0.0], [rim[(i + 1) % 10].x, rim[(i + 1) % 10].y], [rim[i].x, rim[i].y]], 1.0, 0.035), gold if i % 2 == 0 else fold)
		var mid := (rim[i] + rim[(i + 1) % 10]) * 0.5
		var along := rim[(i + 1) % 10] - rim[i]
		SkinProps._part(r, ChampionModel.cyl(0.006, 0.006, along.length(), 5), m.mat_team, Vector3(mid.x, mid.y, 0), Vector3(0, 0, rad_to_deg(along.angle()) - 90.0))
