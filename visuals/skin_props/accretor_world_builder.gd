extends RefCounted
## What World Builder brings out (SkinProps): the small world he winds into for
## a recall, and the bare rock he is again when he dies.

const PARTS := {"world": ["ring"], "rock": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"world":
			# Half a meter across, standing on the floor. Turn the whole prop to spin it.
			var at := Vector3(0, 0.25, 0)
			SkinProps._part(r, ChampionModel.sphere(0.25, 24), SkinProps._paint("2A86D4"), at)
			# Land: flat patches just proud of the sea.
			for i in 9:
				var up: float = [0.5, 0.1, -0.4, 0.7, -0.1, 0.35, -0.6, 0.2, -0.25][i]
				var a := i * 2.4
				var out := Vector3(sin(a) * sqrt(1.0 - up * up), up, cos(a) * sqrt(1.0 - up * up))
				var land := SkinProps._part(r, ChampionModel.sphere(0.075 + 0.012 * (i % 3), 10), SkinProps._paint(["6CB83E", "8CCB4E", "F2DFA4"][i % 3]), at + out * 0.225, Vector3.ZERO, Vector3(1, 1, 0.45))
				land.quaternion = Quaternion(Vector3.BACK, out)
			for y in [-1.0, 1.0]:
				SkinProps._part(r, ChampionModel.sphere(0.09, 12), SkinProps._paint("FFFFFF"), at + Vector3(0, 0.222 * y, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
			var ring := SkinProps._pivot(r, "ring", at)
			ring.rotation = Vector3(0.3, 0, 0.2)
			SkinProps._part(ring, ChampionModel.torus(0.33, 0.39, 40), SkinProps._paint("FFCF5A"), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.12, 1))
			SkinProps._part(ring, ChampionModel.torus(0.41, 0.425, 40), m.mat_team, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1))
		"rock":
			var gray := SkinProps._paint("868C9A")
			SkinProps._part(r, ChampionModel.sphere(0.35, 14), gray, Vector3(0, 0.29, 0), Vector3(0, 20, 8), Vector3(1.06, 0.86, 0.95))
			SkinProps._part(r, ChampionModel.sphere(0.2, 10), gray, Vector3(0.2, 0.17, -0.1), Vector3.ZERO, Vector3(1, 0.8, 1))
			SkinProps._part(r, ChampionModel.sphere(0.17, 10), gray, Vector3(-0.22, 0.15, 0.12), Vector3.ZERO, Vector3(1, 0.8, 1))
			for c in [[Vector3(0.1, 0.45, 0.24), 0.085], [Vector3(-0.16, 0.5, 0.1), 0.06]]:
				var out: Vector3 = (c[0] - Vector3(0, 0.29, 0)).normalized()
				var dent := SkinProps._pivot(r, "dent", c[0])
				dent.quaternion = Quaternion(Vector3.UP, out)
				SkinProps._part(dent, ChampionModel.torus(c[1] * 0.75, c[1] * 1.15, 16), SkinProps._paint("B4BAC6"), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.6, 1))
				SkinProps._part(dent, ChampionModel.cyl(c[1] * 0.8, c[1] * 0.8, 0.012, 14), SkinProps._paint("50545F"), Vector3(0, 0.004, 0))
			# A last seam of team light where the ring was.
			SkinProps._part(r, ChampionModel.torus(0.335, 0.36, 28), m.mat_team, Vector3(0, 0.2, 0), Vector3(6, 0, 8), Vector3(1.04, 0.5, 0.95))
