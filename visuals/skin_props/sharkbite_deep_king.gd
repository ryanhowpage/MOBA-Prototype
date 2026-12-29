extends RefCounted
## The crew that comes for the Deep King (SkinProps): three reef sharks, `a`,
## `b` and `c`, each on a pivot in the middle, so turning a pivot on Y swims it
## round at 0.8 m; they face the way of a plus Y turn. Dark water lies under them.

const FAR := 0.8
const PARTS := {"crew": ["a", "b", "c"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	SkinProps._part(r, ChampionModel.cyl(1.05, 1.08, 0.02, 40), SkinProps._ghost("0C3A5A", 0.6), Vector3(0, 0.012, 0))
	for i in 3:
		var far := 0.42 + 0.27 * i
		SkinProps._part(r, ChampionModel.torus(far, far + 0.025, 36), SkinProps._ghost("9CDCEC", 0.55), Vector3(0, 0.026, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	for i in 3:
		var turn := SkinProps._pivot(r, ["a", "b", "c"][i], Vector3.ZERO)
		turn.rotation.y = TAU * i / 3.0
		var fish := SkinProps._pivot(turn, "fish", Vector3(0, 0.36 + 0.12 * i, FAR))
		fish.rotation.y = PI * 0.5
		_shark(fish, m, 1.0 - 0.08 * i)


## 0.45 m of shark, nose along +Z.
static func _shark(at: Node3D, m: ChampionModel, k: float) -> void:
	at.scale = Vector3.ONE * k
	var back := SkinProps._paint("3F7EAA")
	var belly := SkinProps._paint("F2F8F8")
	var tip := SkinProps._paint("14222E")
	SkinProps._part(at, ChampionModel.sphere(0.085, 16), back, Vector3(0, 0.01, 0.02), Vector3.ZERO, Vector3(0.8, 0.85, 2.3))
	SkinProps._part(at, ChampionModel.sphere(0.075, 14), belly, Vector3(0, -0.018, 0.03), Vector3.ZERO, Vector3(0.8, 0.8, 2.2))
	SkinProps._part(at, ChampionModel.cyl(0.015, 0.05, 0.16, 10), back, Vector3(0, 0.012, -0.2), Vector3(-90, 0, 0))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(at, ChampionModel.sphere(0.011, 8), SkinProps._glow("FFD85A", 1.4), Vector3(0.052 * s, 0.028, 0.13))
		SkinProps._part(at, ChampionModel.box(0.12, 0.012, 0.06), back, Vector3(0.095 * s, -0.03, 0.05), Vector3(0, 28 * s, -18 * s))
		SkinProps._part(at, ChampionModel.box(0.03, 0.013, 0.045), tip, Vector3(0.15 * s, -0.05, 0.02), Vector3(0, 28 * s, -18 * s))
		SkinProps._part(at, ChampionModel.box(0.012, 0.13 if s > 0.0 else 0.08, 0.045), back, Vector3(0, 0.012 + (0.06 if s > 0.0 else -0.035), -0.29), Vector3(-34 * s, 0, 0))
	SkinProps._part(at, ChampionModel.prism(0.09, 0.09, 0.014), back, Vector3(0, 0.105, -0.01), Vector3(0, 90, 0))
	SkinProps._part(at, ChampionModel.prism(0.04, 0.04, 0.016), tip, Vector3(0, 0.133, -0.01), Vector3(0, 90, 0))
	SkinProps._part(at, ChampionModel.box(0.07, 0.008, 0.03), tip, Vector3(0, -0.032, 0.185))
	# A kerchief in the team's light, its knot at the back of the neck.
	SkinProps._part(at, ChampionModel.torus(0.062, 0.085, 18), m.mat_team, Vector3(0, 0.0, 0.09), Vector3(90, 0, 0), Vector3(1, 1, 1.02))
	SkinProps._part(at, ChampionModel.box(0.05, 0.012, 0.07), m.mat_team, Vector3(0.02, 0.085, 0.05), Vector3(-20, 24, 0))
