extends RefCounted
## What Long Winter brings out for its recall and death (SkinProps): a drift of
## snow with two lamps in it, and the first shoot of spring.

const Shapes := preload("res://visuals/skin_props/winter_shapes.gd")
const PARTS := {"drift": [], "shoot": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"drift":
			_drift(r, m)
		"shoot":
			_shoot(r)


## Grow it by its Y scale: it stands on the floor.
static func _drift(r: Node3D, m: ChampionModel) -> void:
	var snow := SkinProps._paint("F4FAFF")
	var shade := SkinProps._paint("D3E6F6")
	var side := func(a: float) -> float:
		return 1.0 + 0.07 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0)
	var hill := func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var wide: float = pow(1.0 - v, 0.62) * side.call(a) * 0.96
		return Vector3(sin(a) * wide, 1.3 * (1.0 - pow(1.0 - v, 1.9)), cos(a) * wide * 0.94)
	var body := SkinProps._part(r, Shapes.sheet(hill, 28, 9), snow)
	(body.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		SkinProps._part(r, ChampionModel.sphere(1.0, 14), snow if i % 2 == 0 else shade, Vector3(sin(a) * 0.8, 0.03, cos(a) * 0.76), Vector3.ZERO, Vector3(0.3, 0.17 + 0.07 * SkinProps._dice(i), 0.27))
	# Two lamps still burning in it, front left and back right, and a bar between.
	for a: float in [0.5, 0.5 + PI]:
		var dir := Vector3(sin(a), 0, cos(a))
		var at := dir * 0.7 + Vector3(0, 0.74, 0)
		SkinProps._part(r, ChampionModel.sphere(0.1, 14), m.mat_team, at)
		SkinProps._part(r, ChampionModel.torus(0.1, 0.135, 18), SkinProps._paint("C8963E", true), at)
	SkinProps._part(r, ChampionModel.torus(0.93, 0.975, 36), m.mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3(1.0, 0.8, 0.95))


static func _shoot(r: Node3D) -> void:
	var green := SkinProps._paint("7FC25A")
	SkinProps._part(r, ChampionModel.sphere(1.0, 12), SkinProps._paint("F4FAFF"), Vector3.ZERO, Vector3.ZERO, Vector3(0.1, 0.03, 0.09))
	Shapes.line(r, [Vector3(0, 0, 0), Vector3(0.012, 0.07, 0.004), Vector3(0.004, 0.13, 0.01), Vector3(-0.012, 0.17, 0.022)], 0.009, 0.006, green)
	for q: float in [1.0, -1.0]:
		SkinProps._part(r, ChampionModel.sphere(1.0, 10), green, Vector3(0.035 * q + 0.008, 0.075, 0), Vector3(0, 0, 38 * q), Vector3(0.04, 0.007, 0.017))
	for i in 5:
		var a := TAU * i / 5.0
		SkinProps._part(r, ChampionModel.sphere(1.0, 10), SkinProps._flat("FFFFFF"), Vector3(-0.012 + cos(a) * 0.024, 0.18 + sin(a) * 0.024, 0.03), Vector3(0, 0, rad_to_deg(a)), Vector3(0.022, 0.014, 0.006))
	SkinProps._part(r, ChampionModel.sphere(0.011, 10), SkinProps._glow("FFD86A", 1.2), Vector3(-0.012, 0.18, 0.036))
