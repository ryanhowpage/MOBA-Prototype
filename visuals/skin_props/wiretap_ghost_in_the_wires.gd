extends RefCounted
## What Ghost In The Wires finds beside it for its recall (SkinProps): an old
## telephone on a small round table, 0.9 high, 0.55 in front of it to its
## right. The dial is the team's light. "handset" is the receiver, which rests
## across the hook with its middle at the pivot.

const PARTS := {"phone": ["handset"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var wood := SkinProps._paint("A8703F")
	var dark := SkinProps._paint("6B4226")
	var brass := SkinProps._paint("E8B452", true)
	var black := SkinProps._paint("2A2028")
	var at := Vector3(-0.38, 0, 0.46)
	# The table: a round foot, a turned leg and a round top with a brass rim.
	SkinProps._part(r, ChampionModel.cyl(0.13, 0.17, 0.05, 18), dark, at + Vector3(0, 0.025, 0))
	SkinProps._part(r, ChampionModel.cyl(0.026, 0.038, 0.56, 12), wood, at + Vector3(0, 0.33, 0))
	for y: float in [0.1, 0.34, 0.55]:
		SkinProps._part(r, ChampionModel.sphere(0.048, 12), wood, at + Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
	SkinProps._part(r, ChampionModel.cyl(0.22, 0.2, 0.035, 26), wood, at + Vector3(0, 0.625, 0))
	SkinProps._part(r, ChampionModel.torus(0.208, 0.228, 28), brass, at + Vector3(0, 0.632, 0))
	# The telephone: a body that narrows upward, and a dial that leans back.
	SkinProps._part(r, ChampionModel.cyl(0.075, 0.125, 0.13, 20), black, at + Vector3(0, 0.707, 0))
	SkinProps._part(r, ChampionModel.cyl(0.128, 0.134, 0.018, 20), brass, at + Vector3(0, 0.65, 0))
	var face := Vector3(66, 0, 0)
	var front := at + Vector3(0, 0.715, 0.096)
	SkinProps._part(r, ChampionModel.cyl(0.066, 0.066, 0.02, 22), brass, front, face)
	SkinProps._part(r, ChampionModel.cyl(0.057, 0.057, 0.03, 22), m.mat_team, front, face)
	var up := Basis.from_euler(Vector3(deg_to_rad(66.0), 0, 0))
	for i in 9:
		var a := deg_to_rad(-60.0 + 34.0 * i)
		SkinProps._part(r, ChampionModel.cyl(0.0085, 0.0085, 0.006, 8), black, front + up * Vector3(sin(a) * 0.041, 0.016, cos(a) * 0.041), face)
	SkinProps._part(r, ChampionModel.cyl(0.02, 0.02, 0.008, 12), brass, front + up * Vector3(0, 0.017, 0), face)
	# The team's light on the back too, so that every side sees it.
	SkinProps._part(r, ChampionModel.box(0.09, 0.03, 0.02), m.mat_team, at + Vector3(0, 0.70, -0.105))
	# The hook: a neck and two forks.
	SkinProps._part(r, ChampionModel.cyl(0.022, 0.03, 0.05, 10), brass, at + Vector3(0, 0.79, 0))
	SkinProps._part(r, ChampionModel.box(0.12, 0.014, 0.03), brass, at + Vector3(0, 0.815, 0))
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			SkinProps._part(r, ChampionModel.cyl(0.006, 0.006, 0.045, 6), brass, at + Vector3(0.055 * s, 0.835, 0.024 * z))
	# The receiver lies along X.
	var handset := SkinProps._pivot(r, "handset", at + Vector3(0, 0.845, 0))
	SkinProps._part(handset, ChampionModel.cyl(0.018, 0.018, 0.22, 12), black, Vector3.ZERO, Vector3(0, 0, 90))
	for s: float in [-1.0, 1.0]:
		SkinProps._part(handset, ChampionModel.cyl(0.02, 0.02, 0.014, 12), brass, Vector3(0.082 * s, 0, 0), Vector3(0, 0, 90))
		SkinProps._part(handset, ChampionModel.cyl(0.026, 0.044, 0.05, 16), black, Vector3(0.122 * s, -0.014, 0))
		SkinProps._part(handset, ChampionModel.cyl(0.04, 0.04, 0.006, 16), brass, Vector3(0.122 * s, -0.04, 0))
