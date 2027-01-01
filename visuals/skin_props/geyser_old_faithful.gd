extends RefCounted
## Old Faithful's jet (SkinProps): the column of clear water that breaks out
## under him and carries him up. It stands on the floor, 0.3 m wide and 1.6 m
## high; scale it on Y from 0 to raise it. `top` is the crown of spray on it.

const TALL := 1.6
const PARTS := {"jet": ["top"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	# Three ropes of water twisted round a pale core.
	SkinProps._part(r, ChampionModel.cyl(0.1, 0.15, TALL, 20), SkinProps._ghost("6CC8F0", 0.45), Vector3(0, TALL * 0.5, 0))
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.08, TALL, 14), SkinProps._ghost("F4FEFF", 0.8), Vector3(0, TALL * 0.5, 0))
	for s in 3:
		for i in 9:
			var a := TAU * s / 3.0 + i * 0.55
			var y := TALL * (i + 0.5) / 9.0
			SkinProps._part(r, ChampionModel.sphere(0.035, 8), SkinProps._ghost("DDF8FF", 0.7), Vector3(cos(a) * 0.12, y, sin(a) * 0.12), Vector3(0, -rad_to_deg(a), 30), Vector3(0.8, 3.0, 0.8))
	# Where it breaks out of the ground, ringed in the team's light.
	SkinProps._part(r, ChampionModel.torus(0.24, 0.29, 28), m.mat_team, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	SkinProps._part(r, ChampionModel.cyl(0.24, 0.3, 0.03, 24), SkinProps._ghost("8FDCF6", 0.6), Vector3(0, 0.02, 0))
	for i in 8:
		var a := TAU * i / 8.0
		SkinProps._part(r, ChampionModel.sphere(0.05, 8), SkinProps._ghost("F4FEFF", 0.8), Vector3(cos(a) * 0.23, 0.07, sin(a) * 0.23), Vector3(0, -rad_to_deg(a), -30), Vector3(0.6, 1.5 + 0.4 * (i % 2), 0.6))
	# The crown: arms of water that rise, lean out and fall, with a bead on each.
	var top := SkinProps._pivot(r, "top", Vector3(0, TALL, 0))
	SkinProps._part(top, ChampionModel.sphere(0.13, 14), SkinProps._ghost("F4FEFF", 0.8), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.8, 1))
	for i in 10:
		var a := TAU * i / 10.0
		var out := 0.26 + 0.1 * (i % 2)
		for q in 5:
			var t := (q + 1) / 5.0
			var at := Vector3(cos(a) * out * t, 0.34 * sin(t * 2.6) * (1.0 + 0.3 * (i % 2)), sin(a) * out * t)
			SkinProps._part(top, ChampionModel.sphere(0.05 - 0.006 * q, 8), SkinProps._ghost("C6F0FF" if q < 3 else "FFFFFF", 0.75), at, Vector3(0, -rad_to_deg(a), 60.0 - 130.0 * t), Vector3(1.6, 0.8, 0.8))
