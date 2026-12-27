extends RefCounted
## What Iron Tide brings out (SkinProps): the black tide that climbs him in
## three rings of spikes, the pool he melts into, and the trident left standing.

## a, b and c are the rings from the outside in: raise one above the other, or
## scale.y them out of the floor. trident stands on its foot in the middle.
const PARTS := {"tide": ["a", "b", "c"], "pool": [], "trident": []}
const RINGS := {"a": [0.75, 18], "b": [0.60, 15], "c": [0.45, 12]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var iron := SkinProps._paint("20253A", true)
	match id:
		"tide":
			for k: String in RINGS:
				_ring(SkinProps._pivot(r, k, Vector3.ZERO), RINGS[k][0], RINGS[k][1], 0.5, iron, m.mat_team)
		"pool":
			SkinProps._part(r, ChampionModel.cyl(0.78, 0.82, 0.035, 36), iron, Vector3(0, 0.02, 0))
			SkinProps._part(r, ChampionModel.torus(0.50, 0.515, 36), SkinProps._paint("7C93BE", true), Vector3(0, 0.038, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
			_ring(r, 0.76, 22, 0.13, iron, null)
			SkinProps._part(r, ChampionModel.torus(0.80, 0.83, 40), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
		"trident":
			var gold := SkinProps._paint("E2AC48", true)
			SkinProps._part(r, ChampionModel.cyl(0.026, 0.030, 1.25, 8), gold, Vector3(0, 0.62, 0))
			SkinProps._part(r, ChampionModel.torus(0.034, 0.058, 14), m.mat_team, Vector3(0, 1.14, 0))
			SkinProps._part(r, ChampionModel.cyl(0.018, 0.018, 0.36, 6), gold, Vector3(0, 1.26, 0), Vector3(0, 0, 90))
			for x: float in [0.0, 0.17, -0.17]:
				var tall := 0.36 if x == 0.0 else 0.27
				SkinProps._part(r, ChampionModel.cyl(0.018, 0.022, tall, 6), gold, Vector3(x, 1.25 + tall * 0.5, 0))
				SkinProps._part(r, ChampionModel.cyl(0.0, 0.045, 0.13, 4), gold, Vector3(x, 1.29 + tall, 0))


## A ring of spikes standing up and a little outward, every third one tipped
## with the team's light.
static func _ring(at: Node3D, far: float, count: int, tall: float, iron: Material, team: Material) -> void:
	SkinProps._part(at, ChampionModel.torus(far - 0.07, far + 0.05, 28), iron, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
	for i in count:
		var a := TAU * i / count
		var h := tall * (0.65 + 0.35 * SkinProps._dice(i + count))
		var spike := SkinProps._part(at, ChampionModel.cyl(0.0, 0.055 + tall * 0.05, h, 5), iron, Vector3(sin(a) * far, h * 0.46, cos(a) * far))
		spike.rotation = Vector3(0.22 * cos(a), 0, -0.22 * sin(a))
		if team != null and i % 3 == 0:
			var tip := spike.basis * Vector3(0, h * 0.5, 0)
			SkinProps._part(at, ChampionModel.sphere(0.022, 8), team, spike.position + tip)
