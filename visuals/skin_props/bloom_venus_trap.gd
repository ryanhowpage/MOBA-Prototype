extends RefCounted
## What Venus Trap brings out (SkinProps): the giant trap that closes over
## Bloom at the end of a recall, and the shoot that comes up after a death.

const Wild := preload("res://visuals/wild_shapes.gd")
## trap: half_l and half_r are shut at rotation 0; rotation.z opens them (left
## negative, right positive), 1.0 is wide open. shoot: l and r, the same way.
const PARTS := {"trap": ["half_l", "half_r"], "shoot": ["l", "r"]}
const GREEN := Color("3A5A22", 0)
const LIME := Color("8CD050", 0)


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var paint := Wild.paint()
	var root := id == "trap"
	# trap: a mound of soil, the stem's thick foot, leaves lying round it.
	SkinProps._part(r, PropFx.made("wild_%s_foot" % id, _foot.bind(root)), paint)
	var tall := 0.95 if root else 0.13
	for side: float in [1.0, -1.0]:
		var name := ("half_" if root else "") + ("l" if side > 0.0 else "r")
		var half := SkinProps._pivot(r, name, Vector3(0.03 * side, 0.2, 0) if root else Vector3(0, 0.17, 0))
		SkinProps._part(half, PropFx.made("wild_%s_%d" % [id, side], func(st: SurfaceTool) -> void: Wild.trap_half(st, side, tall, tall * 1.25)), paint)
		if root:
			# The team's light along the rim, seen from every side.
			var rim := Wild.trap_rim(side, tall, tall * 1.25)
			SkinProps._part(half, PropFx.made("wild_trap_rim_%d" % side, func(st: SurfaceTool) -> void: Wild.stem(st, rim, 0.03, 0.03, Color.WHITE, Color.WHITE)), m.mat_team)


static func _foot(st: SurfaceTool, big: bool) -> void:
	if big:
		PropFx.lathe(st, [[0.72, 0.0, Color("3A2618", 0)], [0.6, 0.07, Color("4E3422", 0)], [0.34, 0.13, Color("5E402A", 0)], [0.0, 0.16, Color("5E402A", 0)]], 18)
		PropFx.lathe(st, [[0.24, 0.08, GREEN], [0.16, 0.18, GREEN], [0.2, 0.26, LIME], [0.0, 0.28, LIME]], 14)
		for i in 7:
			Wild.leaf(st, Transform3D(Basis(Vector3.UP, TAU * i / 7.0) * Basis(Vector3.RIGHT, 1.25), Vector3(0, 0.12, 0)), 0.62, 0.26, GREEN, LIME, 0.2)
	else:
		Wild.stem(st, [Vector3.ZERO, Vector3(0.02, 0.06, 0.01), Vector3(-0.01, 0.12, 0), Vector3(0, 0.17, 0)], 0.016, 0.012, GREEN, LIME)
		for i in 2:
			Wild.leaf(st, Transform3D(Basis(Vector3.UP, PI * i + 0.6) * Basis(Vector3.RIGHT, 1.0), Vector3(0, 0.03, 0)), 0.12, 0.06, GREEN, LIME)
