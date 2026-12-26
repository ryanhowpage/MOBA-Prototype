extends RefCounted
## What Oasis brings out (SkinProps). "pool": a round blue pool under the feet,
## 0.8 m, scale it to dry it up; palm is the tree at its rim, from its root.
## "gate": the slim arch of pale light behind them, open in the middle.
## "leaf": one palm leaf, 0.5 m, lying on the floor.

const PARTS := {"pool": ["palm"], "gate": [], "leaf": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	match id:
		"pool":
			SkinProps._part(r, ChampionModel.cyl(0.8, 0.8, 0.012, 36), SkinProps._ghost("2FB8DA", 0.6), Vector3(0, 0.012, 0))
			SkinProps._part(r, ChampionModel.cyl(0.52, 0.52, 0.012, 32), SkinProps._ghost("0B5FA0", 0.5), Vector3(0, 0.018, 0))
			SkinProps._part(r, ChampionModel.torus(0.77, 0.81, 40), SkinProps._glow("BFF4F2", 0.9), Vector3(0, 0.018, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
			SkinProps._part(r, ChampionModel.torus(0.36, 0.375, 32), SkinProps._glow("DDFBF6", 0.7), Vector3(0.05, 0.022, 0.03), Vector3.ZERO, Vector3(1, 0.5, 1))
			_palm(SkinProps._pivot(r, "palm", Vector3(-0.72, 0, 0.18)))
		"gate":
			_gate(r, m)
		"leaf":
			_leaf(r, 0.5, Vector3(0, 0.03, -0.22), 0.0, -4.0)


static func _palm(at: Node3D) -> void:
	var bark := SkinProps._paint("9A6E40")
	for i in 5:
		SkinProps._part(at, ChampionModel.cyl(0.03 - 0.003 * i, 0.038 - 0.003 * i, 0.19, 8), bark, Vector3(-0.012 * i * i * 0.6, 0.09 + 0.17 * i, 0), Vector3(0, 0, 2.5 * i))
	for i in 6:
		_leaf(at, 0.42, Vector3(-0.11, 0.9, 0), 60.0 * i, 24.0)


## A leaf along +Z from `pos`, in three lengths that droop by `droop` degrees each.
static func _leaf(r: Node3D, length: float, pos: Vector3, yaw: float, droop: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = deg_to_rad(yaw)
	r.add_child(root)
	var green := SkinProps._paint("2FA86A")
	var step := root
	for i in 3:
		var next := Node3D.new()
		next.position = Vector3(0, 0, 0.0 if i == 0 else length / 3.0)
		next.rotation.x = deg_to_rad(droop if i > 0 else -droop * 0.6)
		step.add_child(next)
		step = next
		SkinProps._part(step, ChampionModel.box(0.012, 0.012, length / 3.0), SkinProps._paint("A6E07E"), Vector3(0, 0.006, length / 6.0))
		for s in [-1.0, 1.0]:
			for k in 2:
				var w: float = length * [0.24, 0.2, 0.12][i]
				SkinProps._part(step, ChampionModel.box(w, 0.006, length * 0.075), green, Vector3(s * w * 0.45, 0, length * (0.08 + 0.17 * k)), Vector3(0, -32 * s, 8 * s))


static func _gate(r: Node3D, m: ChampionModel) -> void:
	var haze := SkinProps._ghost("CFF6FA", 0.5)
	var gold := SkinProps._glow("FFE2A6", 0.8)
	for s in [-1.0, 1.0]:
		SkinProps._part(r, ChampionModel.cyl(0.06, 0.07, 1.2, 14), haze, Vector3(0.5 * s, 0.6, -0.42))
		SkinProps._part(r, ChampionModel.torus(0.065, 0.09, 18), gold, Vector3(0.5 * s, 1.18, -0.42))
		SkinProps._part(r, ChampionModel.torus(0.07, 0.095, 18), gold, Vector3(0.5 * s, 0.05, -0.42))
		SkinProps._part(r, ChampionModel.sphere(0.09, 14), haze, Vector3(0.5 * s, 1.3, -0.42), Vector3.ZERO, Vector3(1, 1.3, 1))
	# The arch, pointed at the top: straight stones from point to point.
	var line := []
	for i in 11:
		var a := PI * i / 10.0
		line.append(Vector3(cos(a) * 0.5, 1.3 + sin(a) * 0.42 + 0.14 * maxf(0.0, 1.0 - absf(i - 5) / 2.0), -0.42))
	for i in 10:
		var way: Vector3 = line[i + 1] - line[i]
		var mid: Vector3 = (line[i] + line[i + 1]) * 0.5
		var tilt := Vector3(0, 0, rad_to_deg(atan2(way.y, way.x)))
		SkinProps._part(r, ChampionModel.box(way.length() + 0.02, 0.08, 0.07), haze, mid, tilt)
		SkinProps._part(r, ChampionModel.box(way.length() + 0.01, 0.022, 0.03), m.mat_team, mid + way.normalized().cross(Vector3.BACK) * -0.05 + Vector3(0, 0, 0.03), tilt)
