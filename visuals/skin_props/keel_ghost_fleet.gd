extends RefCounted
## What Ghost Fleet brings out (SkinProps): the ship that comes for him, three
## thin ghostly masts round him with a lantern on each, and their sails.

## a (behind him), b (his left) and c (his right) are the masts, each at its
## foot; sails holds all their canvas and fills by scale.
const PARTS := {"ship": ["a", "b", "c", "sails"]}
const MASTS := {"a": Vector3(0, 0, -0.6), "b": Vector3(0.62, 0, -0.18), "c": Vector3(-0.62, 0, -0.18)}
const SEA := "8CFFD8"


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var wood := SkinProps._ghost(SEA, 0.42)
	var canvas := SkinProps._ghost("C9FFEC", 0.22)
	for k: String in MASTS:
		var tall := 2.0 if k == "a" else 1.6
		var at := SkinProps._pivot(r, k, MASTS[k])
		SkinProps._part(at, ChampionModel.cyl(0.014, 0.034, tall, 8), wood, Vector3(0, tall * 0.5, 0))
		SkinProps._part(at, ChampionModel.cyl(0.05, 0.035, 0.05, 8), wood, Vector3(0, tall * 0.86, 0))
		SkinProps._part(at, ChampionModel.sphere(0.045, 10), m.mat_team, Vector3(0, tall + 0.03, 0))
		SkinProps._part(at, ChampionModel.torus(0.085, 0.115, 18), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	var sails := SkinProps._pivot(r, "sails", Vector3(0, 1.05, -0.32))
	for k: String in MASTS:
		var big := 1.0 if k == "a" else 0.72
		var foot: Vector3 = MASTS[k] - sails.position
		for i in 2:
			var y := (1.72 - 0.52 * i) * (1.0 if k == "a" else 0.82)
			var w := (0.66 + 0.16 * i) * big
			var top := foot + Vector3(0, y, 0)
			SkinProps._part(sails, ChampionModel.cyl(0.012, 0.012, w + 0.08, 6), wood, top, Vector3(0, 0, 90))
			SkinProps._part(sails, SkinProps._sheet(_sail.bind(w, 0.44 * big), 0.0, 1.0), canvas, top)


## A square sail hung from its yard, full of wind from ahead of him.
static func _sail(u: float, v: float, w: float, high: float) -> Vector3:
	var fill := sin(PI * clampf(v * 0.8 + 0.1, 0.0, 1.0)) * (1.0 - 0.5 * u * u)
	return Vector3(u * w * (0.44 + 0.08 * (1.0 - v)), (v - 1.0) * high, -0.12 * fill)
