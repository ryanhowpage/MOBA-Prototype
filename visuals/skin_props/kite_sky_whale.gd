extends RefCounted
## What Sky Whale brings out (SkinProps). `tail` is the end of a great, gentle
## whale reaching down out of the sky: its foot is at the middle of the flukes,
## 0.75 m over the floor, and it runs up and back from there. `fluke` waves
## (rotation.x). `kite` is the child's kite that sinks after her when she falls.

const PARTS := {"tail": ["fluke"], "kite": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"tail":
			var skin := SkinProps._ghost("8FB8FF", 0.42)
			var pale := SkinProps._ghost("DCEBFF", 0.5)
			# The stem, thicker the higher it goes.
			for i in 5:
				var t := i / 5.0
				SkinProps._part(r, ChampionModel.cyl(0.07 + 0.045 * (i + 1), 0.07 + 0.045 * i, 0.34, 14), skin, Vector3(0, 0.98 + 0.27 * i, -0.06 - 0.10 * i), Vector3(-16.0 - 6.0 * t, 0, 0), Vector3(0.8, 1, 1))
			var fluke := SkinProps._pivot(r, "fluke", Vector3(0, 0.86, -0.02))
			SkinProps._part(fluke, ChampionModel.sphere(0.08, 12), skin, Vector3(0, -0.03, 0.01))
			for s: float in [-1.0, 1.0]:
				var wing := [[0.0, 0.05], [0.2 * s, 0.03], [0.42 * s, -0.10], [0.54 * s, -0.27], [0.36 * s, -0.22], [0.16 * s, -0.20], [0.0, -0.11]]
				SkinProps._part(fluke, SkinProps._slab(wing, 1.0, 0.035), pale, Vector3(0, 0, 0))
				# A string of the team's light, tied round the tail for her to hold.
				SkinProps._part(fluke, ChampionModel.cyl(0.008, 0.008, 0.34, 6), m.mat_team, Vector3(0.09 * s, -0.24, 0.04), Vector3(0, 0, 10 * s))
			SkinProps._part(fluke, ChampionModel.torus(0.085, 0.105, 18), m.mat_team, Vector3(0, 0.06, 0.0))
			SkinProps._part(fluke, ChampionModel.cyl(0.018, 0.018, 0.2, 8), SkinProps._paint("F2E3C0"), Vector3(0, -0.41, 0.04), Vector3(0, 0, 90))
		"kite":
			var cols := ["FF8757", "FFF6DF", "FFD03E", "5AA8F2"]
			var c := [[0.0, 0.2], [0.15, 0.03], [0.0, -0.25], [-0.15, 0.03]]
			for i in 4:
				SkinProps._part(r, SkinProps._slab([[0, 0.03], c[(i + 1) % 4], c[i]], 1.0, 0.012), SkinProps._paint(cols[i]))
			SkinProps._part(r, ChampionModel.box(0.3, 0.012, 0.016), SkinProps._paint("8A5A34"), Vector3(0, 0.03, -0.01))
			SkinProps._part(r, ChampionModel.box(0.012, 0.45, 0.016), m.mat_team, Vector3(0, -0.025, 0.01))
			for i in 3:
				SkinProps._part(r, ChampionModel.box(0.06, 0.022, 0.01), SkinProps._paint(cols[(i + 2) % 4]), Vector3(0.02 * sin(i * 2.0), -0.3 - 0.07 * i, 0), Vector3(0, 0, 30 - 30 * i))
