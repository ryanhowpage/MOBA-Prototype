class_name TrussModel
extends RefCounted
## The models of what Truss builds: the Arc Turret, the Keystone, the
## Tripwire and one panel of the Blast Wall. Each function returns the simple parts the scripts pose and light
## (TrussFx.animate_build), then swaps them for the sculpted meshes built in
## Blender (NpcSculpt, tools/npc_meshes ids truss_turret, truss_pylon,
## truss_tripwire and truss_wall). TrussFx adds the ground rings and field marks, whose sizes
## follow the ability data. Visual only.
##
## Site white shells over dark steel like Truss himself, with hazard amber,
## teal lattice and lit team strips. Pivots for animation sit after the parts:
##   turret   Leg0..Leg2 (hips; +Z points outward), Head, Head/Barrel (slide
##            it along Z to recoil)
##   pylon    Foot0..Foot3 (outrigger hinges; +Z points outward), CoreRing
##            (spins round the core), Cap (the keystone on top)
##   tripwire Claw0..Claw2 (hinges; +Z points outward), Spool (the wire drum
##            and the eye)
##   wall     Crown (the top course; slides up out of the panel)

const AMBER := TrussFx.AMBER
## [paint, trim, box roundness, ink width], as in NpcLook.
## The sculpts bring every
## color themselves, so the paint under them is plain white.
const LOOK := [Color.WHITE, Color("2A2C30"), 0.35, 0.014]
## The Tripwire is a hand's breadth tall: a finer outline.
const MINE_INK := 0.007
## The width a Blast Wall panel is modeled at (m), and how far every second
## panel's crown stands above its neighbors.
const PANEL := 1.25
const CROWN_STEP := 0.3

static var _paints := {}
static var _trim: StandardMaterial3D
static var _detail: StandardMaterial3D


static func paint(ink: float = LOOK[3]) -> StandardMaterial3D:
	if not _paints.has(ink):
		_paints[ink] = ArtDirection.paint_mat(LOOK[0])
		ArtDirection.add_ink(_paints[ink], ink)
	return _paints[ink]


static func trim() -> StandardMaterial3D:
	if _trim == null:
		_trim = ArtDirection.trim_mat(LOOK[1])
		ArtDirection.add_ink(_trim, LOOK[3])
	return _trim


## Plain white for the sculpt's small marks (chevrons, bolts, vents), which
## bring their own color and would drown in an ink outline.
static func detail() -> StandardMaterial3D:
	if _detail == null:
		_detail = ArtDirection.trim_mat(Color.WHITE)
		_detail.metallic = 0.1
		_detail.roughness = 0.55
	return _detail


static func turret(team_col: Color) -> Node3D:
	var root := Node3D.new()
	for k in 3:
		var a := k * TAU / 3.0
		var leg := _box(root, Vector3(0.08, 0.95, 0.08), Vector3(sin(a) * 0.28, 0.42, cos(a) * 0.28), paint())
		leg.rotation = Vector3(0.45, a, 0)
	var head := _pivot(root, "Head", Vector3(0, 0.95, 0))
	_box(head, Vector3(0.5, 0.32, 0.5), Vector3.ZERO, paint())
	_box(head, Vector3(0.12, 0.12, 0.55), Vector3(0, 0.02, 0.45), trim())
	var coil := _cyl(head, 0.1, 0.1, 0.18, Vector3(0, 0.02, 0.78), DarkRelay.glow_mat(TrussFx.ARC, TrussFx.COIL_GLOW))
	coil.rotation.x = PI / 2.0
	coil.name = "Coil"
	_box(head, Vector3(0.52, 0.06, 0.06), Vector3(0, 0.12, -0.2), DarkRelay.glow_mat(AMBER, 1.4)).name = "Lamp"
	_box(head, Vector3(0.52, 0.03, 0.2), Vector3(0, 0.02, 0.0), _team(team_col)).name = "TeamLight"
	_box(head, Vector3.ONE * 0.02, Vector3.ZERO, detail()).name = "Detail"
	for k in 3:
		var a := k * TAU / 3.0
		_pivot(root, "Leg%d" % k, Vector3(sin(a) * 0.15, 0.64, cos(a) * 0.15), a)
	_pivot(head, "Barrel", Vector3(0, 0.02, 0.2))
	return _finish(root, "truss_turret")


static func pylon(team_col: Color) -> Node3D:
	var root := Node3D.new()
	_cyl(root, 0.55, 0.75, 0.4, Vector3(0, 0.2, 0), paint())
	_cyl(root, 0.32, 0.45, 2.2, Vector3(0, 1.5, 0), paint())
	_cyl(root, 0.0, 0.6, 0.7, Vector3(0, 2.95, 0), trim())
	_ball(root, 0.22, Vector3(0, 1.6, 0.36), DarkRelay.glow_mat(AMBER, 1.8)).name = "Core"
	var lamp := DarkRelay.glow_mat(AMBER, 1.3)
	for k in 4:
		var a := k * TAU / 4.0
		var stripe := _box(root, Vector3(0.1, 0.5, 0.02), Vector3(sin(a) * 0.4, 1.0, cos(a) * 0.4), lamp)
		stripe.rotation.y = a
		if k == 0:
			stripe.name = "Lamp"
	_cyl(root, 0.4, 0.4, 0.06, Vector3(0, 2.3, 0), _team(team_col)).name = "TeamLight"
	_box(root, Vector3.ONE * 0.02, Vector3(0, 1.0, 0), detail()).name = "Detail"
	for k in 4:
		var a := (k + 0.5) * TAU / 4.0
		_pivot(root, "Foot%d" % k, Vector3(sin(a) * 0.48, 0.27, cos(a) * 0.48), a)
	_pivot(root, "CoreRing", Vector3(0, 1.6, 0))
	_pivot(root, "Cap", Vector3(0, 2.6, 0))
	return _finish(root, "truss_pylon")


static func tripwire(team_col: Color) -> Node3D:
	var root := Node3D.new()
	_cyl(root, 0.26, 0.3, 0.1, Vector3(0, 0.05, 0), paint(MINE_INK))
	_ball(root, 0.06, Vector3(0, 0.12, 0), DarkRelay.glow_mat(AMBER, 2.0)).name = "Eye"
	_cyl(root, 0.2, 0.2, 0.02, Vector3(0, 0.1, 0), _team(team_col)).name = "TeamLight"
	_box(root, Vector3.ONE * 0.02, Vector3(0, 0.05, 0), detail()).name = "Detail"
	for k in 3:
		var a := k * TAU / 3.0
		_pivot(root, "Claw%d" % k, Vector3(sin(a) * 0.2, 0.07, cos(a) * 0.2), a)
	_pivot(root, "Spool", Vector3(0, 0.085, 0))
	return _finish(root, "truss_tripwire")


## One panel of the Blast Wall, PANEL wide along X and the same from both
## sides, lit at the foot in the team's color, at the top in `edge` and on its
## hazard band in `accent`.
static func wall_panel(team_col: Color, edge: Color, accent: Color) -> Node3D:
	var root := Node3D.new()
	_box(root, Vector3(PANEL - 0.06, 1.9, 0.28), Vector3(0, 0.95, 0), paint())
	for k in 2:
		var stripe := _box(root, Vector3(PANEL * 0.7, 0.14, 0.3), Vector3(0, 0.45 + k * 0.9, 0), DarkRelay.glow_mat(accent, 1.6))
		stripe.rotation.z = 0.5
		if k == 0:
			stripe.name = "Lamp"
	_box(root, Vector3(PANEL, 0.12, 0.42), Vector3(0, 0.06, 0), _team(team_col)).name = "TeamLight"
	_box(root, Vector3(PANEL, 0.08, 0.32), Vector3(0, 1.8, 0), DarkRelay.glow_mat(edge, 2.0)).name = "Edge"
	_box(root, Vector3.ONE * 0.02, Vector3(0, 0.95, 0), detail()).name = "Detail"
	_pivot(root, "Crown", Vector3(0, 1.6, 0))
	return _finish(root, "truss_wall")


## Soft-rounds the box parts (what shows if a sculpted set is missing or
## stale), then swaps every part for its sculpted pieces.
static func _finish(root: Node3D, id: String) -> Node3D:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is BoxMesh:
			ArtDirection._soften(mi, LOOK[2])
	NpcSculpt.apply(root, id, LOOK)
	return root


static func _team(col: Color) -> StandardMaterial3D:
	return DarkRelay.glow_mat(col, ArtDirection.TEAM_ENERGY)


static func _pivot(parent: Node3D, title: String, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = title
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n


static func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _mesh(parent, bm, pos, mat)


static func _cyl(parent: Node3D, top: float, bottom: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = h
	return _mesh(parent, cm, pos, mat)


static func _ball(parent: Node3D, r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return _mesh(parent, s, pos, mat)
