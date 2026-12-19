class_name ScanProbe
extends Unit
## Survey Drone's probe: a small drone that hovers over a spot, and after a
## short arming delay reveals the fog in a circle for a few seconds. It sees
## stealthed units (wards) anywhere in that circle it has a clear line to, and
## those enemy wards are blinded (reveal nothing) until it leaves. It can't be targeted or hurt.
## Enemies can see it like any other unit, so the scan is readable.

var life := 4.0
var max_life := 4.0
## Seconds before it starts revealing.
var arm_left := 0.5
## How far it reveals once armed.
var scan_radius := 8.0
var _orb_mat: StandardMaterial3D
var _ring: MeshInstance3D


func configure(t: int, reveal_radius_m: float, arm_delay: float, duration: float) -> void:
	team = t
	unit_name = "Scan Probe"
	scan_radius = reveal_radius_m
	arm_left = arm_delay
	max_life = duration
	life = duration
	sight_radius = 0.0
	true_sight = true
	targetable = false
	max_hp = 1.0
	hp = 1.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.25
	bar_width = 0.6
	bar_height_offset = 1.9


func take_damage(_amount: float, _source, _kind: int = DMG_KINETIC) -> float:
	return 0.0


func _simulate(delta: float) -> void:
	if not alive:
		return
	if arm_left > 0.0:
		arm_left -= delta
		if arm_left <= 0.0:
			_arm()
		return
	if sight_radius <= 0.0:
		_arm()
	_blind_wards()
	life -= delta
	if life <= 0.0:
		die(null)


## Starts revealing, and blinds enemy wards in the circle for as long as it lasts.
func _arm() -> void:
	sight_radius = scan_radius
	_blind_wards()
	Game.emit_fx("scan", self, null, {"radius": scan_radius})
	if _ring != null:
		_ring.visible = true


func _blind_wards() -> void:
	# Walls block the scan like any sight: wards behind one stay unjammed.
	var blk := SightBlockers.current()
	var o := Vector2(global_position.x, global_position.z)
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_ward and not (u is NullBuoy) and u.team != team \
				and Game.flat_dist(u.global_position, global_position) <= scan_radius + u.radius \
				and blk.can_see_point(o, Vector2(u.global_position.x, u.global_position.z), u.radius):
			u.blind_time = maxf(u.blind_time, life)


## Lit Hull look: a small painted probe drone (body, two vanes, a lens that
## pulses while it scans) with a lit team band, hovering over a turning
## gimbal of scan pips. The scanned area keeps its sight-shaped outline.
func _build_visual() -> void:
	var look: Array = PropLook.GEAR
	var probe := Node3D.new()
	probe.name = "Probe"
	probe.position.y = 1.5
	add_child(probe)
	var paint := PropLook.body(look[0], 0.025)
	var trim := PropLook.trim(look[1], 0.025)
	PropLook.part(probe, PropLook.ball(0.2), paint).scale = Vector3(1.0, 0.8, 1.0)
	PropLook.part(probe, PropLook.cyl(0.205, 0.205, 0.05), PropLook.team_light(team_color), Vector3.ZERO, Vector3.ZERO, false)
	for side in [-1.0, 1.0]:
		PropLook.part(probe, PropLook.box(Vector3(0.26, 0.04, 0.14)), trim, Vector3(side * 0.3, 0.02, 0), Vector3(0, 0, side * -12.0))
	_orb_mat = PropLook.light(DarkRelay.SIGNAL)
	PropLook.part(probe, PropLook.ball(0.07, 12), _orb_mat, Vector3(0, -0.15, 0), Vector3.ZERO, false)
	var gimbal := Node3D.new()
	gimbal.name = "Gimbal"
	probe.add_child(gimbal)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.31
	torus.outer_radius = 0.36
	torus.rings = 40
	torus.ring_segments = 8
	PropLook.part(gimbal, torus, trim, Vector3(0, -0.05, 0))
	var pip := PropLook.light(DarkRelay.SIGNAL)
	for k in 3:
		var a := TAU * k / 3.0
		PropLook.part(gimbal, PropLook.ball(0.04, 10), pip, Vector3(cos(a) * 0.335, -0.05, sin(a) * 0.335), Vector3.ZERO, false)
	PropLook.soften(probe, 0.45)
	PropLook.motes(probe, DarkRelay.SIGNAL, {"pos": Vector3(0, -0.2, 0), "sphere": 0.1, "amount": 6, "speed": 0.5, "dir": Vector3.DOWN, "life": 1.2, "size": 0.06})

	# The scanned circle, shown to both teams once it arms.
	_ring = MeshInstance3D.new()
	_build_scan_ring.call_deferred()
	_ring.position.y = 0.09
	_ring.scale.y = 0.05
	var ring_material := make_ground_mat(Color(team_color, 0.3))
	ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring.material_override = ring_material
	_ring.visible = arm_left <= 0.0
	add_child(_ring)


func _build_scan_ring() -> void:
	if not is_inside_tree() or not is_instance_valid(_ring):
		return
	var origin := Vector2(global_position.x, global_position.z)
	var polygon := SightBlockers.current().visibility_polygon(origin, scan_radius, 64)
	if polygon.size() < 3:
		_ring.mesh = null
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in polygon.size():
		var a := polygon[i] - origin
		var b := polygon[(i + 1) % polygon.size()] - origin
		var edge := [a, b, b.move_toward(Vector2.ZERO, 0.12), a.move_toward(Vector2.ZERO, 0.12)]
		for index in [0, 1, 2, 0, 2, 3]:
			surface.add_vertex(Vector3(edge[index].x, 0.0, edge[index].y))
	_ring.mesh = surface.commit()


## Visual only: the orb pulses while it scans.
func _process(delta: float) -> void:
	super._process(delta)
	if _orb_mat != null:
		_orb_mat.emission_energy_multiplier = 1.4 + 0.6 * sin(Time.get_ticks_msec() * 0.008)
	var g := get_node_or_null("Probe/Gimbal") as Node3D
	if g != null:
		g.rotation.y += delta * 1.6
	if _ring != null and puppet:
		_ring.visible = sight_radius > 0.0


## The bar shows time left.
func _update_bar() -> void:
	super._update_bar()
	if _bar_fill != null and max_life > 0.0:
		var r := clampf(life / max_life, 0.0, 1.0)
		_bar_fill.scale.x = maxf(r, 0.001)
		_bar_fill.position.x = -(1.0 - r) * bar_width * 0.5
