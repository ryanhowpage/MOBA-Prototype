extends "res://entities/models/launchpad.gd"
## Olympus (Flagship), a skin for Launchpad: a hill altar that becomes a temple
## and then the home of the gods. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). What was there already carries something new:
##   _deck       the altar, the ring, the lamps along its front and both jars
##   head        the little shrine with its doors
##   _tower_arm  the arm on the lamp post, and _pad the slab that hangs from it
##   _legs/_rods the upper and the lower drum of each stone leg

var _sun: Node3D  ## The sun disc over the tower, facing front. rotation.y turns it. Form 3 only: empty before.
## Front-left, front-right, back-left, back-right, as the legs, standing on the
## deck. Form 1: a standing stone each. Form 2: marble columns. Form 3: columns
## that hang 8 cm above the deck (position.y -0.08 sets them down).
var _columns: Array[Node3D] = []
var _bowl: Node3D  ## The clay lamp (form 1) or the bowl of fire on top of the post.
## The two doors of the shrine, hinged on the outer edge: rotation.y opens them,
## the left one with a negative turn, the right one with a positive turn.
var _temple_l: Node3D
var _temple_r: Node3D
var _laurel: Node3D  ## The branches on the front edge: olive, then bronze and gold laurel. rotation.x tips them.


func _build() -> void:
	super()
	_beacon_mat.albedo_color = Color(1.0, 0.72, 0.3)
	_beacon_mat.emission = Color(1.0, 0.62, 0.22)
	_sun = pivot(Vector3(-0.58, 1.32, -0.48), _deck)
	for spot: Vector3 in LEG_SPOTS:
		_columns.append(pivot(Vector3(signf(spot.x) * 0.7, 0.17, signf(spot.z) * 0.6), _deck))
	_bowl = pivot(Vector3(-0.58, 1.1, -0.48), _deck)
	_temple_l = pivot(Vector3(-0.062, 0.02, 0.112), head)
	_temple_r = pivot(Vector3(0.062, 0.02, 0.112), head)
	_laurel = pivot(Vector3(0, 0.1, 0.69), _deck)
	acts_recall = true


# A procession, one corner at a time. Use the shared planted part of the
# stride so each foot travels back exactly as far as the platform advances.
const STEPS := [0.0, PI, PI * 1.5, PI * 0.5]
var _fall_from := Transform3D.IDENTITY
var _fall_sun := 0.0
var _fall_hoist := Vector3.ZERO
var _fall_feet: Array[Vector3] = []
var _fall_caps: Array[float] = []


func _toe(i: int) -> Vector3:
	return _legs[i].transform * _rods[i].transform * Vector3(0, -0.28, 0)


func _doors(angle: float) -> void:
	_temple_l.rotation.y = -angle
	_temple_r.rotation.y = angle


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_fall_from = _deck.transform
		_fall_sun = _sun.rotation.y
		_fall_hoist = _tower_arm.rotation
		_fall_feet.clear()
		_fall_caps.clear()
		for i in 4:
			_fall_feet.append(_toe(i))
			_fall_caps.append(_columns[i].position.y)
	super(delta)
	if time <= 0.0 or dying:
		return
	var walk := minf(stride_scale, 1.0)
	var free := 1.0 - maxf(maxf(attack_kick, windup_blend), cast_env())
	if stunned:
		free = 0.0
	var ft := flourish_t()
	var look := ease01(flourish() * 2.0) * ease01(ft / 0.24) * ease01((0.96 - ft) / 0.22)
	var breathe := 0.5 - 0.5 * cos(time * 1.32)
	var rub: float = pow(0.5 + 0.5 * sin(time * 2.2), 8.0) * (1.0 - walk) if form == 1 else 0.0
	var float_y := 0.082 if form == 3 else 0.0
	var height := HIP + float_y - 0.031 * rub
	_deck.position = _deck.position.lerp(Vector3(0.016 * rub, height, 0), free)
	_deck.rotation *= 1.0 - free
	# Keep the hanging slab along the outside rail, away from passengers.
	_tower_arm.rotation = _tower_arm.rotation.lerp(Vector3(-0.045, -0.27 - 0.24 * look, 0), free)
	if free > 0.0:
		var previous := _pad.transform
		_hoist(0.045 * gait_wave(-0.7) + 0.11 * look * sin(TAU * ft), 0.0)
		_pad.transform = previous.interpolate_with(_pad.transform, free)
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var lp := leg_pose(STEPS[i])
		var lift := lp.y * (0.085 if form == 3 else 0.13)
		var travel := -sin(lp.x) * HIP * step_scale
		var lane := (1.0 if i < 2 else -1.0) * walk
		var out := signf(spot.x) * lane
		var foot := spot + Vector3(0.17 * out, lift, travel - 0.17 * lane)
		var cap := spot + Vector3(0.12 * out, height + 0.48 * lift, 0.68 * travel - 0.17 * lane)
		if free > 0.0:
			_jack(i, _legs[i].position.lerp(cap, free), _toe(i).lerp(foot, free))
		var hover := 0.047 * sin(time * 2.16 - i * PI * 0.5)
		_columns[i].position.y = 0.17 + (hover if form == 3 else 0.0)
		_columns[i].rotation = Vector3.ZERO
	_sun.rotation = Vector3(0, time * 1.23, 0)
	_bowl.rotation = Vector3(-0.34 * look, 0.83 * look, 0.08 * rub) if form == 1 else Vector3.ZERO
	_laurel.rotation.x = 0.12 * gait_wave(-0.9) - 0.21 * look + 0.13 * attack_kick
	var peek := 0.43 * breathe if form == 2 else 0.0
	_doors(lerpf(peek, 1.62, look) if form > 1 else 0.0)
	var fire := 1.9 + (0.48 * sin(time * 13.0) + 0.23 * sin(time * 21.0) if form == 1 else 0.0)
	_beacon_mat.emission_energy_multiplier = lerpf(_beacon_mat.emission_energy_multiplier, fire + 1.7 * look, free)


func _recall_pose(w: float) -> void:
	if not props.has("clouds"):
		return
	var clouds: Node3D = props["clouds"]
	var ring: Node3D = props["clouds/ring"]
	clouds.visible = w > 0.0
	if w <= 0.0:
		clouds.scale = Vector3.ONE
		return
	var t := recall_t
	var left := recall_left
	var u := clampf(t / maxf(0.1, t + left - 1.5), 0.0, 1.0)
	var welcome := ease01(t / 0.69)
	var kneel := ease01((u - 0.23) / 0.61)
	var rise := ease01((1.5 - left) / 1.5)
	var radius := maxf(0.001, w * (0.06 + 0.94 * ease01(t / 1.1)) * (1.0 - 0.16 * rise))
	clouds.scale = Vector3(radius, 1, radius)
	ring.rotation.y = 0.81 * t + 1.35 * rise
	_doors(lerpf(_temple_r.rotation.y, 1.58 * welcome, w))
	head.rotation.y = lerpf(head.rotation.y, -0.48 * welcome, w)
	_laurel.rotation.x = lerpf(_laurel.rotation.x, -0.53 * welcome + 0.085 * sin(3.0 * t), w)
	_tower_arm.rotation = _tower_arm.rotation.lerp(Vector3(-0.12, -0.78, 0), welcome * w)
	_hoist(0.0, 0.0)
	var lift := 0.81 * rise
	var height := HIP - 0.33 * kneel + lift
	_deck.position = _deck.position.lerp(Vector3(0, height, 0), w)
	_deck.rotation *= 1.0 - w
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var light := ease01((u - 0.06 - 0.15 * i) / 0.11)
		var fold := ease01((u - 0.19 - i * 0.085) / 0.36)
		var foot := spot * (1.0 - 0.34 * fold) + Vector3.UP * lift
		_jack(i, _legs[i].position.lerp(_deck.transform * spot, w), _toe(i).lerp(foot, w))
		_lamps[i].emission_energy_multiplier = lerpf(_lamps[i].emission_energy_multiplier, 0.12 + 3.9 * light, w)
		if form == 3:
			_columns[i].position.y += w * light * (0.055 + 0.026 * sin(t * 2.7 - i))
	_sun.rotation.y += w * (u * PI + 2.1 * rise)
	_ring_mat.emission_energy_multiplier += w * (1.6 * welcome + 2.4 * rise)
	_vent_mat.emission_energy_multiplier += 3.6 * w * rise
	_beacon_mat.emission_energy_multiplier += 1.9 * welcome * w
	# The existing launch column spans the last metre below the slab.
	if rise * w > 0.001:
		_jet.visible = true
		_jet_mat.albedo_color.a = 0.46 * w * ease01(rise * 2.0)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var recover := ease01(d / 0.38)
	var settle := ease01((d - 0.08) / 0.63)
	var tilt := ease01((d - 0.36) / 0.44)
	var dim := 1.0 - ease01(d / 0.24)
	var angle := Vector3(0.04, 0, -0.075) * tilt
	_deck.basis = Basis.from_euler(angle) * _fall_from.basis.orthonormalized().slerp(Basis.IDENTITY, recover)
	_deck.position = _fall_from.origin.lerp(Vector3(0, HIP, 0), recover) - Vector3.UP * 0.36 * settle
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var fall := ease01((d - 0.12 - i * 0.142) / 0.23)
		var foot := _fall_feet[i].lerp(spot, recover) + spot * 0.21 * fall
		_jack(i, _deck.transform * spot, foot)
		var base := 0.09 if form == 3 else 0.17
		var knock := sin(PI * fall)
		_columns[i].position.y = lerpf(lerpf(_fall_caps[i], 0.17, recover), base, fall) + 0.035 * knock
		_columns[i].rotation.z = signf(spot.x) * (0.09 + 0.046 * i) * fall
		_lamps[i].emission_energy_multiplier = 4.8 if i == 3 else 0.15 * dim
	_tower_arm.rotation = _fall_hoist.lerp(Vector3(0.16, -0.99, 0), recover)
	_hoist(0.2 * sin(PI * 3.0 * d) * (1.0 - tilt), 0.0)
	head.rotation = Vector3(0.12 * tilt, 0, 0.17 * tilt)
	_doors(0.44 * tilt)
	_sun.rotation = Vector3(0.32 * tilt, lerp_angle(_fall_sun, 0.55, recover), -0.81 * tilt)
	_bowl.rotation = Vector3(0, 0, -0.48 * tilt)
	_laurel.rotation.x = 0.74 * settle
	_beacon_mat.emission_energy_multiplier = 2.0 * dim
	_ring_mat.emission_energy_multiplier = 1.6 * dim
	_trench_mat.emission_energy_multiplier = dim
	_vent_mat.emission_energy_multiplier = 0.6 * dim
	_jet.visible = false
