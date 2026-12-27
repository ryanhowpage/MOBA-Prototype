extends RefCounted
## What Four Seasons brings out for its recall and death (SkinProps): a slim
## tree that opens and closes its crown with the year, and one green bud.

const Shapes := preload("res://visuals/skin_props/winter_shapes.gd")
## tree/crown is the pivot where the branches start: scale it to open and close
## the crown. It holds one ring of leaves for each season.
const PARTS := {"tree": ["crown"], "bud": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"tree":
			_tree(r, m)
		"bud":
			_bud(r)


## It stands behind Bloom, half a meter back.
static func _tree(r: Node3D, m: ChampionModel) -> void:
	var bark := SkinProps._paint("6A4636")
	var foot := Vector3(0, 0, -0.62)
	Shapes.line(r, [foot, foot + Vector3(0.05, 0.35, 0), foot + Vector3(-0.03, 0.75, 0.02), foot + Vector3(0.0, 1.08, 0)], 0.075, 0.045, bark, 8)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		Shapes.rod(r, foot + Vector3(0, 0.08, 0), foot + Vector3(sin(a) * 0.17, 0.0, cos(a) * 0.15), 0.035, 0.012, bark)
	var crown := SkinProps._pivot(r, "crown", foot + Vector3(0, 1.05, 0))
	var colors := ["FF9DBE", "FFD0DF", "8CC24A", "5E9A34", "F2A62A", "D8541E", "EAF6FF", "FFFFFF"]
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(sin(a), 0, cos(a) * 0.62)
		var tip := out * (0.46 + 0.1 * (i % 2)) + Vector3(0, 0.3 + 0.2 * (i % 2), 0)
		Shapes.line(crown, [Vector3.ZERO, out * 0.2 + Vector3(0, 0.2, 0), tip], 0.032, 0.01, bark)
		# Each season has a quarter of the crown.
		var paint := SkinProps._paint(colors[i])
		for k in 5:
			var b := TAU * k / 5.0 + i
			var spot := tip + Vector3(sin(b) * 0.1, 0.07 * cos(b * 2.0), cos(b) * 0.09)
			SkinProps._part(crown, SkinProps._gem(1.0, 6), paint, spot, Vector3(40 * sin(b), rad_to_deg(b), 30 * cos(b)), Vector3(0.1, 0.045, 0.075))
		if i % 2 == 0:
			Shapes.rod(crown, out * 0.34 + Vector3(0, 0.26, 0), out * 0.36 + Vector3(0, 0.1, 0), 0.005, 0.005, bark, 4)
			SkinProps._part(crown, ChampionModel.sphere(0.05, 12), m.mat_team, out * 0.36 + Vector3(0, 0.06, 0))


static func _bud(r: Node3D) -> void:
	var green := SkinProps._paint("7CC24E")
	Shapes.line(r, [Vector3.ZERO, Vector3(0.014, 0.06, 0), Vector3(0.004, 0.13, 0)], 0.009, 0.007, green)
	SkinProps._part(r, ChampionModel.sphere(1.0, 12), SkinProps._paint("A6DC6A"), Vector3(0.002, 0.16, 0), Vector3.ZERO, Vector3(0.026, 0.045, 0.026))
	for q: float in [1.0, -1.0]:
		SkinProps._part(r, ChampionModel.sphere(1.0, 10), green, Vector3(0.018 * q, 0.142, 0), Vector3(0, 0, -20 * q), Vector3(0.012, 0.034, 0.02))
		SkinProps._part(r, ChampionModel.sphere(1.0, 10), green, Vector3(0.036 * q + 0.01, 0.06, 0), Vector3(0, 0, 34 * q), Vector3(0.036, 0.006, 0.015))
