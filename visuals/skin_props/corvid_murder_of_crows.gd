extends RefCounted
## What the Murder Of Crows brings out for her recall and her death
## (SkinProps). crows: four crows, wings half open, a cold white edge on their
## feathers and the team's light in their eyes. Each is on a pivot in its own
## middle and faces +Z.
const PARTS := {"crows": ["a", "b", "c", "d"]}
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")
const AT := [Vector3(0.5, 1.25, 0.2), Vector3(-0.48, 1.4, 0.05), Vector3(0.34, 0.75, 0.42), Vector3(-0.4, 0.85, -0.3)]
const SIZE := 0.36


static func build(_id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = PropFx.SHADER
	paint.set_shader_parameter("rough", 0.6)
	for i in 4:
		var at := SkinProps._pivot(r, "abcd"[i], AT[i])
		SkinProps._part(at, Shapes.crow_body(), paint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * SIZE)
		for side: float in [1.0, -1.0]:
			SkinProps._part(at, Shapes.crow_wing(side), paint, Vector3(0.06 * side, 0.03, 0.02) * SIZE, Vector3(0, 0, (22.0 + 6.0 * (i % 2)) * side), Vector3.ONE * SIZE)
			SkinProps._part(at, ChampionModel.sphere(0.011, 8), m.mat_team, Vector3(0.068 * side, 0.085, 0.31) * SIZE)
