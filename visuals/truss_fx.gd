class_name TrussFx
extends RefCounted
## Looks for Truss's constructs (abilities/truss_kit.gd): the Arc Turret
## tripod, the Keystone pylon and its field ring, the Tripwire puck, and the
## bolt, pulse and blast effects. Lit Hull look (core/art_direction.gd):
## Truss's own Kestrel paint leaning girder green, dark trim, an ink outline,
## hazard amber light strips, and team color only as the lit ground ring.
## Ground reach shows as NpcCue markers (dashed edge, inward ticks, motes),
## not bare circles. Visual only: the server never builds any of this
## (Game.presentation is off there).

const GREEN := Color("3E7C68")
const AMBER := Color("FFB000")
const ARC := Color("8CFFDB")
## The white-hot heart of an Arc Turret bolt.
const BOLT_CORE := Color("EAFFF4")
## The turret coil's resting glow (it flares on each bolt).
const COIL_GLOW := 1.8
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


## Truss's painted construct steel (shared), and its dark trim.
static var _paint: StandardMaterial3D
static var _trim: StandardMaterial3D


static func paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = ArtDirection.paint_mat(ArtDirection.paint("truss", GREEN))
		ArtDirection.add_ink(_paint, 0.03)
	return _paint


static func trim() -> StandardMaterial3D:
	if _trim == null:
		_trim = ArtDirection.trim_mat(ArtDirection.trim("truss"))
		ArtDirection.add_ink(_trim, 0.03)
	return _trim


## Soft-rounds the box parts under `root` (Truss's faction roundness).
static func _round(root: Node3D) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is BoxMesh:
			ArtDirection._soften(mi, maxf(ArtDirection.roundness("truss"), 0.3))


## Builds the look of a turret or pylon as a child of `u` and returns it.
static func dress_build(u: Node3D, role: String) -> Node3D:
	var root := Node3D.new()
	root.name = "TrussLook"
	u.add_child(root)
	var team := int(u.get("team")) if u.get("team") != null else 0
	var team_col: Color = Game.team_color(team)
	var hull := paint()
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
		_box(head, Vector3(0.12, 0.12, 0.55), Vector3(0, 0.02, 0.45), trim())
		var coil := _cyl(head, 0.1, 0.1, 0.18, Vector3(0, 0.02, 0.78), DarkRelay.glow_mat(ARC, COIL_GLOW))
		coil.rotation.x = PI / 2.0
		coil.name = "Coil"
		_box(head, Vector3(0.52, 0.06, 0.06), Vector3(0, 0.12, -0.2), DarkRelay.glow_mat(AMBER, 1.4))
		root.add_child(ArtDirection.team_ring(team, team_col, 0.45))
	else:
		# A tall capstone pylon on a heavy foot, a power core, and the field ring.
		_cyl(root, 0.55, 0.75, 0.4, Vector3(0, 0.2, 0), hull)
		_cyl(root, 0.32, 0.45, 2.2, Vector3(0, 1.5, 0), hull)
		var cap := CylinderMesh.new()
		cap.top_radius = 0.0
		cap.bottom_radius = 0.6
		cap.height = 0.7
		_mesh(root, cap, Vector3(0, 2.95, 0), trim())
		var core := SphereMesh.new()
		core.radius = 0.22
		core.height = 0.44
		var c := _mesh(root, core, Vector3(0, 1.6, 0.36), DarkRelay.glow_mat(AMBER, 1.8))
		c.name = "Core"
		for k in 4:
			var stripe := _box(root, Vector3(0.1, 0.5, 0.02), Vector3(sin(k * TAU / 4.0) * 0.4, 1.0, cos(k * TAU / 4.0) * 0.4), DarkRelay.glow_mat(AMBER, 1.3))
			stripe.rotation.y = k * TAU / 4.0
		var field_r := 7.0
		var a = u.get("ability")
		if a != null:
			field_r = a.field_radius
		var spin := Node3D.new()
		spin.name = "Field"
		root.add_child(spin)
		# The field's reach: an amber marker (dashed edge crawling, inward
		# ticks, motes circling) with the team's lit ring just inside it.
		NpcCue.marker(spin, field_r, Color(AMBER, 0.8), 10, 0.08, 0.1)
		var band := ArtDirection.team_ring(team, team_col, field_r - 0.45)
		band.position.y = 0.07
		spin.add_child(band)
	_round(root)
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
				(coil.material_override as StandardMaterial3D).emission_energy_multiplier = COIL_GLOW + 3.0 * clampf(1.0 - since / 0.2, 0.0, 1.0)
		root.scale = root.scale.lerp(Vector3.ONE if built else Vector3(1, 0.55, 1), minf(1.0, delta * 8.0))
	else:
		var f := root.get_node_or_null("Field")
		if f != null:
			f.rotation.y += delta * 0.35
		var core := root.get_node_or_null("Core") as MeshInstance3D
		if core != null and core.material_override is StandardMaterial3D:
			var t := Time.get_ticks_msec() / 1000.0
			(core.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6 + 0.4 * sin(t * 4.0)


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
	_cyl(root, 0.26, 0.3, 0.1, Vector3(0, 0.05, 0), paint())
	var eye := SphereMesh.new()
	eye.radius = 0.06
	eye.height = 0.12
	_mesh(root, eye, Vector3(0, 0.12, 0), DarkRelay.glow_mat(AMBER, 2.0))
	var p = Game.player
	var team = u.get("team")
	if p != null and is_instance_valid(p) and team != null and p.team == team:
		var a = u.get("ability")
		var reach: float = a.trigger_radius if a != null else 1.2
		NpcCue.marker(root, reach, Color(AMBER, 0.45), 0, 0.04, 0.08)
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
	# The arc it rides: two strands of lightning that flicker out quickly.
	var lane := hit - muzzle
	if lane.length() > 0.1:
		var turned := Transform3D(Basis(Quaternion(Vector3.UP, lane.normalized())) * Basis.from_scale(Vector3(1, lane.length(), 1)), Vector3.ZERO)
		StrandFx.up(root, StrandFx.line(), StrandFx.tint(ARC), [[turned, 0.0, 0.20], [turned, 0.04, 0.12]], travel + 0.12,
			{"wriggle": 0.12, "wriggle_size": 9.0, "draw_time": travel})
	# The packet: a hot core, a spinning frame and two world-space trails.
	var pk := Node3D.new()
	root.add_child(pk)
	var core := SphereMesh.new()
	core.radius = 0.14
	core.height = 0.28
	var core_mi := MeshInstance3D.new()
	core_mi.mesh = core
	core_mi.material_override = DarkRelay.glow_mat(BOLT_CORE, 3.5)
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


## Where a bolt lands: a bright flash, lightning crawling over whatever it
## hit, and hot metal thrown back the way it came.
static func _bolt_hit(at: Vector3, dir: Vector3) -> void:
	var root := AbilityFx.spawn_root(at, 0.7)
	if root == null:
		return
	AbilityFx.flash(root, Vector3.ZERO, BOLT_CORE, 1.1, 0.16)
	AbilityFx.flash(root, Vector3.ZERO, ARC, 1.7, 0.24)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(ARC), [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.7)), 0.0, 0.2],
		[Transform3D(Basis(Vector3.BACK, 1.0) * Basis.from_scale(Vector3.ONE * 0.6)), 0.03, 0.16]], 0.3, {"wriggle": 0.2, "wriggle_size": 3.5, "spin": 9.0})
	TossFx.fling(root, TossFx.shard(), AMBER.darkened(0.5), AMBER, 8, Vector3.ZERO, {"out": 3.0, "up": 2.6, "size": 0.11, "life": 0.5, "heat": 1.8, "aim": -dir})


## What a construct does all at once, `r` wide. `cue` is the event: the
## turret's pulse, the mine's blast or the Keystone landing.
static func shock(pos: Vector3, r: float, col := ARC, cue := "") -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(pos, 1.3)
	if root == null:
		return
	var kit = preload("res://visuals/fx_kits/truss.gd")
	var rings := []
	for i in 2:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.2 + 0.5 * i, 0)), 0.04 * i, 0.36])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(col), rings, 0.38, {"swell": Vector2(0.15, 1.0), "wriggle": 0.05, "wriggle_size": 3.0})
	match cue:
		"truss_mine_blast":
			# The charge goes: the deck lifts and lightning tears out of it.
			kit.arcs(root, r * 0.62, 2.0, 9, 0.42)
			AbilityFx.flash(root, Vector3(0, 0.6, 0), BOLT_CORE, r * 1.3, 0.18)
			RiseFx.up(root, RiseFx.slab(), kit.DECK, AMBER, RiseFx.ring(8, r * 0.55, Vector3(1.0, 0.95, 1.0), 0.6), 0.75, 0.3, 0.87)
			kit.weld(root, Vector3(0, 0.3, 0), 18, 4.4, 5.0)
			kit.dust(root, PuffFx.ring(14, r * 0.5, 1.35, 3.2, 1.0), 0.85)
		"truss_keystone_land":
			# Tons of capstone: a ring of buckled deck, dust and a power surge.
			RayFx.light(root, StrandFx.tint(AMBER), [RayFx.column(Vector3.ZERO, 2.0, 9.0)], 0.4, {"floor": r * 0.7})
			RiseFx.up(root, RiseFx.slab(), kit.DECK, AMBER, RiseFx.ring(8, r * 0.46, Vector3(1.15, 1.05, 1.1), 0.6), 0.95, 0.3, 0.87)
			RiseFx.up(root, RiseFx.slab(), kit.DECK, AMBER, RiseFx.ring(12, r * 0.82, Vector3(1.05, 0.65, 1.0), 0.7, 0.06), 0.8, 0.3, 0.87)
			kit.arcs(root, r * 0.7, 1.8, 10, 0.5)
			kit.weld(root, Vector3(0, 0.5, 0), 16, 4.6, 5.0)
			kit.dust(root, PuffFx.ring(18, r * 0.55, 1.7, 4.2, 0.9), 1.0)
		_:
			kit.arcs(root, r * 0.72, 1.4, 9, 0.36)
			kit.weld(root, Vector3(0, 0.7, 0), 10, 3.2, 3.0)
			kit.dust(root, PuffFx.ring(9, r * 0.45, 1.0, 2.4, 0.4), 0.65)
