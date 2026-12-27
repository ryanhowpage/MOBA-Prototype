extends RefCounted
## Mission Zero's desk (SkinProps): the one he folds over when a crew is lost.

const PARTS := {"desk": ["lamp"]}


## A small console, 0.7 m wide and 0.6 m high, its screen toward -Z (toward
## whoever kneels behind it at the model's feet). `lamp` is the head of the
## bent lamp; it tips about X.
static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var shell := SkinProps._paint("E9DFC4")
	var gray := SkinProps._paint("8C939E")
	var dark := SkinProps._paint("17191F")
	var brass := SkinProps._paint("D9A83E", true)
	var green := SkinProps._glow("5CF5BE", 1.6)
	var at := Vector3(0, 0, 0.5)
	SkinProps._part(r, ChampionModel.box(0.66, 0.42, 0.26), shell, at + Vector3(0, 0.21, 0))
	SkinProps._part(r, ChampionModel.box(0.7, 0.03, 0.36), gray, at + Vector3(0, 0.435, -0.03), Vector3(-10, 0, 0))
	SkinProps._part(r, ChampionModel.box(0.6, 0.035, 0.02), m.mat_team, at + Vector3(0, 0.3, 0.135))
	SkinProps._part(r, ChampionModel.box(0.6, 0.035, 0.02), m.mat_team, at + Vector3(0, 0.3, -0.135))
	SkinProps._part(r, ChampionModel.box(0.36, 0.22, 0.14), shell, at + Vector3(-0.1, 0.55, 0.06))
	SkinProps._part(r, ChampionModel.box(0.3, 0.165, 0.01), dark, at + Vector3(-0.1, 0.55, -0.014))
	for i in 4:
		var wide: float = [0.2, 0.12, 0.23, 0.08][i]
		SkinProps._part(r, ChampionModel.box(wide, 0.009, 0.006), green, at + Vector3(0.03 - wide * 0.5, 0.605 - 0.036 * i, -0.021))
	for i in 7:
		for j in 2:
			var mat: Material = m.mat_team if (i + j) % 4 == 0 else (green if (i + 2 * j) % 5 == 1 else dark)
			SkinProps._part(r, ChampionModel.box(0.05, 0.016, 0.032), mat, at + Vector3(-0.24 + 0.08 * i, 0.443 - 0.012 * j, -0.1 - 0.05 * j), Vector3(-10, 0, 0))
	SkinProps._part(r, ChampionModel.cyl(0.05, 0.055, 0.02, 14), brass, at + Vector3(0.24, 0.46, 0.05))
	SkinProps._part(r, ChampionModel.cyl(0.008, 0.008, 0.26, 6), brass, at + Vector3(0.24, 0.59, 0.05))
	var lamp := SkinProps._pivot(r, "lamp", at + Vector3(0.24, 0.72, 0.05))
	SkinProps._part(lamp, ChampionModel.cyl(0.008, 0.008, 0.14, 6), brass, Vector3(0, 0.02, -0.06), Vector3(70, 0, 0))
	SkinProps._part(lamp, ChampionModel.cyl(0.022, 0.065, 0.07, 14), SkinProps._paint("1F7A5C"), Vector3(0, 0.02, -0.14))
	SkinProps._part(lamp, ChampionModel.sphere(0.03, 10), SkinProps._glow("FFE9B0", 2.0), Vector3(0, -0.012, -0.14))
