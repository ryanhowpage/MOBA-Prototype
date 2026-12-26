extends RefCounted
## What Thing In The Walls brings out (SkinProps): a child's bedroom door in its
## frame (`leaf` is hinged on her left: shut at rotation 0, opens toward the
## viewer, +Z, with positive rotation.y), and the drawing she folds up into.

const PARTS := {"door": ["leaf"], "paper": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	if id == "door":
		_door(r, m)
	else:
		_paper(r, m)


static func _door(r: Node3D, m: ChampionModel) -> void:
	var white := SkinProps._paint("E6DFD0")
	var blue := SkinProps._paint("5E86A8")
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.box(0.09, 1.8, 0.12), white, Vector3(0.47 * s, 0.9, 0))
	SkinProps._part(r, ChampionModel.box(1.1, 0.1, 0.14), white, Vector3(0, 1.8, 0))
	# The dark behind the door, and the light that falls out under it.
	SkinProps._part(r, ChampionModel.box(0.85, 1.75, 0.01), SkinProps._flat("0A0916"), Vector3(0, 0.875, -0.05))
	SkinProps._part(r, ChampionModel.box(0.85, 0.03, 0.1), m.mat_team, Vector3(0, 0.018, 0.02))
	var leaf := SkinProps._pivot(r, "leaf", Vector3(0.42, 0.045, 0.02))
	SkinProps._part(leaf, ChampionModel.box(0.83, 1.7, 0.05), blue, Vector3(-0.42, 0.85, 0))
	var panel := SkinProps._paint("4A6E90")
	for y: float in [0.42, 1.22]:
		for x: float in [-0.23, -0.61]:
			SkinProps._part(leaf, ChampionModel.box(0.27, 0.56, 0.02), panel, Vector3(x, y, 0.024))
	SkinProps._part(leaf, ChampionModel.sphere(0.035, 12), SkinProps._paint("D8A63A", true), Vector3(-0.77, 0.82, 0.055))
	SkinProps._part(leaf, ChampionModel.box(0.035, 0.07, 0.012), m.mat_team, Vector3(-0.77, 0.71, 0.03))
	# A crayon sun and a star somebody drew on it, low down.
	var ring := SkinProps._flat("F2B632")
	SkinProps._part(leaf, ChampionModel.torus(0.05, 0.064, 18), ring, Vector3(-0.42, 1.26, 0.034), Vector3(90, 0, 0), Vector3(1, 0.3, 1))
	for i in 8:
		var a := TAU * i / 8.0
		SkinProps._part(leaf, ChampionModel.box(0.012, 0.04, 0.006), ring, Vector3(-0.42 - sin(a) * 0.1, 1.26 + cos(a) * 0.1, 0.034), Vector3(0, 0, rad_to_deg(a)))


## The sheet lies on the floor, its top away from the viewer.
static func _paper(r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.box(0.4, 0.008, 0.5), SkinProps._flat("F4EFE2"), Vector3(0, 0.012, 0))
	SkinProps._part(r, ChampionModel.box(0.4, 0.01, 0.018), m.mat_team, Vector3(0, 0.014, 0.241))
	var purple := SkinProps._flat("6A4FC0")
	var orange := SkinProps._flat("E07A2A")
	var black := SkinProps._flat("1A1626")
	# Head, belly, limbs, horns: one crooked crayon line each.
	_line(r, purple, _round(Vector2(0, 0.1), 0.085))
	_line(r, purple, _round(Vector2(0, -0.06), 0.075))
	_line(r, orange, [Vector2(-0.05, 0.17), Vector2(-0.075, 0.225), Vector2(-0.02, 0.185)])
	_line(r, orange, [Vector2(0.05, 0.17), Vector2(0.08, 0.22), Vector2(0.02, 0.185)])
	_line(r, purple, [Vector2(-0.07, -0.03), Vector2(-0.13, -0.08), Vector2(-0.12, -0.16)])
	_line(r, purple, [Vector2(0.07, -0.03), Vector2(0.14, 0.02), Vector2(0.15, 0.1)])
	_line(r, purple, [Vector2(-0.03, -0.13), Vector2(-0.04, -0.2), Vector2(-0.07, -0.2)])
	_line(r, purple, [Vector2(0.03, -0.13), Vector2(0.04, -0.2), Vector2(0.07, -0.2)])
	_line(r, black, [Vector2(-0.05, 0.075), Vector2(-0.03, 0.055), Vector2(-0.01, 0.075), Vector2(0.01, 0.055), Vector2(0.03, 0.075), Vector2(0.05, 0.055)])
	_line(r, orange, _round(Vector2(0, -0.06), 0.035))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.cyl(0.014, 0.014, 0.004, 10), black, Vector3(0.034 * s, 0.018, -0.12))


## Eight points round `c`, not quite a circle, closed.
static func _round(c: Vector2, size: float) -> Array:
	var out := []
	for i in 9:
		var a := TAU * (i % 8) / 8.0
		out.append(c + Vector2(cos(a), sin(a)) * size * (0.92 + 0.16 * SkinProps._dice(i % 8)))
	return out


## A crayon line on the sheet through `points` (x right, y up the page).
static func _line(r: Node3D, mat: Material, points: Array) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var mid := (a + b) * 0.5
		SkinProps._part(r, ChampionModel.box(a.distance_to(b) + 0.008, 0.004, 0.012), mat, Vector3(mid.x, 0.018, -mid.y), Vector3(0, rad_to_deg((b - a).angle()), 0))
