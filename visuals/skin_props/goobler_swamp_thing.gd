extends RefCounted
## Swamp Thing's water (SkinProps): the pond he lies down in as he recalls,
## and the puddle with one lily that is left of him when he dies.

const PARTS := {"pond": [], "puddle": ["lily"]}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"pond":
			SkinProps._part(r, ChampionModel.cyl(1.05, 1.05, 0.012, 32), SkinProps._paint("24381C"), Vector3(0, 0.006, 0))
			SkinProps._part(r, ChampionModel.cyl(0.97, 0.97, 0.01, 32), SkinProps._flat("3F6B34"), Vector3(0, 0.014, 0))
			SkinProps._part(r, ChampionModel.cyl(0.62, 0.62, 0.01, 28), SkinProps._flat("578A3C"), Vector3(0.05, 0.017, 0.04))
			SkinProps._part(r, ChampionModel.torus(1.0, 1.05, 36), m.mat_team, Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
			for i in 6:
				var a := TAU * (i + 0.6 * SkinProps._dice(i)) / 6.0
				_pad(r, Vector3(cos(a) * 0.82, 0.03, sin(a) * 0.82), 0.1 + 0.07 * SkinProps._dice(i + 9), a * 57.0, i % 3 == 0)
		"puddle":
			SkinProps._part(r, ChampionModel.cyl(0.7, 0.7, 0.01, 28), SkinProps._flat("1E2E18"), Vector3(0, 0.006, 0))
			SkinProps._part(r, ChampionModel.cyl(0.24, 0.24, 0.01, 18), SkinProps._flat("1E2E18"), Vector3(0.62, 0.006, 0.26))
			SkinProps._part(r, ChampionModel.cyl(0.17, 0.17, 0.01, 18), SkinProps._flat("1E2E18"), Vector3(-0.6, 0.006, -0.38))
			SkinProps._part(r, ChampionModel.cyl(0.46, 0.46, 0.01, 24), SkinProps._flat("35522A"), Vector3(-0.05, 0.01, 0.03))
			_pad(SkinProps._pivot(r, "lily", Vector3(0.06, 0.03, 0.05)), Vector3.ZERO, 0.24, 20.0, true)


## A lily pad with its notch, and a pink flower on it.
static func _pad(at: Node3D, pos: Vector3, wide: float, turn: float, flower: bool) -> void:
	var rim: Array = [[0.0, 0.0]]
	for i in 15:
		var a := deg_to_rad(18.0 + 324.0 * i / 14.0)
		rim.append([cos(a), sin(a)])
	SkinProps._part(at, SkinProps._slab(rim, wide, 0.016), SkinProps._paint("6FA544"), pos, Vector3(-90, turn, 0))
	if not flower:
		return
	for ring in 2:
		for i in 7 - ring * 2:
			var a := TAU * i / (7.0 - ring * 2.0) + ring * 0.4
			var far := wide * (0.3 - 0.14 * ring)
			SkinProps._part(at, ChampionModel.sphere(1.0, 8), SkinProps._paint(["F2A0C4", "FFE3EE"][ring]), pos + Vector3(cos(a) * far, 0.04 + 0.03 * ring, sin(a) * far), Vector3(0, -rad_to_deg(a), 38 + 24 * ring), Vector3(wide * 0.26, wide * 0.05, wide * 0.12))
	SkinProps._part(at, ChampionModel.sphere(wide * 0.11, 8), SkinProps._paint("FFD84A"), pos + Vector3(0, 0.055, 0))
