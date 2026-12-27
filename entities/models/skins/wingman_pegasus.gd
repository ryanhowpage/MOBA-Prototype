extends "res://entities/models/wingman.gd"
## Pegasus (Flagship), a skin for Wingman: a wooden fairground horse, then a
## living winged horse, then a constellation of one. The pilot rides astride
## and the guns hang from the harness on _wing_l and _wing_r, so the horse's
## own wings are free to beat.
## The pivots hold parts of the skin's mesh in every form (tools/voyager_meshes/skins):
##   _pinion_l[0..2], _pinion_r[0..2]   the wings in three joints from the withers out, each a child of the one before: rotation.z lifts (left: positive, right: negative), rotation.y sweeps
##   _neck            the neck at the chest: rotation.x lowers it (positive), rotation.y turns it
##   _muzzle          the horse's head, a child of the neck, hinged at the poll: rotation.x tucks the nose (positive)
##   _mane            the mane, a child of the neck: rotation.z sways it
##   _tail_a, _tail_b the tail, _tail_b a child of _tail_a: rotation.x lifts it (positive), rotation.y sways it
##   _fore_leg_l, _fore_leg_r and _cannon_l, _cannon_r   the forelegs at the shoulder and at the knee (children), folded at rest: rotation.x swings forward and up (negative)
##   _hind_l, _hind_r the hind legs at the hip, trailing at rest: rotation.x swings back and up (positive)
##   _legs            the pilot's own legs, astride: move them with _chest when he leaves the saddle
##   _cape            his short cape, in _chest: rotation.x lifts it (positive)
## The reins stretch between his hands (_stick, _throttle) and _muzzle.

const WING: Array[Vector3] = [Vector3(0.15, 0.13, 0.02), Vector3(0.34, 0.17, 0.05), Vector3(0.32, 0.02, -0.10)]

var _pinion_l: Array[Node3D] = []
var _pinion_r: Array[Node3D] = []
var _neck: Node3D
var _muzzle: Node3D
var _mane: Node3D
var _tail_a: Node3D
var _tail_b: Node3D
var _fore_leg_l: Node3D
var _fore_leg_r: Node3D
var _cannon_l: Node3D
var _cannon_r: Node3D
var _hind_l: Node3D
var _hind_r: Node3D
var _legs: Node3D
var _cape: Node3D


func _build() -> void:
	super()
	for i in WING.size():
		_pinion_l.append(pivot(WING[i], _pinion_l[i - 1] if i > 0 else _ship))
		_pinion_r.append(pivot(WING[i] * Vector3(-1, 1, 1), _pinion_r[i - 1] if i > 0 else _ship))
	_neck = pivot(Vector3(0, 0.05, 0.36), _ship)
	_muzzle = pivot(Vector3(0, 0.46, 0.36), _neck)
	_mane = pivot(Vector3(0, 0.26, 0.18), _neck)
	_tail_a = pivot(Vector3(0, 0.08, -0.80), _ship)
	_tail_b = pivot(Vector3(0, -0.12, -0.20), _tail_a)
	_fore_leg_l = pivot(Vector3(0.11, -0.10, 0.36), _ship)
	_fore_leg_r = pivot(Vector3(-0.11, -0.10, 0.36), _ship)
	_cannon_l = pivot(Vector3(0.015, -0.14, 0.25), _fore_leg_l)
	_cannon_r = pivot(Vector3(-0.015, -0.14, 0.25), _fore_leg_r)
	_hind_l = pivot(Vector3(0.12, -0.10, -0.60), _ship)
	_hind_r = pivot(Vector3(-0.12, -0.10, -0.60), _ship)
	_legs = pivot(Vector3(0, 0.26, -0.12), _ship)
	_cape = pivot(Vector3(0, 0.27, -0.13), _chest)
	acts_recall = true
	motion.fidget = "neck_pat"
	motion.breath = 0.0
	motion.sway = 0.0
	motion.hip_roll = 0.0
	motion.tilt = 0.0
	motion.crouch = 0.0


const SEAT := Vector3(0, 0.26, -0.12)
const REIN_R := Vector3(-0.03, 0.27, 0.1)
const REIN_L := Vector3(0.225, 0.29, 0.1)
var _landing := {}


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	if dying:
		if death_t == 0.0:
			_landing.clear()
		return
	_chest.position = SEAT
	_legs.position = SEAT
	_legs.rotation = Vector3.ZERO
	_stick.position = REIN_R
	_throttle.position = REIN_L
	var run := clampf(_airflow, 0.0, 1.0)
	var live := 0.0 if form == 1 else 1.0
	var star := 1.0 if form == 3 else 0.0
	var action := maxf(maxf(windup_blend, attack_kick), _snap)
	if cast_pulse > 0.0:
		action = maxf(action, cast_env())
	var quiet := 0.0 if stunned else 1.0 - ease01(action * 5.0)
	var u := flourish_t()
	var look := ease01(flourish() * 2.3) * quiet
	var pat := look * (0.5 - 0.5 * cos(4.0 * PI * ease01((u - 0.26) / 0.56)))
	var breath := sin(time * 1.82)
	var clock := time * 3.0
	var gallop := gait_phase
	var bound := sin(gallop)
	var lift := sin(clock) * 0.155 + 0.034 * run * sin(gallop)
	var pitch := 0.018 * cos(clock) + 0.065 * run * cos(gallop)
	if form != 1:
		lift = lerpf(0.046 * breath + 0.06 * star * sin(time * 1.23), 0.128 * bound, run)
		pitch = lerpf(-0.045 * breath, -0.16 * cos(gallop) - 0.04, run)
	_ship.position = _ship.position.lerp(Vector3(0, HOVER + lift, 0.065 * run), quiet)
	var attitude := Vector3(pitch, -0.07 * run * live * sin(time * 1.5), 0.065 * live * run * sin(time * 1.8))
	_ship.basis = _ship.basis.orthonormalized().slerp(Basis.from_euler(attitude), quiet)
	_chest.rotation = _chest.rotation.lerp(Vector3(0.08 + 0.25 * run + 0.28 * look - 0.09 * bound * run * live, 0.27 * look, -0.13 * look), quiet)
	head.rotation = head.rotation.lerp(Vector3(0.09 + 0.28 * look - pitch, 0.39 * look, -0.12 * look), quiet)
	# The living horse paws once, then looks back over its left shoulder.
	var paw := pow(maxf(0.0, sin(2.15 * time)), 4.0) * (1.0 - run) * live * (1.0 - star * 0.8)
	var toss := pow(maxf(0.0, sin(time * 1.45 - 0.42)), 6.0) * (1.0 - run) * live
	_neck.rotation = Vector3(live * (0.075 * breath - 0.27 * toss + 0.15 * run * cos(gallop)) - 0.19 * look, 0.86 * look, -0.11 * look)
	_muzzle.rotation = Vector3(0.22 * look + live * (0.13 * sin(time * 1.82 - 0.6) - 0.16 * toss), 1.0 * look, 0.19 * look)
	_throttle.position += Vector3(-0.09, 0.13 + 0.074 * pat, 0.27) * look
	_hands(0.0)
	# Keep the boards rigid on the toy. The living wings open at the
	# shoulder first; the two outer joints lag and fan on the downstroke.
	var spread := live * (0.15 + 0.34 * star + 0.51 * run)
	var stroke := live * lerpf(0.14 * sin(time * 2.2) + 0.13 * star * breath, 0.65 * cos(gallop + 0.3), run)
	_wings(stroke + 0.17 * action, spread, live * (run * sin(gallop) + 0.18 * breath))
	_bound(gallop, run * live)
	_fore_leg_l.rotation.x -= 0.51 * paw
	_cannon_l.rotation.x -= 0.83 * paw
	_fore_leg_r.rotation.x -= 0.18 * toss
	_mane.rotation = Vector3(live * (0.18 * run + 0.13 * star), 0, live * (0.17 + 0.16 * star) * sin(time * 3.1 - 0.65))
	_tail_a.rotation = Vector3(0.54 * run + 0.14 * sin(time * 2.05), 0.26 * sin(time * 1.65), 0) * live
	_tail_b.rotation = Vector3(0.24 * run + 0.22 * sin(time * 2.05 - 1.1), 0.32 * sin(time * 1.65 - 0.8), 0) * live
	_cape.rotation = Vector3(0.17 + 0.59 * run - _chest.rotation.x + 0.11 * sin(time * 4.3) + 0.26 * action, 0, 0.09 * breath)


func _wings(stroke: float, spread: float, lag: float, w := 1.0) -> void:
	for i in 3:
		var wing := Vector3.ZERO
		match i:
			0:
				wing = Vector3(0.0, 0.38 * (1.0 - spread), stroke + 0.28 * spread)
			1:
				wing = Vector3(0.0, 0.47 * (1.0 - spread), -0.42 * (1.0 - spread) + 0.32 * lag)
			2:
				wing = Vector3(0.0, 0.22 * (1.0 - spread), 0.18 * lag - 0.23 * stroke)
		_pinion_l[i].rotation = _pinion_l[i].rotation.lerp(wing, w)
		_pinion_r[i].rotation = _pinion_r[i].rotation.lerp(-wing, w)


func _bound(phase: float, weight: float, w := 1.0) -> void:
	# Lead with one knee. Unfold the lower leg just before full reach.
	_fore_leg_l.rotation = _fore_leg_l.rotation.lerp(Vector3(-0.48 * sin(phase + 0.45) * weight, 0, 0), w)
	_fore_leg_r.rotation = _fore_leg_r.rotation.lerp(Vector3(-0.48 * sin(phase - 0.34) * weight, 0, 0), w)
	_cannon_l.rotation = _cannon_l.rotation.lerp(Vector3((-0.46 - 0.85 * sin(phase - 0.18)) * weight, 0, 0), w)
	_cannon_r.rotation = _cannon_r.rotation.lerp(Vector3((-0.46 - 0.85 * sin(phase - 0.97)) * weight, 0, 0), w)
	_hind_l.rotation = _hind_l.rotation.lerp(Vector3((0.05 + 0.54 * sin(phase - 1.6)) * weight, 0, 0), w)
	_hind_r.rotation = _hind_r.rotation.lerp(Vector3((0.05 + 0.54 * sin(phase - 2.15)) * weight, 0, 0), w)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("carousel"):
		return
	var tent: Node3D = props["carousel"]
	var roof: Node3D = props["carousel/roof"]
	tent.visible = w > 0.0
	if w <= 0.0:
		tent.transform = Transform3D.IDENTITY
		roof.rotation.y = 0.0
		return
	var t := recall_t
	var left := recall_left
	var spin := ease01(t / maxf(0.25, t + left - 2.85))
	var angle := TAU * spin
	var circle := sin(PI * spin)
	var up := ease01((2.98 - left) / 0.56)
	var toss := sin(PI * ease01((2.27 - left) / 0.63))
	var crouch := sin(PI * ease01((1.77 - left) / 0.47))
	var leap := ease01((1.47 - left) / 1.35)
	var launch := ease01((1.49 - left) / 0.45)
	var phase := maxf(0.0, 1.5 - left) * 8.2
	var fade := ease01((1.93 - left) / 0.69)
	# Unfurl the canopy above the pole. It lifts clear as the rider
	# looks up, leaving room for the wings to open before the leap.
	var width := maxf(0.002, w * ease01(t / 0.46) * (1.0 - fade))
	tent.scale = Vector3(0.65 * width, 1.0, 0.65 * width)
	tent.position = Vector3(0, 0.13 + 0.12 * sin(2.0 * angle) + 0.63 * fade, -0.22)
	roof.rotation.y = angle + 0.46 * t
	var around := Vector3(-0.43 * cos(angle), 0.0, 0.43 * sin(angle)) * circle
	var ride := 0.14 * sin(angle * 2.0) - 0.16 * crouch + 0.82 * leap + 0.08 * launch * sin(phase)
	var at := Vector3(0, HOVER + ride, 0.48 * leap) + around
	var pitch := -0.13 * up - 0.18 * toss + 0.23 * crouch - 0.19 * launch + 0.08 * launch * sin(phase)
	_ship.position = _ship.position.lerp(at, w)
	var turn := Basis.from_euler(Vector3(pitch, angle, 0.14 * circle))
	_ship.basis = _ship.basis.orthonormalized().slerp(turn, w)
	_neck.rotation = _neck.rotation.lerp(Vector3(-0.29 * up - 0.26 * toss + 0.24 * launch, 0.17 * circle, 0), w)
	_muzzle.rotation = _muzzle.rotation.lerp(Vector3(-0.19 * up + 0.34 * toss + 0.1 * sin(t * 3.0), 0, 0), w)
	_chest.rotation = _chest.rotation.lerp(Vector3(0.09 - 0.18 * up + 0.43 * launch, 0, -0.12 * circle), w)
	head.rotation = head.rotation.lerp(Vector3(-0.51 * up + 0.32 * launch, 0.25 * circle, 0), w)
	_throttle.position = _throttle.position.lerp(REIN_L, w)
	_hands(0.0)
	_wings(0.46 * toss + 0.71 * launch * cos(phase), 0.18 + 0.77 * launch, sin(phase) * launch, w)
	_bound(phase, launch, w)
	_mane.rotation.z += 0.24 * launch * sin(phase - 0.45) * w
	_tail_a.rotation.x += 0.44 * launch * w
	_tail_b.rotation.y += 0.21 * launch * sin(phase - 1.35) * w
	_cape.rotation.x = lerpf(_cape.rotation.x, 0.15 - _chest.rotation.x + 0.7 * launch, w)


## Blend from the joint's last flight pose, never from the preceding
## frame of the fall. A roll, a gallop and a recall can all be interrupted.
func _settle(part: Node3D, angles: Vector3, weight: float) -> void:
	if not _landing.has(part):
		_landing[part] = part.basis.orthonormalized()
	var initial: Basis = _landing[part]
	part.basis = initial.slerp(Basis.from_euler(angles), weight)


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var level := ease01(d / 0.27)
	var kneel := ease01((d - 0.06) / 0.36)
	var down := ease01((d - 0.19) / 0.34)
	var land := sin(PI * ease01((d - 0.49) / 0.17))
	var slide := ease01((d - 0.37) / 0.34)
	var lean_in := ease01((d - 0.57) / 0.27)
	var shelter := ease01((d - 0.66) / 0.31)
	var pitch := 0.32 * kneel * (1.0 - down) + 0.04 * land
	_ship.position = _wreck_start.origin.lerp(Vector3(0, HOVER - 0.32 * kneel - 0.34 * down + 0.041 * land, 0.09 * down), level)
	_ship.basis = _wreck_start.basis.orthonormalized().slerp(Basis.IDENTITY, level) * Basis.from_euler(Vector3(pitch, 0, -0.08 * down))
	_settle(_fore_leg_l, Vector3(-0.39, 0, 0.16), kneel)
	_settle(_fore_leg_r, Vector3(-0.32, 0, -0.16), kneel)
	_settle(_cannon_l, Vector3(0.86, 0, 0), kneel)
	_settle(_cannon_r, Vector3(0.74, 0, 0), kneel)
	_settle(_hind_l, Vector3(0.57, 0, 0.12), down)
	_settle(_hind_r, Vector3(0.61, 0, -0.12), down)
	_settle(_neck, Vector3(0.39 + 0.31 * lean_in, 0.24 * slide, -0.16 * lean_in), kneel)
	_settle(_muzzle, Vector3(0.36, 0.18, -0.24), down)
	_settle(_mane, Vector3(0, 0, -0.31), down)
	_settle(_tail_a, Vector3(0.28, 0.45, 0), down)
	_settle(_tail_b, Vector3(0.14, 0.49, 0), down)
	# The rider slips down the left shoulder and brings the right arm
	# around the neck. Keep both rein grips with the moving hands.
	_chest.position = SEAT + Vector3(0.38 * slide, -0.28 * slide + 0.055 * land, 0.35 * slide)
	_legs.position = _chest.position
	_legs.rotation = Vector3(-0.78, -0.32, 0.24) * slide
	_chest.rotation = _pilot_start.lerp(Vector3(0.34 * kneel + 0.31 * lean_in, -0.53 * slide, 0.41 * lean_in), level)
	head.rotation = _look_start.lerp(Vector3(0.47 * down, -0.35 * slide, 0.26 * lean_in), level)
	_cape.rotation = Vector3(0.29 - _chest.rotation.x, 0.18 * slide, -0.21 * slide)
	_stick.position = REIN_R.lerp(Vector3(-0.07, 0.13, 0.56), slide)
	_throttle.position = REIN_L.lerp(Vector3(0.41, -0.1, 0.52), slide)
	_stick.rotation = Vector3(0.23, 0, -0.32) * slide
	_throttle.rotation = Vector3(-0.35, 0, 0.25 * slide)
	_hands(0.0)
	# The far wing comes to rest first. The near wing arches over the
	# pilot, then closes at the wrist a beat after his helmet settles.
	_settle(_pinion_r[0], Vector3(0, -0.52, 0.27), down)
	_settle(_pinion_r[1], Vector3(0, -0.62, 0.42), down)
	_settle(_pinion_r[2], Vector3(0, -0.23, -0.14), down)
	_settle(_pinion_l[0], Vector3(0, 0.66 - 2.08 * shelter, 0.84 - 0.09 * shelter), kneel)
	_settle(_pinion_l[1], Vector3(0, -0.32 * shelter, -0.18 - 0.64 * shelter), down)
	_settle(_pinion_l[2], Vector3(0, -0.09 * shelter, -0.26 - 1.27 * ease01((d - 0.75) / 0.24)), down)
	_wing_l.rotation = Vector3(0, 0, -0.1 * down)
	_wing_r.rotation = -_wing_l.rotation
	_gun_l.rotation = -_wing_l.rotation
	_gun_r.rotation = -_wing_r.rotation
	_gun_l.position.z = 0.1
	_gun_r.position.z = 0.1
	_settle(_antenna, Vector3.ZERO, down)
	_settle(_scarf_a, Vector3(-0.36, 0.2, 0), down)
	_settle(_scarf_b, Vector3(-0.22, -0.12, 0), down)
	_settle(_engine_l, Vector3.ZERO, down)
	_settle(_engine_r, Vector3.ZERO, down)
	_jet_mat.emission_energy_multiplier = 1.5 * (1.0 - down)
	_hover_mat.emission_energy_multiplier = 1.2 * (1.0 - down)


func on_revive() -> void:
	super()
	_landing.clear()
	_chest.position = SEAT
	_legs.position = SEAT
	_legs.rotation = Vector3.ZERO
	_stick.position = REIN_R
	_throttle.position = REIN_L
