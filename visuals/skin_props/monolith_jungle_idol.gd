extends RefCounted
## What Jungle Idol brings out (SkinProps): the vines that wrap it and pull it
## back into the ground, and the tree that grows out of the crack.

const Wild := preload("res://visuals/wild_shapes.gd")
## vines: a in front, b on its left, c behind, d on its right, each growing up
## its side by scale.y. tree: grows by its own scale.
const PARTS := {"vines": ["a", "b", "c", "d"], "tree": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint()
	if id == "tree":
		SkinProps._part(r, PropFx.made("wild_tree", _tree), paint)
		return
	var at := [Vector3(0, 0, 0.5), Vector3(0.68, 0, 0), Vector3(0, 0, -0.5), Vector3(-0.68, 0, 0)]
	for i in 4:
		var p := SkinProps._pivot(r, "abcd"[i], at[i])
		p.rotation.y = PI * 0.5 * i
		for k in 3:
			var one: MeshInstance3D = SkinProps._part(p, PropFx.made("wild_vine_%d" % (i * 3 + k), func(st: SurfaceTool) -> void: Wild.vine(st, 2.35 - 0.3 * absi(k - 1), 0.055, i * 3 + k)), paint, Vector3((k - 1) * (0.32 if i % 2 == 0 else 0.18), 0, 0.02 * k))
			one.rotation.z = (k - 1) * 0.06
		# A ring of the team's light round the foot of each bundle.
		SkinProps._part(p, ChampionModel.torus(0.10, 0.13, 16), m.mat_team, Vector3(0, 0.12, 0.02), Vector3.ZERO, Vector3(2.4 if i % 2 == 0 else 1.7, 1, 1))


static func _tree(st: SurfaceTool) -> void:
	var bark := Color("6A4A30", 0)
	var pale := Color("9A7448", 0)
	Wild.stem(st, [Vector3.ZERO, Vector3(0.03, 0.2, 0), Vector3(-0.02, 0.42, 0.02), Vector3(0.01, 0.62, 0)], 0.045, 0.022, bark, pale)
	for b: Array in [[0.32, 0.5, 0.22], [0.42, 2.6, 0.2], [0.5, 4.4, 0.18]]:
		var out: Vector3 = Vector3(cos(b[1]), 0.7, sin(b[1])) * b[2]
		Wild.stem(st, [Vector3(0, b[0], 0), Vector3(0, b[0], 0) + out * 0.6, Vector3(0, b[0], 0) + out], 0.018, 0.008, bark, pale, 5)
		_crown(st, Vector3(0, b[0], 0) + out, 0.15, int(b[1] * 3.0))
	_crown(st, Vector3(0.01, 0.66, 0), 0.23, 2)


static func _crown(st: SurfaceTool, at: Vector3, r: float, salt: int) -> void:
	for i in 13:
		var h := 1.0 - 1.7 * i / 13.0
		var a := i * 2.4 + salt
		var way := Vector3(cos(a) * sqrt(maxf(0.0, 1.0 - h * h)), h, sin(a) * sqrt(maxf(0.0, 1.0 - h * h)))
		var side := way.cross(Vector3(0.3, 0.9, 0.1)).normalized()
		Wild.leaf(st, Transform3D(Basis(side, way, side.cross(way)), at), r * 1.05, r * 0.7, Color("5A8A30", 0), Color("B4EC62", 0), 0.3)
