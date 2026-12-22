class_name SiegeWalkerModel
extends RefCounted
## The Siege Walker's body: an armored hull on two jointed legs with a siege
## cannon over its left shoulder. Presentation only; CalldownFx.walker_model
## adds the exhaust smoke. build() returns the walker wearing its sculpted
## meshes (NpcSculpt, tools/npc_meshes/npcs/siege_walker.py); without them
## the simple parts below draw. Team color only as light.
##
## CalldownFx moves these by name: Body, Body/Cannon (its flash comes from
## Cannon/Muzzle), LegL and LegR. More pivots for animation, at rest unless
## something moves them: KneeL/R and FootL/R (legs), Barrel (slides back in
## the Cannon's sleeve along Z), Hatch (hinged at its rear edge), Antenna,
## and FlapL/R (exhaust covers, hinged at their rear edge).

const INK := 0.026
## The structures' station ceramic, with an outline fine enough for the
## sculpted details.
const LOOK := [NpcLook.STRUCTURE[0], NpcLook.STRUCTURE[1], NpcLook.STRUCTURE[2], INK]
const SIZE := 1.3


static func build(team_col: Color, muzzle_mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "SiegeWalker"
	n.scale = Vector3.ONE * SIZE
	var paint := PropLook.body(LOOK[0], INK)
	var trim := PropLook.trim(LOOK[1], INK)
	var lit := PropLook.team_light(team_col)
	var body := _pivot(n, "Body", Vector3(0, 2.3, 0))
	PropLook.part(body, PropLook.box(Vector3(1.9, 1.0, 2.2)), paint)
	PropLook.part(body, PropLook.box(Vector3(2.0, 0.22, 2.3)), trim, Vector3(0, -0.42, 0))
	PropLook.part(body, PropLook.box(Vector3(1.6, 0.5, 1.6)), paint, Vector3(0, 0.7, -0.1))
	PropLook.part(body, PropLook.box(Vector3(1.3, 0.3, 0.2)), trim, Vector3(0, 0.15, 1.1))
	var visor := PropLook.part(body, PropLook.box(Vector3(1.1, 0.14, 0.08)), lit, Vector3(0, 0.15, 1.21))
	visor.name = "TeamLight"
	visor.set_meta("sharp", true)
	PropLook.part(body, PropLook.box(Vector3(2.04, 0.08, 0.5)), lit, Vector3(0, -0.2, -0.5)).set_meta("sharp", true)
	for side in [-1.0, 1.0]:
		PropLook.part(body, PropLook.box(Vector3(0.35, 0.3, 0.25)), trim, Vector3(side * 0.55, 0.3, -1.15))
	var gun := _pivot(body, "Cannon", Vector3(0.6, 0.75, 1.0))
	var along := Vector3(90, 0, 0)
	PropLook.part(gun, PropLook.cyl(0.18, 0.18, 1.8), trim, Vector3.ZERO, along)
	PropLook.part(gun, PropLook.cyl(0.24, 0.24, 0.3), paint, Vector3(0, 0, -0.55), along)
	PropLook.part(gun, PropLook.cyl(0.23, 0.23, 0.16), trim, Vector3(0, 0, 0.85), along)
	PropLook.part(gun, PropLook.cyl(0.15, 0.15, 0.04), muzzle_mat, Vector3(0, 0, 0.94), along).name = "Muzzle"
	_pivot(gun, "Barrel", Vector3.ZERO)
	_pivot(body, "Hatch", Vector3(-0.42, 0.95, -0.42))
	_pivot(body, "Antenna", Vector3(-0.66, 0.92, -0.72))
	for s in ["L", "R"]:
		var side := -1.0 if s == "L" else 1.0
		_pivot(body, "Flap" + s, Vector3(side * 0.55, 0.62, -1.29))
		var leg := _pivot(n, "Leg" + s, Vector3(side * 0.75, 1.9, 0))
		PropLook.part(leg, PropLook.box(Vector3(0.42, 0.42, 0.5)), trim)
		PropLook.part(leg, PropLook.box(Vector3(0.32, 1.1, 0.4)), paint, Vector3(0, -0.5, 0.15), Vector3(-15, 0, 0))
		var knee := _pivot(leg, "Knee" + s, Vector3(0, -1.05, 0.3))
		PropLook.part(knee, PropLook.ball(0.15), trim)
		PropLook.part(knee, PropLook.box(Vector3(0.1, 0.1, 0.06)), lit, Vector3(0, 0, 0.16))
		PropLook.part(knee, PropLook.box(Vector3(0.26, 0.95, 0.3)), trim, Vector3(0, -0.45, -0.15), Vector3(20, 0, 0))
		var foot := _pivot(knee, "Foot" + s, Vector3(0, -0.68, -0.27))
		PropLook.part(foot, PropLook.box(Vector3(0.6, 0.15, 0.9)), trim, Vector3(0, -0.12, 0.07))
	PropLook.soften(n, LOOK[2])
	NpcSculpt.apply(n, "siege_walker", LOOK)
	return n


static func _pivot(parent: Node3D, pivot_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = pivot_name
	n.position = pos
	parent.add_child(n)
	return n
