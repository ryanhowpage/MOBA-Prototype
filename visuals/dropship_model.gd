class_name DropshipModel
extends RefCounted
## The dropship that lowers the Siege Walker (CalldownFx.walker_drop): a heavy
## lifter with a glazed nose, a cargo spine and four ducted engines. It flies
## toward +Z; "Engines" holds a node at each engine's mouth and "Winch" is
## where the cables start. The engines' fire is CalldownFx's.

## Where the engines hang: x, z.
const ENGINES := [Vector2(-2.7, 1.5), Vector2(2.7, 1.5), Vector2(-2.7, -1.9), Vector2(2.7, -1.9)]


static func build(team_col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Dropship"
	var paint := PropLook.body(NpcLook.STRUCTURE[0], 0.05)
	var trim := PropLook.trim(NpcLook.STRUCTURE[1], 0.05)
	var lamp := PropLook.light(CalldownFx.WALKER)
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Side profiles are drawn in X and Y; turned, X runs from nose to tail.
	var side := Basis(Vector3.UP, -PI / 2.0)
	_part(n, "Hull", _profile("ship_hull", [Vector2(2.9, 0.10), Vector2(2.5, -0.40), Vector2(-2.4, -0.45), Vector2(-3.1, 0.05), Vector2(-2.9, 0.55), Vector2(-1.4, 0.80), Vector2(1.2, 0.80), Vector2(2.2, 0.50)], 2.2, 0.62), paint, Transform3D(side))
	_part(n, "Spine", _profile("ship_spine", [Vector2(1.0, 0.70), Vector2(0.7, 1.05), Vector2(-2.3, 1.05), Vector2(-3.4, 1.45), Vector2(-3.6, 1.35), Vector2(-2.9, 0.55), Vector2(-1.4, 0.70)], 0.55, 0.8), trim, Transform3D(side))
	_part(n, "Glass", _profile("ship_glass", [Vector2(2.62, 0.26), Vector2(2.25, 0.60), Vector2(1.35, 0.93), Vector2(1.25, 0.66), Vector2(2.3, 0.22)], 1.45, 0.7), PropLook.team_light(team_col), Transform3D(side))
	for z in [1.5, -1.9]:
		_part(n, "Wing%d" % int(z), _profile("ship_wing", [Vector2(-2.9, 0.02), Vector2(-1.0, 0.24), Vector2(1.0, 0.24), Vector2(2.9, 0.02), Vector2(2.9, -0.16), Vector2(1.0, -0.12), Vector2(-1.0, -0.12), Vector2(-2.9, -0.16)], 1.0, 1.0), trim, Transform3D(Basis.IDENTITY, Vector3(0, 0.12, z)))
	var engines := Node3D.new()
	engines.name = "Engines"
	n.add_child(engines)
	for i in ENGINES.size():
		var at := Vector3(ENGINES[i].x, 0.0, ENGINES[i].y)
		_part(n, "Duct%d" % i, PropLook.cyl(0.62, 0.72, 0.9, 16), paint, Transform3D(Basis.IDENTITY, at))
		_part(n, "Collar%d" % i, PropLook.cyl(0.76, 0.70, 0.16, 16), trim, Transform3D(Basis.IDENTITY, at + Vector3(0, -0.42, 0)))
		_part(n, "Cap%d" % i, PropLook.cyl(0.24, 0.52, 0.22, 12), trim, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.54, 0)))
		_part(n, "Core%d" % i, PropLook.cyl(0.56, 0.56, 0.05, 16), lamp, Transform3D(Basis.IDENTITY, at + Vector3(0, -0.49, 0)))
		var mouth := Node3D.new()
		engines.add_child(mouth)
		mouth.position = at + Vector3(0, -0.5, 0)
	for x in [-0.75, 0.75]:
		_part(n, "Clamp%d" % int(x * 4), PropLook.box(Vector3(0.24, 0.5, 1.5)), trim, Transform3D(Basis(Vector3.BACK, x * 0.25), Vector3(x, -0.62, 0)))
	var winch := _part(n, "Winch", PropLook.cyl(0.24, 0.24, 1.3, 12), trim, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, -0.55, 0)))
	winch.set_meta("sharp", true)
	return n


static func _part(root: Node3D, title: String, mesh: Mesh, mat: Material, at: Transform3D) -> MeshInstance3D:
	var mi := AbilityFx._mesh(root, mesh, mat, Vector3.ZERO, Vector3.ZERO)
	mi.name = title
	mi.transform = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.set_meta("shadows", true)
	return mi


## A shape cut out of `outline` (X, Y), `wide` deep, whose top is `top` as deep.
static func _profile(key: String, outline: Array, wide: float, top: float) -> ArrayMesh:
	return RiseFx.cut(key, PackedVector2Array(outline), wide, top)
