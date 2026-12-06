class_name TrussFx
extends RefCounted
## Looks for Truss's constructs (abilities/truss_kit.gd): the Arc Turret
## tripod, the Keystone pylon and its field ring, the Tripwire puck, and the
## bolt, pulse and blast effects. Girder green steel with hazard amber, in
## the "Ryan's Relay" style (DarkRelay materials). Visual only: the server
## never builds any of this (Game.presentation is off there).

const GREEN := Color("3E7C59")
const AMBER := Color("FFB000")
const ARC := Color("8CFFC0")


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


static func _ring(parent: Node3D, r: float, w: float, y: float, mat: Material) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.01, r - w)
	tm.outer_radius = r + w
	return _mesh(parent, tm, Vector3(0, y, 0), mat)


## Builds the look of a turret or pylon as a child of `u` and returns it.
static func dress_build(u: Node3D, role: String) -> Node3D:
	var root := Node3D.new()
	root.name = "TrussLook"
	u.add_child(root)
	var team_col: Color = Game.team_color(u.get("team") if u.get("team") != null else 0)
	var hull := DarkRelay.hull_mat(GREEN.darkened(0.35))
	if role == "turret":
		# A folding tripod with a stubby arc emitter on a swivel head.
		for k in 3:
			var leg := _box(root, Vector3(0.08, 0.95, 0.08), Vector3(0, 0.42, 0), hull)
			leg.rotation = Vector3(0.45, k * TAU / 3.0, 0)
			leg.position = Vector3(sin(k * TAU / 3.0) * 0.28, 0.42, cos(k * TAU / 3.0) * 0.28)
		var head := Node3D.new()
		head.name = "Head"
		head.position.y = 0.95
		root.add_child(head)
		_box(head, Vector3(0.5, 0.32, 0.5), Vector3.ZERO, hull)
		_box(head, Vector3(0.12, 0.12, 0.55), Vector3(0, 0.02, 0.45), DarkRelay.hull_mat(DarkRelay.HULL_EDGE))
		var coil := _cyl(head, 0.1, 0.1, 0.18, Vector3(0, 0.02, 0.78), DarkRelay.glow_mat(ARC, 3.0))
		coil.rotation.x = PI / 2.0
		_box(head, Vector3(0.52, 0.06, 0.06), Vector3(0, 0.12, -0.2), DarkRelay.glow_mat(AMBER, 1.8))
		_ring(root, 0.5, 0.03, 0.05, DarkRelay.glow_mat(team_col, 1.6))
	else:
		# A tall capstone pylon on a heavy foot, a power core, and the field ring.
		_cyl(root, 0.55, 0.75, 0.4, Vector3(0, 0.2, 0), hull)
		_cyl(root, 0.32, 0.45, 2.2, Vector3(0, 1.5, 0), hull)
		var cap := CylinderMesh.new()
		cap.top_radius = 0.0
		cap.bottom_radius = 0.6
		cap.height = 0.7
		_mesh(root, cap, Vector3(0, 2.95, 0), DarkRelay.hull_mat(GREEN))
		var core := SphereMesh.new()
		core.radius = 0.22
		core.height = 0.44
		var c := _mesh(root, core, Vector3(0, 1.6, 0.36), DarkRelay.glow_mat(AMBER, 3.5))
		c.name = "Core"
		for k in 4:
			var stripe := _box(root, Vector3(0.1, 0.5, 0.02), Vector3(sin(k * TAU / 4.0) * 0.4, 1.0, cos(k * TAU / 4.0) * 0.4), DarkRelay.glow_mat(AMBER, 1.6))
			stripe.rotation.y = k * TAU / 4.0
		var field_r := 7.0
		var a = u.get("ability")
		if a != null:
			field_r = a.field_radius
		var spin := Node3D.new()
		spin.name = "Field"
		root.add_child(spin)
		_ring(spin, field_r, 0.06, 0.08, DarkRelay.glow_mat(AMBER, 2.0))
		_ring(spin, field_r - 0.35, 0.025, 0.08, DarkRelay.glow_mat(team_col, 1.4))
		for k in 12:
			var tick := _box(spin, Vector3(0.12, 0.04, 0.5), Vector3(sin(k * TAU / 12.0) * (field_r - 0.2), 0.09, cos(k * TAU / 12.0) * (field_r - 0.2)), DarkRelay.glow_mat(AMBER, 1.6))
			tick.rotation.y = k * TAU / 12.0
	return root


## Per frame: the turret head scans, the pylon's field ring turns and its
## core pulses. A turret still building sits folded low.
static func animate_build(root: Node3D, role: String, delta: float, built: bool) -> void:
	if role == "turret":
		var head := root.get_node_or_null("Head")
		if head != null:
			head.rotation.y += delta * 0.9
		root.scale = root.scale.lerp(Vector3.ONE if built else Vector3(1, 0.55, 1), minf(1.0, delta * 8.0))
	else:
		var f := root.get_node_or_null("Field")
		if f != null:
			f.rotation.y += delta * 0.35
		var core := root.get_node_or_null("Core") as MeshInstance3D
		if core != null and core.material_override is StandardMaterial3D:
			var t := Time.get_ticks_msec() / 1000.0
			(core.material_override as StandardMaterial3D).emission_energy_multiplier = 2.5 + 1.5 * sin(t * 4.0)


## A flat puck with an amber eye; Truss's own team also sees a faint laser
## ring at its trigger reach.
static func dress_mine(u: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "TripwireLook"
	u.add_child(root)
	_cyl(root, 0.26, 0.3, 0.1, Vector3(0, 0.05, 0), DarkRelay.hull_mat(GREEN.darkened(0.3)))
	var eye := SphereMesh.new()
	eye.radius = 0.06
	eye.height = 0.12
	_mesh(root, eye, Vector3(0, 0.12, 0), DarkRelay.glow_mat(AMBER, 3.0))
	var p = Game.player
	var team = u.get("team")
	if p != null and is_instance_valid(p) and team != null and p.team == team:
		var a = u.get("ability")
		var reach: float = a.trigger_radius if a != null else 1.2
		var m := DarkRelay.glow_mat(AMBER, 1.2)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.45
		_ring(root, reach, 0.02, 0.04, m)
	return root


## An arc bolt from a turret to its target: a short jagged glowing line.
static func bolt(from: Vector3, to: Vector3) -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(from, 0.18)
	if root == null:
		return
	var a := Vector3(0, 1.0, 0)
	var b := to - from + Vector3(0, 0.9, 0)
	var steps := 5
	var last := a
	for i in range(1, steps + 1):
		var t := float(i) / float(steps)
		var p := a.lerp(b, t)
		if i < steps:
			p += Vector3(randf_range(-0.2, 0.2), randf_range(-0.15, 0.15), randf_range(-0.2, 0.2))
		var seg := last.distance_to(p)
		if seg > 0.01:
			var mi := _box(root, Vector3(0.06, 0.06, seg), (last + p) * 0.5, DarkRelay.glow_mat(ARC, 4.0))
			# Local to the root (look_at_from_position would take these as
			# world coordinates and draw the bolt near the map's center).
			var up := Vector3.UP if absf((p - last).normalized().y) < 0.95 else Vector3.RIGHT
			mi.basis = Basis.looking_at(p - last, up)
		last = p


## A flat shock ring (turret pulse, mine blast, Keystone landing).
static func shock(pos: Vector3, r: float, col := ARC) -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(pos, 0.5)
	if root != null:
		AbilityFx.nova(root, Vector3(0, 0.15, 0), col, r)
