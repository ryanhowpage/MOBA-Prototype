extends RefCounted
## What Guardian Angel brings out for its recall and death (SkinProps): two
## large hands of light, and the paper angel it folds into.

const Shapes := preload("res://visuals/skin_props/winter_shapes.gd")
## hands/l and /r are pivots at the wrists on the floor. At rest the hands stand
## cupped round Lumen; turn them round Z (l below 0, r above) to open them.
const PARTS := {"hands": ["l", "r"], "paper": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"hands":
			for q: float in [1.0, -1.0]:
				_hand(SkinProps._pivot(r, "l" if q > 0 else "r", Vector3(0.5 * q, 0.12, 0)), q, m)
		"paper":
			_paper(r)


static func _hand(wrist: Node3D, q: float, m: ChampionModel) -> void:
	# Turned a little, so the open palms show from the front.
	var at := SkinProps._pivot(wrist, "hand", Vector3.ZERO)
	at.rotation.y = deg_to_rad(-48.0 * q)
	var light := SkinProps._ghost("FFF0C4", 0.3)
	var edge := SkinProps._ghost("FFE09A", 0.62)
	# A cuff with the team's light in it.
	SkinProps._part(at, ChampionModel.torus(0.115, 0.15, 24), m.mat_team, Vector3(0, 0.02, 0))
	SkinProps._part(at, ChampionModel.torus(0.13, 0.155, 24), edge, Vector3(0, 0.08, 0))
	# The palm, bowed out, and four fingers bending in over the top.
	var bow := func(z: float, h: float) -> Vector3:
		return Vector3((0.24 * sin(PI * clampf(h, 0.0, 1.0) * 0.72) - 0.22 * maxf(0.0, h - 0.62) * h) * q, h * 1.35, z * (0.55 + 0.75 * sin(PI * minf(h + 0.12, 0.8))))
	SkinProps._part(at, Shapes.sheet(func(u: float, v: float) -> Vector3: return bow.call(lerpf(-0.26, 0.26, u), v * 0.52), 8, 6), light)
	for i in 4:
		var z := -0.225 + 0.15 * i
		var top: float = [0.9, 1.02, 1.0, 0.88][i]
		SkinProps._part(at, Shapes.sheet(func(u: float, v: float) -> Vector3: return bow.call(z + (u - 0.5) * 0.13 * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, v - 0.8) * 5.0, 2.0))), lerpf(0.525, top, v)), 4, 10), light)
		var side := []
		for j in 7:
			side.append(bow.call(z - 0.065, lerpf(0.52, top - 0.06, j / 6.0)))
		side.append(bow.call(z - 0.03, top))
		side.append(bow.call(z + 0.03, top))
		for j in 7:
			side.append(bow.call(z + 0.065, lerpf(top - 0.06, 0.52, j / 6.0)))
		Shapes.line(at, side, 0.008, 0.008, edge, 4)
	# The thumb, toward the front.
	SkinProps._part(at, Shapes.sheet(func(u: float, v: float) -> Vector3: return bow.call(0.24 + 0.17 * v + (u - 0.5) * 0.02, lerpf(0.14, 0.5, v) + (u - 0.5) * 0.15 * (1.0 - 0.6 * v)) + Vector3(-0.08 * q * v, 0, 0), 4, 8), light)
	for z: float in [-0.26, 0.26]:
		var rim := []
		for j in 6:
			rim.append(bow.call(z, j * 0.104))
		Shapes.line(at, rim, 0.012, 0.012, edge, 5)


## Flat on the floor, its head away from the camera's side. The wing that lifts
## in the draft is the node "wing".
static func _paper(r: Node3D) -> void:
	var cream := Shapes.thin("FFF1D4")
	var shade := Shapes.thin("E6C48E")
	var flat := func(at: Node3D, a: Vector3, b: Vector3, c: Vector3, mat: Material) -> void:
		SkinProps._part(at, Shapes.sheet(func(u: float, v: float) -> Vector3: return a.lerp(b, u).lerp(c, v), 1, 1), mat)
	flat.call(r, Vector3(-0.14, 0.012, 0.2), Vector3(0.0, 0.03, 0.2), Vector3(0, 0.03, -0.08), cream)
	flat.call(r, Vector3(0.0, 0.03, 0.2), Vector3(0.14, 0.012, 0.2), Vector3(0, 0.03, -0.08), shade)
	for q: float in [1.0, -1.0]:
		var w := SkinProps._pivot(r, "wing" if q > 0 else "other", Vector3(0.02 * q, 0.03, -0.05))
		for i in 3:
			flat.call(w, Vector3.ZERO, Vector3((0.2 - 0.02 * i) * q, 0.01, -0.12 + 0.08 * i), Vector3((0.19 - 0.03 * i) * q, 0.012, -0.04 + 0.08 * i), cream if i % 2 == 0 else shade)
	SkinProps._part(r, ChampionModel.cyl(0.045, 0.045, 0.012, 16), cream, Vector3(0, 0.035, -0.11))
	SkinProps._part(r, ChampionModel.torus(0.05, 0.062, 20), SkinProps._paint("E2AE48", true), Vector3(0, 0.04, -0.14))
