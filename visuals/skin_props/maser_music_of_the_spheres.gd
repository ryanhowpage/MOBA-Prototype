extends RefCounted
## Music Of The Spheres' brass sky (SkinProps), brought out for the recall: a
## model of planets that stands on the floor, 1.6 m wide, with a lamp in the
## team's color in its middle. `r1`, `r2` and `r3` are its arms from the inside
## out: turn each with rotation.y, the inner ones faster.

const PARTS := {"orrery": ["r1", "r2", "r3"]}
## Each arm: its reach, its height, the planet's size and color.
const ARMS := [
	[0.34, 0.50, 0.062, "D7D9E4"],
	[0.54, 0.42, 0.085, "9A83C9"],
	[0.70, 0.34, 0.098, "E3B663"],
]


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var brass := SkinProps._paint("C9993F", true)
	var dark := SkinProps._paint("7A5522", true)
	# Three feet, a turned column and the lamp.
	for i in 3:
		var a := TAU * i / 3.0
		var foot := SkinProps._part(r, ChampionModel.box(0.035, 0.03, 0.26), dark, Vector3(cos(a) * 0.13, 0.05, sin(a) * 0.13))
		foot.basis = Basis.looking_at(Vector3(cos(a), -0.22, sin(a)))
		SkinProps._part(r, ChampionModel.sphere(0.028, 10), brass, Vector3(cos(a) * 0.25, 0.026, sin(a) * 0.25))
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.075, 0.07, 16), brass, Vector3(0, 0.10, 0))
	SkinProps._part(r, ChampionModel.cyl(0.022, 0.03, 0.44, 12), brass, Vector3(0, 0.33, 0))
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.022, 0.05, 16), brass, Vector3(0, 0.56, 0))
	SkinProps._part(r, ChampionModel.sphere(0.092, 20), m.mat_team, Vector3(0, 0.655, 0))
	SkinProps._part(r, ChampionModel.torus(0.098, 0.115, 28), brass, Vector3(0, 0.655, 0), Vector3(24, 0, 0))
	# The track on the floor, with a mark for each of its twelve parts.
	for d: float in [0.77, 0.66]:
		SkinProps._part(r, ChampionModel.torus(d, d + 0.022, 48), brass, Vector3(0, 0.014, 0))
	for i in 12:
		var a := TAU * i / 12.0
		var mark := SkinProps._part(r, ChampionModel.box(0.014, 0.012, 0.10), dark, Vector3(cos(a) * 0.725, 0.014, sin(a) * 0.725))
		mark.basis = Basis.looking_at(Vector3(cos(a), 0, sin(a)))
	for i in ARMS.size():
		var arm: Array = ARMS[i]
		var reach: float = arm[0]
		var high: float = arm[1]
		var size: float = arm[2]
		var p := SkinProps._pivot(r, "r%d" % (i + 1), Vector3(0, high, 0))
		SkinProps._part(p, ChampionModel.cyl(0.042, 0.042, 0.035, 16), dark)
		SkinProps._part(p, ChampionModel.box(reach + 0.12, 0.016, 0.022), brass, Vector3(reach * 0.5 - 0.06, 0, 0))
		SkinProps._part(p, ChampionModel.sphere(0.034, 10), brass, Vector3(-0.12, 0, 0))
		SkinProps._part(p, ChampionModel.cyl(0.008, 0.008, 0.11, 8), brass, Vector3(reach, 0.055, 0))
		SkinProps._part(p, ChampionModel.sphere(size, 18), SkinProps._paint(arm[3]), Vector3(reach, 0.11 + size * 0.8, 0))
		if i == 1:
			SkinProps._part(p, ChampionModel.torus(size * 1.35, size * 1.75, 28), SkinProps._paint("E9D9A8"), Vector3(reach, 0.11 + size * 0.8, 0), Vector3(18, 0, 14), Vector3(1, 0.3, 1))
		elif i == 2:
			for k in 2:
				SkinProps._part(p, ChampionModel.torus(size * 0.86, size * 1.02, 24), SkinProps._paint("B98234"), Vector3(reach, 0.11 + size * (0.6 + 0.4 * k), 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			SkinProps._part(p, ChampionModel.sphere(0.024, 10), SkinProps._paint("EDEDF2"), Vector3(reach + 0.04, 0.33, 0.1))
