extends RefCounted
## What Davy's Locker brings out (SkinProps): `chest`, a big sea chest lit from
## inside (`lid` is hinged at the back, minus X opens it; `lock` hangs on the
## front and falls or snaps shut by itself), and `coins`, the heap that rolls
## out of the suit, with `one` on its edge to roll away.

const WIDE := 0.9
const DEEP := 0.56
const TALL := 0.42
const PARTS := {"chest": ["lid", "lock"], "coins": ["one"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var gold := SkinProps._paint("E8B840", true)
	match id:
		"chest":
			var iron := SkinProps._paint("4A6664", true)
			for i in 3:
				var wood := SkinProps._paint(["7A5C38", "8E6E44", "6E5232"][i])
				var y := TALL * (i + 0.5) / 3.0
				for s: float in [-1.0, 1.0]:
					SkinProps._part(r, ChampionModel.box(WIDE, TALL / 3.0 - 0.01, 0.04), wood, Vector3(0, y, s * DEEP * 0.5))
					SkinProps._part(r, ChampionModel.box(0.04, TALL / 3.0 - 0.01, DEEP), wood, Vector3(s * WIDE * 0.5, y, 0))
			SkinProps._part(r, ChampionModel.box(WIDE, 0.03, DEEP), SkinProps._paint("3A2E20"), Vector3(0, 0.02, 0))
			# The team's light fills it to just under the rim.
			SkinProps._part(r, ChampionModel.box(WIDE - 0.06, 0.02, DEEP - 0.06), m.mat_team, Vector3(0, TALL - 0.1, 0))
			SkinProps._part(r, ChampionModel.box(WIDE + 0.03, 0.03, DEEP + 0.07), m.mat_team, Vector3(0, 0.06, 0))
			for x: float in [-0.3, 0.3]:
				for s: float in [-1.0, 1.0]:
					SkinProps._part(r, ChampionModel.box(0.07, TALL, 0.02), iron, Vector3(x, TALL * 0.5, s * (DEEP * 0.5 + 0.025)))
			for s: float in [-1.0, 1.0]:
				SkinProps._part(r, ChampionModel.torus(0.07, 0.1, 16), SkinProps._paint("C8B07A"), Vector3(s * (WIDE * 0.5 + 0.03), TALL * 0.6, 0), Vector3(0, 0, 78 * s))
			for i in 7:
				var at := Vector3(-0.38 + 0.13 * i, 0.12 + 0.2 * absf(sin(i * 2.1)), DEEP * 0.5 + 0.03)
				SkinProps._part(r, ChampionModel.cyl(0.012, 0.035, 0.035, 8), SkinProps._paint("DDE2D0"), at, Vector3(90, 0, 0))
			var lid := SkinProps._pivot(r, "lid", Vector3(0, TALL, -DEEP * 0.5))
			for i in 7:
				var a := PI * (i + 0.5) / 7.0
				SkinProps._part(lid, ChampionModel.box(WIDE + 0.02, 0.035, DEEP * 0.245), SkinProps._paint(["7A5C38", "8E6E44"][i % 2]), Vector3(0, 0.02 + 0.2 * sin(a), DEEP * 0.5 - cos(a) * DEEP * 0.5), Vector3(-rad_to_deg(atan2(cos(a) * DEEP * 0.5, 0.2 * sin(a))) * 0.75, 0, 0))
			for s: float in [-1.0, 1.0]:
				SkinProps._part(lid, ChampionModel.cyl(DEEP * 0.48, DEEP * 0.48, 0.03, 20), SkinProps._paint("6E5232"), Vector3(s * (WIDE * 0.5 - 0.02), 0.02, DEEP * 0.5), Vector3(0, 0, 90), Vector3(0.7, 1, 1))
			for x: float in [-0.3, 0.3]:
				for i in 6:
					var a := PI * (i + 0.5) / 6.0
					SkinProps._part(lid, ChampionModel.box(0.075, 0.02, DEEP * 0.29), iron, Vector3(x, 0.03 + 0.215 * sin(a), DEEP * 0.5 - cos(a) * DEEP * 0.52), Vector3(-rad_to_deg(atan2(cos(a) * DEEP * 0.5, 0.2 * sin(a))) * 0.75, 0, 0))
			SkinProps._part(lid, ChampionModel.box(0.14, 0.12, 0.02), gold, Vector3(0, 0.03, DEEP + 0.03))
			var lock := SkinProps._pivot(r, "lock", Vector3(0, TALL - 0.02, DEEP * 0.5 + 0.05))
			SkinProps._part(lock, ChampionModel.torus(0.04, 0.06, 14), SkinProps._paint("C8D0D4", true), Vector3(0, -0.02, 0), Vector3(90, 0, 0))
			SkinProps._part(lock, ChampionModel.box(0.14, 0.13, 0.06), gold, Vector3(0, -0.11, 0))
			SkinProps._part(lock, ChampionModel.box(0.02, 0.05, 0.01), SkinProps._paint("14181A"), Vector3(0, -0.11, 0.033))
		"coins":
			SkinProps._heap(r, SkinProps._paint("B88420", true), 0.46, 0.15)
			for i in 46:
				var a := i * 2.399
				var far := 0.5 * sqrt((i + 0.5) / 46.0)
				var y := 0.15 * sqrt(maxf(0.0, 1.0 - pow(far / 0.47, 2.0))) + 0.012
				var tilt := 30.0 * far / 0.5
				SkinProps._part(r, ChampionModel.cyl(0.05, 0.05, 0.014, 12), gold, Vector3(cos(a) * far, y, sin(a) * far * 0.88), Vector3(tilt * sin(a) + 9.0 * sin(i * 3.0), 0, -tilt * cos(a) + 9.0 * cos(i * 5.0)))
			SkinProps._part(r, ChampionModel.torus(0.47, 0.5, 32), m.mat_team, Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1, 0.3, 0.9))
			var one := SkinProps._pivot(r, "one", Vector3(0.3, 0.06, 0.42))
			SkinProps._part(one, ChampionModel.cyl(0.06, 0.06, 0.016, 18), gold, Vector3.ZERO, Vector3(0, 0, 90))
			SkinProps._part(one, ChampionModel.cyl(0.04, 0.04, 0.02, 12), SkinProps._paint("B88420", true), Vector3.ZERO, Vector3(0, 0, 90))
