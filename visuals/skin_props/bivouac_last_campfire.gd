extends RefCounted
## What Last Campfire brings out for its recall (SkinProps): a small ring of
## stones with charred logs. `embers` glow inside: scale them down to put the
## fire out.

const PARTS := {"camp": ["embers"]}


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var stones := [SkinProps._paint("8E8794"), SkinProps._paint("6F6878"), SkinProps._paint("A49CA8")]
	for i in 9:
		var a := TAU * i / 9.0
		SkinProps._part(r, ChampionModel.sphere(0.075, 8), stones[i % 3], Vector3(0.3 * sin(a), 0.045, 0.3 * cos(a)), Vector3(0, rad_to_deg(a), 0), Vector3(1.15, 0.8, 0.85))
	SkinProps._part(r, ChampionModel.cyl(0.26, 0.28, 0.015, 18), SkinProps._paint("241C1E"), Vector3(0, 0.01, 0))
	var bark := SkinProps._paint("3A2418")
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		SkinProps._part(r, ChampionModel.cyl(0.03, 0.036, 0.34, 7), bark, Vector3(0.075 * sin(a), 0.12, 0.075 * cos(a)), Vector3(rad_to_deg(cos(a)) * -0.75, 0, rad_to_deg(sin(a)) * 0.75))
	var embers := SkinProps._pivot(r, "embers", Vector3(0, 0.02, 0))
	for i in 7:
		var a := TAU * i / 7.0
		var d := 0.13 if i % 2 == 0 else 0.07
		SkinProps._part(embers, ChampionModel.sphere(0.036, 8), m.mat_team if i % 2 == 0 else SkinProps._glow("FF9A3D", 1.8), Vector3(d * sin(a), 0.025, d * cos(a)), Vector3.ZERO, Vector3(1.2, 0.7, 1.0))
