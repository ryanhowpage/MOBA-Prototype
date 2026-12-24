class_name ScanProbe
extends Unit
## Survey Drone's probe: a small drone that hovers over a spot, and after a
## short arming delay reveals the fog in a circle for a few seconds. It sees
## stealthed units (wards) anywhere in that circle, and enemy wards inside it
## are blinded (reveal nothing) until it leaves. It can't be targeted or hurt.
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
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_ward and u.team != team \
				and Game.flat_dist(u.global_position, global_position) <= scan_radius + u.radius:
			u.blind_time = maxf(u.blind_time, life)
	Game.emit_fx("scan", self, null, {"radius": scan_radius})
	if _ring != null:
		_ring.visible = true


## The probe (SharedGear.scan_probe): its eye pulses while it scans and its
## sensor ring turns.
func _build_visual() -> void:
	var probe := SharedGear.scan_probe(team_color)
	probe.name = "Probe"
	probe.position.y = 1.5
	add_child(probe)
	_orb_mat = SharedGear.mat(probe, "Lens")
	PropLook.motes(probe, DarkRelay.SIGNAL, {"pos": Vector3(0, -0.2, 0), "sphere": 0.1, "amount": 6, "speed": 0.5, "dir": Vector3.DOWN, "life": 1.2, "size": 0.06})

	# The scanned circle, shown to both teams once it arms.
	_ring = MeshInstance3D.new()
	_ring.position.y = 0.09
	_ring.scale.y = 0.05
	var ring := TorusMesh.new()
	ring.inner_radius = scan_radius - 0.06
	ring.outer_radius = scan_radius + 0.06
	_ring.mesh = ring
	_ring.material_override = make_ground_mat(Color(team_color, 0.3))
	_ring.visible = arm_left <= 0.0
	add_child(_ring)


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
