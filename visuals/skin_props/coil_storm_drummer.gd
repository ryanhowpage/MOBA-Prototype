extends RefCounted
## What Storm Drummer brings out for his recall and death (SkinProps).

## cloud: the carved storm cloud he rides, solid and painted. Its flat top is
## 0.3 m up; grow it by scale.
const PARTS := {"cloud": []}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var white := SkinProps._paint("F4F1EA")
	var shade := SkinProps._paint("8FA9CF")
	var line := SkinProps._flat("2E7FD0")
	_puff(r, Vector3(0, 0.15, 0), Vector3(0.46, 0.17, 0.4), white)
	for i in 9:
		var a := TAU * i / 9.0
		var big := 0.2 if i % 2 == 0 else 0.155
		var at := Vector3(sin(a) * 0.4, 0.15 + (0.02 if i % 2 == 0 else -0.03), cos(a) * 0.34)
		_puff(r, at, Vector3(big, big * 0.86, big), white if i % 2 == 0 else shade)
		if i % 2 == 0:  # a scroll carved in its face
			var out := Vector3(sin(a), 0, cos(a))
			for ring: float in [0.115, 0.055]:
				SkinProps._part(r, ChampionModel.torus(ring - 0.012, ring + 0.012, 16), line, at + out * sqrt(big * big - ring * ring), Vector3(90, 0, -rad_to_deg(a)))
	# The team's light runs round it under the scrolls.
	SkinProps._part(r, ChampionModel.torus(0.47, 0.51, 32), m.mat_team, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 1, 0.88))


static func _puff(r: Node3D, at: Vector3, size: Vector3, mat: Material) -> void:
	SkinProps._part(r, ChampionModel.sphere(1.0, 16), mat, at, Vector3.ZERO, size)
