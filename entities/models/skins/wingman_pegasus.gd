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


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	_ride(1.0 - 0.7 * windup_blend)


## The horse's own small moves. Form 1 is made of wood: it only rocks.
func _ride(w: float) -> void:
	var run := minf(move_blend, 1.0)
	var wood := form == 1
	var live := 0.25 if wood else 1.0
	var beat := time * (2.0 + 2.6 * run)
	for i in 3:
		var lift := (0.07 + 0.13 * run) * (1.0 + 0.45 * i) * sin(beat - 0.65 * i) * w * live
		_pinion_l[i].rotation.z = lift
		_pinion_r[i].rotation.z = -lift
	_neck.rotation = Vector3(0.05 * sin(beat - 0.4) * live - 0.4 * _ship.rotation.x * live, 0.0, 0.0)
	_muzzle.rotation = Vector3(0.05 * sin(time * 1.4) * live, 0.10 * sin(time * 0.7) * live * idle_weight(), 0)
	_mane.rotation.z = 0.05 * sin(time * 1.9) * live
	_tail_a.rotation = Vector3(0.05 * sin(time * 1.6) + 0.45 * run, 0.12 * sin(time * 1.3), 0) * live
	_tail_b.rotation = Vector3(0.08 * sin(time * 1.6 - 0.8) + 0.25 * run, 0.16 * sin(time * 1.3 - 0.8), 0) * live
	var step := 0.16 * run * live
	_fore_leg_l.rotation.x = step * sin(beat)
	_fore_leg_r.rotation.x = step * sin(beat + 2.2)
	_cannon_l.rotation.x = -step * sin(beat - 0.7)
	_cannon_r.rotation.x = -step * sin(beat + 1.5)
	_hind_l.rotation.x = step * sin(beat + 3.4)
	_hind_r.rotation.x = step * sin(beat + 5.0)
	_cape.rotation = Vector3(0.10 + 0.04 * sin(time * 2.1) + 0.55 * run, 0, 0.03 * sin(time * 1.7))
