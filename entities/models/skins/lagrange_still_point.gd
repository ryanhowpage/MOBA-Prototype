extends "res://entities/models/lagrange.gd"
## Still Point, a skin for Lagrange in three forms (Five Beads, Five Planets,
## Stopped Worlds). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/lagrange_still_point.py) and rest at zero turn;
## all of them carry something in every form unless the line says otherwise.
## Lagrange's own pivots carry on: _gyro the whole orbit, _buoys a singing bowl
## (form 1) or a small moon on each shoulder, _fins the two long scarf ends
## behind her shoulders, _tabard_f and _tabard_b the hanging front and back of
## the robe.

const BEADS := 5
## How far out the beads ride, from the middle of the orbit.
const BEAD_R := 0.60

var _beads: Array[Node3D] = []  ## The five beads, later planets. Each pivot is the middle of the orbit: turn y to move one along its ring, move it outward to let it go. Bead i rides at 72 * i degrees from +X toward +Z.
var _orbit_in: Node3D  ## Form 3 only: the thin inner ring with its small moons, round the same middle.
var _orbit_out: Node3D  ## Form 3 only: the tilted outer ring.
var _halo: Node3D  ## Behind her head, facing +Z. Form 1: the round straw hat on her back; form 2: a thin ring; form 3: a sun. Turn z.
var _sleeve_l: Node3D  ## The hanging end of the left sleeve, from the wrist: turn x and z to swing it.
var _sleeve_r: Node3D  ## The right one.


func _build() -> void:
	super()
	for i in BEADS:
		_beads.append(pivot(Vector3.ZERO, _gyro))
	_orbit_in = pivot(Vector3.ZERO, _gyro)
	_orbit_out = pivot(Vector3.ZERO, _gyro)
	_halo = pivot(Vector3(0, 0.03, -0.20), head)
	_sleeve_l = pivot(Vector3(0, 0.14, 0), hand_l)
	_sleeve_r = pivot(Vector3(0, 0.14, 0), hand_r)
	acts_recall = true
	motion_style({
		"breath_rate": 1.7, "breath": 0.8, "sway": 0.0,
		"fidget": "bob", "fidget_every": 10.5, "fidget_len": 2.0,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.0, "nod": 0.0, "crouch": 0.0, "tilt": 0.0,
		"atk_lean": 0.5, "atk_twist": 0.2, "atk_follow": 2.9,
		"cast_snap": 2.0, "cast_accent": "dip", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_gyro.scale = Vector3.ONE
	_gyro.position = Vector3(0, 0.02, 0)
	for bead in _beads:
		bead.transform = Transform3D.IDENTITY
	_orbit_in.rotation = Vector3.ZERO
	_orbit_out.rotation = Vector3.ZERO
	_sleeve_l.rotation = Vector3.ZERO
	_sleeve_r.rotation = Vector3.ZERO
	_halo.rotation = Vector3.ZERO
	if dying:
		return
	var host := get_parent()
	if host != null and ((host.get("jump_time") != null and host.jump_time > 0.0) or (host.get("orbit_windup") != null and host.orbit_windup > 0.0)):
		return
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(attack_kick, windup_blend)) * 4.0)
	var seated := form != 1
	var breath := sin(time * 1.52)
	var float_y := 0.96 + 0.027 * breath if seated else 0.86 + 0.24 * move_blend
	var f := flourish_t()
	var glance := flourish() * ease01((f - 0.29) / 0.19)
	var stray := flourish() * (1.0 - ease01((f - 0.53) / 0.29))
	hips.position = hips.position.lerp(Vector3(0, float_y, 0), free)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, free)
	torso.rotation = torso.rotation.lerp(Vector3(0.02 * breath, 0, 0), free)
	head.rotation = head.rotation.lerp(Vector3(0.06 + 0.31 * glance, 0.58 * glance, -0.09 * glance), free)
	leg_l.position.y *= 1.0 - free
	leg_r.position.y *= 1.0 - free
	var left := Vector3(-1.19, -0.62, 0.19) if seated else Vector3.ZERO
	var right := Vector3(-1.36, 0.6, -0.15) if seated else Vector3(-0.92, 0.38, -0.17)
	leg_l.rotation = leg_l.rotation.lerp(left, free)
	leg_r.rotation = leg_r.rotation.lerp(right, free)
	_arm(arm_l, Vector3(-0.69, 0, 0.67), free)
	_arm(arm_r, Vector3(-0.69, 0, -0.67), free)
	_tabard_f.rotation = _tabard_f.rotation.lerp(Vector3(-1.27 if seated else -0.72, 0, 0), free)
	_tabard_b.rotation = _tabard_b.rotation.lerp(Vector3(0.11 + 0.36 * move_blend, 0, 0), free)
	_coil.rotation = _coil.rotation.lerp(right, free)
	_sleeve_l.rotation = Vector3(0.46, 0, -0.54) * free
	_sleeve_r.rotation = Vector3(0.46, 0, 0.54) * free
	for i in _fins.size():
		var side := -1.0 if i == 0 else 1.0
		_fins[i].rotation = _fins[i].rotation.lerp(Vector3(0.12 + 0.46 * move_blend, 0, 0.18 * side), free)
		_buoys[i].position = _buoys[i].position.lerp(BUOY_REST, free)
	var speed := 0.0 if form == 3 else (0.38 if seated else 0.74)
	var orbit := speed * time + 0.52 * move_blend
	_gyro.rotation.y = lerp_angle(_gyro.rotation.y, orbit, free)
	_gyro.rotation.x *= 1.0 - free
	_gyro.position.z = -0.29 * free * move_blend
	_gyro.position.y += (0.12 if seated else 0.04) * free
	_gyro_mat.emission_energy_multiplier = lerpf(_gyro_mat.emission_energy_multiplier, 2.4, free)
	for i in BEADS:
		var drift := stray if i == 0 else 0.0
		var lag := sin(5.0 * time - i) * move_blend
		_beads[i].position = (_radial(i) * (0.31 * drift + 0.055 * lag) + Vector3.UP * (0.38 * drift + 0.095 * lag)) * free
		_beads[i].rotation.y = 0.3 * lag * free
	_halo.rotation.z = 0.17 * orbit * free


func _radial(i: int) -> Vector3:
	var a := TAU * i / BEADS
	return Vector3(cos(a), 0, sin(a))


var _orbit_turn := INF


func _recall_pose(w: float) -> void:
	var thin := ease01((0.6 - recall_left) / 0.49) * w
	scale = Vector3(1.0 - 0.987 * thin, 1.0 + 0.25 * thin, 1.0 - 0.987 * thin)
	hips.visible = w < 0.999 or recall_left > 0.055
	if fx != null:
		fx.visible = w < 0.999 or recall_left > 1.6
	if w <= 0.0:
		_orbit_turn = INF
		return
	# The first two breaths complete. The last one gathers and holds.
	var t := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.6), 0, 1)
	var first := sin(PI * ease01(t / 0.28))
	var second := sin(PI * ease01((t - 0.28) / 0.42))
	var close := ease01((t - 0.78) / 0.22)
	var inhale := first + second + sin(PI * ease01((t - 0.7) / 0.3))
	hips.position.y = lerpf(hips.position.y, 0.98 + 0.22 * inhale, w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.09 * inhale, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.13 * close - 0.29 * inhale, 0, 0), w)
	var spread := 0.57 + 0.84 * inhale
	var pitch := -0.49 - 0.51 * inhale
	_arm(arm_l, Vector3(pitch, 0, spread).lerp(Vector3(-1.44, -0.58, -0.05), close), w)
	_arm(arm_r, Vector3(pitch, 0, -spread).lerp(Vector3(-1.44, 0.58, 0.05), close), w)
	_sleeve_l.rotation = _sleeve_l.rotation.lerp(Vector3(-pitch, 0, -spread * (1.0 - close)), w)
	_sleeve_r.rotation = _sleeve_r.rotation.lerp(Vector3(-pitch, 0, spread * (1.0 - close)), w)
	var goal := 1.8 * (2.0 * t - t * t)
	if is_inf(_orbit_turn) or w >= 1.0:
		_orbit_turn = snappedf(_gyro.rotation.y - goal, TAU)
	_gyro.rotation.y = lerpf(_gyro.rotation.y, _orbit_turn + goal, w)
	_gyro.position.y = lerpf(_gyro.position.y, 0.12 + 0.32 * inhale, w)
	_gyro.scale = Vector3.ONE * (1.0 - 0.23 * (inhale + close) * w)
	_halo.rotation.z = lerp_angle(_halo.rotation.z, 0.8 * t, w)
	_lamp_mat.emission_energy_multiplier = lerpf(_lamp_mat.emission_energy_multiplier, 2.6 + inhale, w)
	for bead in _beads:
		bead.position *= 1.0 - w
	if t >= 1.0 and w >= 1.0:
		_gyro.rotation = Vector3(0, 1.8, 0)
		_halo.rotation.z = 0.8


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation.x = 0.0
	scale = Vector3.ONE
	var shrug := sin(PI * ease01(d / 0.42))
	var bow := ease01((d - 0.19) / 0.69)
	var kneel := ease01((d - 0.06) / 0.54)
	hips.position = Vector3(0, 0.94 - 0.65 * kneel + 0.07 * shrug, -0.17 * bow)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(1.64 * bow - 0.19 * shrug, 0, 0)
	head.rotation = Vector3(0.41 * bow - 0.12 * shrug, 0, 0)
	leg_l.rotation = Vector3(1.56 * sqrt(kneel), 0, 0.14)
	leg_r.rotation = Vector3(1.56 * sqrt(kneel), 0, -0.14)
	arm_l.rotation = Vector3(-0.69 - 2.2 * bow, 0, 0.58 + 0.52 * shrug - 0.46 * bow)
	arm_r.rotation = Vector3(arm_l.rotation.x, 0, -arm_l.rotation.z)
	_tabard_f.rotation = Vector3(1.49 * kneel, 0, 0)
	_tabard_b.rotation = Vector3(1.43 * kneel, 0, 0)
	_coil.rotation = _tabard_f.rotation
	for i in _fins.size():
		_fins[i].rotation = Vector3(0.12 - 0.22 * bow, 0, (-1.0 if i == 0 else 1.0) * (0.19 + 0.37 * shrug))
		_buoys[i].position = BUOY_REST
	# Counter the bow to free the planets in a level plane. Their pivots
	# sit at the centre, so shrinking a planet must not pull it back in.
	var spin := 3.35 * d * d
	_gyro.basis = torso.basis.inverse() * Basis(Vector3.UP, spin)
	_gyro.position = torso.basis.inverse() * Vector3.UP * (0.11 + 0.27 * kneel)
	_orbit_in.rotation.y = spin
	_orbit_out.rotation.y = -0.67 * spin
	for i in BEADS:
		var out := ease01((d - 0.15 - 0.039 * i) / 0.59)
		var size := 1.0 - 0.97 * out
		_beads[i].scale = Vector3.ONE * size
		_beads[i].position = _radial(i) * ((1.0 - size) * BEAD_R + 0.57 * out) + Vector3.UP * (0.23 + 0.17 * (i % 3)) * out
	_gyro.scale = Vector3.ONE * (1.0 - 0.98 * ease01((d - 0.91) / 0.08))


func on_revive() -> void:
	super()
	_recall_pose(0.0)
