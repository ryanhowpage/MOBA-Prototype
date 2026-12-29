extends RefCounted
## What Before The Bell brings out for her recall and death (SkinProps).

## tape: the finish line. Two slim posts 1 m high, 1.1 m apart, with checkered
## tape between them at chest height. It stands at the feet: move it 0.8 m ahead.
##   tape/l and tape/r are the two halves, each hinged at its own post. Whole
##   at 0; once snapped they fall on rotation.z (l plus, r minus) and blow
##   back on rotation.y.
const PARTS := {"tape": ["l", "r"]}
const HALF := 0.55
const HIGH := 0.9


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var white := SkinProps._paint("FFFFFF")
	var ink := SkinProps._paint("16171F")
	var gold := SkinProps._paint("E8B23A", true)
	for s: float in [1.0, -1.0]:
		var x := HALF * s
		SkinProps._part(r, ChampionModel.cyl(0.09, 0.11, 0.035, 18), ink, Vector3(x, 0.018, 0))
		for i in 8:
			SkinProps._part(r, ChampionModel.cyl(0.022, 0.022, 0.115, 10), white if i % 2 == 0 else ink, Vector3(x, 0.09 + 0.115 * i, 0))
		SkinProps._part(r, ChampionModel.sphere(0.038, 12), gold, Vector3(x, 1.0, 0))
		SkinProps._part(r, ChampionModel.cyl(0.034, 0.034, 0.12, 12), m.mat_team, Vector3(x, 0.7, 0))
		SkinProps._part(r, ChampionModel.torus(0.075, 0.1, 20), m.mat_team, Vector3(x, 0.045, 0))
		var half := SkinProps._pivot(r, "l" if s > 0.0 else "r", Vector3(x, HIGH, 0))
		# Three rows of squares, eleven long, so the two halves meet in the middle.
		var size := HALF / 11.0
		for i in 11:
			for j in 3:
				SkinProps._part(half, ChampionModel.box(size, 0.034, 0.008), white if (i + j) % 2 == 0 else ink, Vector3(-s * size * (i + 0.5), 0.034 * (j - 1), 0))
