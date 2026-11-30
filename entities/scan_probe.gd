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
	life -= delta
	if life <= 0.0:
		die(null)


## Starts revealing, and blinds enemy wards in the circle for as long as it lasts.
func _arm() -> void:
	sight_radius = scan_radius
	# Walls block the scan like any sight: wards behind one stay unjammed.
	var blk := SightBlockers.current()
	var o := Vector2(global_position.x, global_position.z)
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_ward and u.team != team \
				and Game.flat_dist(u.global_position, global_position) <= scan_radius + u.radius \
				and blk.can_see_point(o, Vector2(u.global_position.x, u.global_position.z), u.radius):
			u.blind_time = maxf(u.blind_time, life)
	Game.emit_fx("scan", self, null, {"radius": scan_radius})
	if _ring != null:
		_ring.visible = true


func _build_visual() -> void:
	var orb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.22
	sph.height = 0.44
	orb.mesh = sph
	orb.position.y = 1.5
	_orb_mat = DarkRelay.glow_mat(team_color, 2.5)
	orb.material_override = _orb_mat
	add_child(orb)

	var halo := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.38
	halo.mesh = torus
	halo.position.y = 1.5
	halo.material_override = DarkRelay.glow_mat(DarkRelay.SIGNAL, 1.8)
	add_child(halo)

	# The scanned circle, shown to both teams once it arms.
	_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = scan_radius - 0.06
	ring.outer_radius = scan_radius + 0.06
	_ring.mesh = ring
	_ring.position.y = 0.09
	_ring.scale.y = 0.05
	_ring.material_override = make_ground_mat(Color(team_color, 0.3))
	_ring.visible = arm_left <= 0.0
	add_child(_ring)


## Visual only: the orb pulses while it scans.
func _process(delta: float) -> void:
	super._process(delta)
	if _orb_mat != null:
		_orb_mat.emission_energy_multiplier = 2.0 + 1.5 * sin(Time.get_ticks_msec() * 0.008)
	if _ring != null and puppet:
		_ring.visible = sight_radius > 0.0


## The bar shows time left.
func _update_bar() -> void:
	super._update_bar()
	if _bar_fill != null and max_life > 0.0:
		var r := clampf(life / max_life, 0.0, 1.0)
		_bar_fill.scale.x = maxf(r, 0.001)
		_bar_fill.position.x = -(1.0 - r) * bar_width * 0.5
