extends "res://entities/models/wingman.gd"
## Manta Ray (Deep Space), a skin for Wingman: the fighter is a living manta
## and the pilot kneels low on its back, holding two coral grips. The guns are
## spiral shells slung under the first joint of each wing.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Each
## wing is one soft skin over three joints, so turn them together:
##   _wing_l, _wing_r    the first joint, at the body: rotation.z lifts it (left: positive)
##   _ray_l2, _ray_r2    the second joint, a child of the first, the same way
##   _ray_l3, _ray_r3    the wing tip, a child of the second, the same way
##   _tail[0..3]         the tail, each a child of the one before: rotation.x lifts it (positive), rotation.y sways it
##   _horn_l, _horn_r    the head fins beside the mouth: rotation.x curls them down (positive), rotation.y in and out

const TAIL: Array[Vector3] = [Vector3(0, 0.01, -0.62), Vector3(0, 0.02, -0.86), Vector3(0, 0.035, -1.06), Vector3(0, 0.055, -1.25)]

var _ray_l2: Node3D
var _ray_r2: Node3D
var _ray_l3: Node3D
var _ray_r3: Node3D
var _tail: Array[Node3D] = []
var _horn_l: Node3D
var _horn_r: Node3D


func _build() -> void:
	super()
	_ray_l2 = pivot(Vector3(0.24, 0.03, 0.0), _wing_l)
	_ray_r2 = pivot(Vector3(-0.24, 0.03, 0.0), _wing_r)
	_ray_l3 = pivot(Vector3(0.28, 0.0, -0.08), _ray_l2)
	_ray_r3 = pivot(Vector3(-0.28, 0.0, -0.08), _ray_r2)
	for i in TAIL.size():
		_tail.append(pivot(TAIL[i] - (TAIL[i - 1] if i > 0 else Vector3.ZERO), _tail[i - 1] if i > 0 else _ship))
	_horn_l = pivot(Vector3(0.235, -0.02, 0.76), _ship)
	_horn_r = pivot(Vector3(-0.235, -0.02, 0.76), _ship)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	_swim(1.0 - 0.6 * windup_blend)


## One slow wave that starts at the body and runs out through both wings.
func _swim(w: float) -> void:
	var run := minf(move_blend, 1.0)
	var beat := time * (1.5 + 1.1 * run)
	var high := (0.10 + 0.13 * run) * w
	var a := high * sin(beat)
	var b := high * 1.5 * sin(beat - 0.75)
	var c := high * 2.1 * sin(beat - 1.5)
	_wing_l.rotation.z += a
	_wing_r.rotation.z -= a
	_gun_l.rotation.z -= a
	_gun_r.rotation.z += a
	_ray_l2.rotation.z = b
	_ray_r2.rotation.z = -b
	_ray_l3.rotation.z = c
	_ray_r3.rotation.z = -c
	for i in _tail.size():
		_tail[i].rotation = Vector3(0.05 * sin(beat - 0.8 - 0.6 * i), 0.09 * sin(time * 1.1 - 0.7 * i) - 0.12 * _ship.rotation.z, 0)
	_horn_l.rotation = Vector3(0.10 * sin(time * 1.3), 0.08 * sin(time * 0.9), 0)
	_horn_r.rotation = Vector3(0.10 * sin(time * 1.3 + 0.5), -0.08 * sin(time * 0.9 + 0.4), 0)
