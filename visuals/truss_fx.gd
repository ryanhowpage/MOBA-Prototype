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
## The white-hot heart of an Arc Turret bolt.
const BOLT_CORE := Color("EAFFF4")
## How long a turret keeps tracking its last bolt target with no new shot.
const AIM_HOLD_MS := 2500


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
		coil.name = "Coil"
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


## Per frame: the turret head scans for work, but once it has fired it
## turns to face its target and follows it while the viewer sees it (no
## spinning while it shoots),
## kicking back and flaring its coil on each bolt. The pylon's field ring
## turns and its core pulses. A turret still building sits folded low.
static func animate_build(root: Node3D, role: String, delta: float, built: bool) -> void:
	if role == "turret":
		var head := root.get_node_or_null("Head") as Node3D
		if head != null:
			var u = root.get_parent()
			var now := Time.get_ticks_msec()
			var tgt = _aim_target(u, now)
			if tgt != null:
				var lp := root.to_local(tgt.global_position)
				if Vector2(lp.x, lp.z).length() > 0.05:
					head.rotation.y = lerp_angle(head.rotation.y, atan2(lp.x, lp.z), minf(1.0, delta * 16.0))
			else:
				head.rotation.y += delta * 0.9
			var since := float(now - int(u.get_meta("truss_fire_ms", -100000))) / 1000.0
			var kick := 0.1 * clampf(1.0 - since / 0.14, 0.0, 1.0)
			head.position = Vector3(0, 0.95, 0) - head.basis.z * kick
			var coil := head.get_node_or_null("Coil") as MeshInstance3D
			if coil != null and coil.material_override is StandardMaterial3D:
				(coil.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 + 7.0 * clampf(1.0 - since / 0.2, 0.0, 1.0)
		root.scale = root.scale.lerp(Vector3.ONE if built else Vector3(1, 0.55, 1), minf(1.0, delta * 8.0))
	else:
		var f := root.get_node_or_null("Field")
		if f != null:
			f.rotation.y += delta * 0.35
		var core := root.get_node_or_null("Core") as MeshInstance3D
		if core != null and core.material_override is StandardMaterial3D:
			var t := Time.get_ticks_msec() / 1000.0
			(core.material_override as StandardMaterial3D).emission_energy_multiplier = 2.5 + 1.5 * sin(t * 4.0)


## The unit turret `u` is tracking: its last bolt target while that is
## alive, seen by the viewer, recent (AIM_HOLD_MS) and near (bolt range plus
## a step), else null. An unseen target counts as none, so the head goes
## back to scanning and never points at or reacts to a hidden unit.
static func _aim_target(u, now: int):
	if u == null or not is_instance_valid(u) or not u.has_meta("truss_aim"):
		return null
	var tgt = u.get_meta("truss_aim")
	if tgt == null or not AbilityFx.viewer_sees(tgt) or not tgt.get("alive"):
		return null
	if now - int(u.get_meta("truss_fire_ms", 0)) > AIM_HOLD_MS:
		return null
	var a = u.get("ability")
	var reach: float = (a.bolt_range if a != null else 6.0) + 1.5
	if Game.flat_dist(u.global_position, tgt.global_position) > reach:
		return null
	return tgt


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


## An Arc Turret bolt: the turret snaps its head to the target, its coil
## flares and spits amber sparks, and a white-hot charge packet in a
## spinning green frame (a little work-drone "rivet") streaks to the target
## trailing green motes and falling amber sparks, riding a faint crackling
## arc. It homes on the target as it moves and bursts on arrival. Online,
## puppets get the same call from the "truss_bolt" event (fx_director).
static func bolt(turret, target, to: Vector3) -> void:
	if turret == null or not is_instance_valid(turret):
		return
	turret.set_meta("truss_aim", target)
	turret.set_meta("truss_fire_ms", Time.get_ticks_msec())
	if not AbilityFx.enabled():
		return
	var base: Vector3 = turret.global_position
	var dir := Vector3(to.x - base.x, 0.0, to.z - base.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var muzzle := base + Vector3(0, 0.97, 0) + dir * 0.88
	# Homes on the target only while the viewer sees it; once it is hidden
	# (stealth, fog) or gone, the bolt keeps to the last place it was seen.
	var seen_at := [to + Vector3(0, 0.9, 0)]
	var chest := func() -> Vector3:
		if target != null and AbilityFx.viewer_sees(target):
			seen_at[0] = target.global_position + Vector3(0, 0.9, 0)
		return seen_at[0]
	var hit: Vector3 = chest.call()
	var travel := clampf(muzzle.distance_to(hit) / 22.0, 0.1, 0.3)
	var root := AbilityFx.spawn_root(muzzle, travel + 0.7)
	if root == null:
		return
	# Muzzle: a green flash and a forward cone of amber sparks.
	AbilityFx.flash(root, Vector3.ZERO, ARC, 0.6, 0.12)
	AbilityFx.particles(root, {"tex": "spark", "col": AMBER, "amount": 10, "life": 0.22, "speed": 5.0,
		"dir": dir + Vector3(0, 0.15, 0), "spread": 30.0, "size": 0.05, "once": true, "damping": 8.0})
	# The faint arc it rides: two kinked strands that flicker out quickly.
	var side := dir.cross(Vector3.UP)
	for strand in 2:
		var last := muzzle
		for i in range(1, 4):
			var k := float(i) / 3.0
			var p := muzzle.lerp(hit, k)
			if i < 3:
				p += side * randf_range(-0.22, 0.22) + Vector3(0, randf_range(-0.12, 0.16), 0)
			AbilityFx.beam(last, p, ARC if strand == 0 else AMBER, 0.12, 0.022 if strand == 0 else 0.014)
			last = p
	# The packet: a hot core, a spinning frame and two world-space trails.
	var pk := Node3D.new()
	root.add_child(pk)
	var core := SphereMesh.new()
	core.radius = 0.14
	core.height = 0.28
	var core_mi := MeshInstance3D.new()
	core_mi.mesh = core
	core_mi.material_override = DarkRelay.glow_mat(BOLT_CORE, 8.0)
	core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pk.add_child(core_mi)
	var frame := AbilityFx.particles(pk, {"tex": "frame", "col": ARC, "amount": 2, "life": 0.1, "speed": 0.0,
		"size": 0.62, "grow": 1.0, "spin": true})
	var halo := AbilityFx.particles(pk, {"tex": "dot", "col": ARC, "amount": 3, "life": 0.08, "speed": 0.0,
		"size": 0.7, "grow": 1.0})
	var motes := AbilityFx.particles(pk, {"tex": "dot", "col": ARC, "amount": 40, "life": 0.3, "speed": 0.25,
		"sphere": 0.06, "size": 0.24, "world": true})
	var sparks := AbilityFx.particles(pk, {"tex": "spark", "col": AMBER, "amount": 16, "life": 0.34, "speed": 1.6,
		"spread": 180.0, "size": 0.055, "gravity": Vector3(0, -7, 0), "world": true})
	pk.global_position = muzzle
	var fly := func(k: float) -> void:
		if is_instance_valid(pk):
			pk.global_position = muzzle.lerp(chest.call(), k)
	var land := func() -> void:
		if not is_instance_valid(pk):
			return
		core_mi.visible = false
		frame.emitting = false
		halo.emitting = false
		motes.emitting = false
		sparks.emitting = false
		_bolt_hit(chest.call(), dir)
	var tw := pk.create_tween()
	tw.tween_method(fly, 0.0, 1.0, travel)
	tw.tween_callback(land)


## Where a bolt lands: a bright flash, a burst of green and amber sparks
## a spinning frame, and a small green shock ring on the ground under it.
static func _bolt_hit(at: Vector3, dir: Vector3) -> void:
	var root := AbilityFx.spawn_root(at, 0.6)
	if root == null:
		return
	AbilityFx.flash(root, Vector3.ZERO, BOLT_CORE, 1.1, 0.16)
	AbilityFx.flash(root, Vector3.ZERO, ARC, 1.7, 0.24)
	AbilityFx.particles(root, {"tex": "spark", "col": ARC, "amount": 22, "life": 0.32, "speed": 4.5,
		"dir": -dir + Vector3(0, 0.4, 0), "spread": 75.0, "size": 0.05, "once": true, "damping": 6.0})
	AbilityFx.particles(root, {"tex": "spark", "col": AMBER, "amount": 12, "life": 0.4, "speed": 3.2,
		"spread": 180.0, "size": 0.06, "once": true, "gravity": Vector3(0, -8, 0)})
	AbilityFx.particles(root, {"tex": "frame", "col": ARC, "amount": 1, "life": 0.22, "speed": 0.0,
		"size": 1.3, "grow_out": true, "once": true, "spin": true})
	AbilityFx.shock_ring(root, Vector3(0, -at.y, 0), ARC, 0.9, 0.3, 0.12)


## A flat shock ring (turret pulse, mine blast, Keystone landing).
static func shock(pos: Vector3, r: float, col := ARC) -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(pos, 0.5)
	if root != null:
		AbilityFx.nova(root, Vector3(0, 0.15, 0), col, r)
