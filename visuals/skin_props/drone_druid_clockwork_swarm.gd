extends RefCounted
## What Clockwork Swarm calls in for its recall (SkinProps): twelve small brass
## beetles, each with its key, in two rings round him. "ring_a" (seven, at his
## chest) faces the way it flies when rotation.y falls, "ring_b" (five, over
## his head) when it grows.

const PARTS := {"beetles": ["ring_a", "ring_b"]}


static func build(_id: String, r: Node3D, _m: ChampionModel) -> void:
	var gold := SkinProps._paint("E0AC48", true)
	var dark := SkinProps._paint("4A2E1C", true)
	var steel := SkinProps._paint("C6CCD6", true)
	var eye := SkinProps._glow("6AFFD8", 2.0)
	for ring: Array in [["ring_a", 1.15, 0.72, 7, -1.0], ["ring_b", 1.85, 0.5, 5, 1.0]]:
		var hub := SkinProps._pivot(r, ring[0], Vector3(0, ring[1], 0))
		for i in int(ring[3]):
			var a := TAU * i / float(ring[3])
			var b := SkinProps._pivot(hub, "%s_%d" % [ring[0], i], Vector3(cos(a) * ring[2], 0.09 * sin(i * 2.4), sin(a) * ring[2]))
			# Nose along the circle.
			b.rotation.y = -a + (PI if ring[4] < 0.0 else 0.0)
			SkinProps._part(b, ChampionModel.sphere(0.07, 10), gold, Vector3(0, 0.015, -0.01), Vector3.ZERO, Vector3(0.9, 0.62, 1.2))
			SkinProps._part(b, ChampionModel.sphere(0.04, 8), dark, Vector3(0, 0.0, 0.075), Vector3.ZERO, Vector3(1.1, 0.8, 0.8))
			SkinProps._part(b, ChampionModel.box(0.006, 0.02, 0.15), dark, Vector3(0, 0.054, -0.015))
			SkinProps._part(b, ChampionModel.box(0.01, 0.05, 0.01), steel, Vector3(0, 0.075, -0.02))
			for s: float in [-1.0, 1.0]:
				SkinProps._part(b, ChampionModel.torus(0.009, 0.018, 8), steel, Vector3(0.016 * s, 0.108, -0.02), Vector3(90, 0, 0))
				SkinProps._part(b, ChampionModel.sphere(0.011, 5), eye, Vector3(0.022 * s, 0.01, 0.1))
				SkinProps._part(b, ChampionModel.box(0.11, 0.004, 0.045), gold, Vector3(0.095 * s, 0.045, 0.01), Vector3(0, 18 * s, 22 * s))
