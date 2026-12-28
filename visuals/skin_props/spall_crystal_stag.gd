extends RefCounted
## What Crystal Stag brings out (SkinProps): the two birches he walks back
## between, and the flowers that grow where the antlers fell.

const Wild := preload("res://visuals/wild_shapes.gd")
## trees fade or grow by scale; flowers grow by scale.
const PARTS := {"trees": [], "flowers": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint(0.35)
	if id == "flowers":
		SkinProps._part(r, PropFx.made("wild_flowers", _flowers), paint)
		return
	for s: float in [1.0, -1.0]:
		var at := Vector3(0.75 * s, 0, -0.7)
		var one: MeshInstance3D = SkinProps._part(r, PropFx.made("wild_birch_%d" % s, _birch.bind(int(s) + 2)), paint, at)
		one.rotation.y = 0.5 * s
		SkinProps._part(r, ChampionModel.torus(0.11, 0.15, 16), m.mat_team, at + Vector3(0, 0.05, 0))


static func _birch(st: SurfaceTool, salt: int) -> void:
	var bark := Color("E8E0F6", 0.05)
	var dark := Color("6A4AA0", 0)
	var up := func(t: float) -> Vector3: return Vector3(sin(t * 5.0 + salt) * 0.05, 2.0 * t, cos(t * 4.0 + salt) * 0.04)
	var pts := []
	for i in 11:
		pts.append(up.call(i / 10.0))
	Wild.stem(st, pts, 0.075, 0.018, bark, Color("C8A8FF", 0.2), 7)
	# Dark birch marks, crystal roots.
	for i in 8:
		var p: Vector3 = up.call(0.08 + 0.1 * i)
		var a := i * 2.1
		PropFx.box(st, p + Vector3(cos(a), 0, sin(a)) * 0.055, Vector3(0.05, 0.018, 0.05), dark)
	for i in 5:
		Wild.crystal(st, Transform3D(Basis(Vector3.UP, TAU * i / 5.0) * Basis(Vector3.RIGHT, 1.1), Vector3(0, 0.03, 0)), 0.2, 0.035, Color("7A2AC0", 0.1), Color("E8D0FF", 0.5))
	for i in 12:
		var t := 0.42 + 0.05 * i
		var root: Vector3 = up.call(minf(t, 1.0))
		var a := i * 2.4 + salt
		var tip := root + Vector3(cos(a), 0.55, sin(a)) * (0.42 - 0.025 * i)
		Wild.stem(st, [root, root.lerp(tip, 0.55) + Vector3(0, 0.03, 0), tip], 0.016, 0.005, bark, dark, 4)
		for k in 4:
			var way := Basis(Vector3.UP, a + k * 1.7) * Basis(Vector3.RIGHT, 0.7 + 0.5 * RiseFx.odd(i * 4 + k))
			Wild.leaf(st, Transform3D(way, root.lerp(tip, 0.55 + 0.15 * k)), 0.17, 0.1, Color("8A3AD8", 0.1), Color("DDB0FF", 0.35))


static func _flowers(st: SurfaceTool) -> void:
	for i in 11:
		var a := i * 2.4
		var d := 0.3 * sqrt(i / 11.0)
		var tall := 0.1 + 0.09 * RiseFx.odd(i * 3 + 1)
		var foot := Vector3(cos(a) * d, 0, sin(a) * d)
		var top := foot + Vector3(cos(a) * 0.03, tall, sin(a) * 0.03)
		Wild.stem(st, [foot, foot.lerp(top, 0.5) + Vector3(0.01, 0, 0), top], 0.007, 0.005, Color("466A28", 0), Color("7CCB4C", 0), 4)
		Wild.leaf(st, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.8), foot), 0.12, 0.05, Color("466A28", 0), Color("8CDA54", 0))
		Wild.flower(st, Transform3D(Basis(Vector3.RIGHT, 0.25 * sin(a)), top), 0.055 + 0.02 * RiseFx.odd(i), Color("8A3AD8", 0.15), Color("E0B8FF", 0.4))
