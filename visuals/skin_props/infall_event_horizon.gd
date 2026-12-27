extends RefCounted
## What Event Horizon brings out (SkinProps): the pocket watch she lets go of,
## that falls slower and slower until its hand stands still.

## clock: 0.5 m wide, its middle at the prop's own origin (lift the whole prop)
## and its face to +Z, a short chain drifting up from it. clock/hand: the long
## hand, up at rest, turns with -z like a real one.
const PARTS := {"clock": ["hand"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint("E8C98A", true)
	var flat := Vector3(90, 0, 0)
	SkinProps._part(r, ChampionModel.cyl(0.215, 0.215, 0.07, 36), gold, Vector3(0, 0, -0.01), flat)
	SkinProps._part(r, ChampionModel.sphere(0.21, 28), gold, Vector3(0, 0, -0.03), Vector3.ZERO, Vector3(1, 1, 0.22))
	SkinProps._part(r, ChampionModel.torus(0.196, 0.25, 44), gold, Vector3(0, 0, 0.02), flat, Vector3(1, 0.9, 1))
	# The glass rim holds the team's light, front and back.
	SkinProps._part(r, ChampionModel.torus(0.184, 0.206, 44), m.mat_team, Vector3(0, 0, 0.042), flat, Vector3(1, 0.7, 1))
	SkinProps._part(r, ChampionModel.torus(0.150, 0.168, 40), m.mat_team, Vector3(0, 0, -0.068), flat, Vector3(1, 0.5, 1))
	SkinProps._part(r, ChampionModel.cyl(0.19, 0.19, 0.008, 36), SkinProps._flat("07060A"), Vector3(0, 0, 0.028), flat)
	# Twelve points of light for the hours, a thin bright ring inside them.
	var lit := SkinProps._glow("FFF0C8", 1.5)
	for i in 12:
		var a := TAU * i / 12.0
		var big := i % 3 == 0
		SkinProps._part(r, ChampionModel.sphere(0.011 if big else 0.006, 8), lit, Vector3(sin(a) * 0.158, cos(a) * 0.158, 0.034))
	SkinProps._part(r, ChampionModel.torus(0.074, 0.080, 32), lit, Vector3(0, 0, 0.033), flat, Vector3(1, 0.4, 1))
	# The short hand, then the long one that slows down.
	var short := SkinProps._pivot(r, "short", Vector3(0, 0, 0.038))
	short.rotation.z = -2.2
	SkinProps._part(short, ChampionModel.box(0.016, 0.085, 0.004), gold, Vector3(0, 0.036, 0))
	var hand := SkinProps._pivot(r, "hand", Vector3(0, 0, 0.044))
	SkinProps._part(hand, SkinProps._slab([[-0.009, -0.03], [0.009, -0.03], [0.012, 0.09], [0.0, 0.145], [-0.012, 0.09]], 1.0, 0.004), SkinProps._glow("FFF6E0", 1.3))
	SkinProps._part(hand, ChampionModel.sphere(0.015, 10), gold)
	# Crown, bow and chain.
	SkinProps._part(r, ChampionModel.cyl(0.026, 0.032, 0.05, 12), gold, Vector3(0, 0.268, 0))
	SkinProps._part(r, ChampionModel.torus(0.030, 0.044, 18), gold, Vector3(0, 0.325, 0), flat)
	for i in 9:
		var t := i / 8.0
		var at := Vector3(0.10 * sin(t * 3.4), 0.385 + 0.36 * t, -0.05 * t)
		SkinProps._part(r, ChampionModel.torus(0.013, 0.022, 10), gold, at, Vector3(90 if i % 2 == 0 else 0, 0, 90.0 - 28.0 * cos(t * 3.4)), Vector3(1.5, 1, 1) * (1.0 - 0.35 * t))
