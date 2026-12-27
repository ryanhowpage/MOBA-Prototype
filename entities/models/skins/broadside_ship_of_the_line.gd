extends "res://entities/models/broadside.gd"
## Ship Of The Line (Flagship), a skin for Broadside: pivots of its own. The
## pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each form
## fills only its own.

## The masts' feet, in the torso's space: main, her left, her right. The outer
## two lean out by SPLAY.
const MASTS := [Vector3(0, 0.6, -0.36), Vector3(0.24, 0.56, -0.31), Vector3(-0.24, 0.56, -0.31)]
const SPLAY := 0.24

var _hat: Node3D  ## All forms: the newspaper hat, the officer's bicorne, then the gilded one. It floats when she goes under.
var _tail_l: Node3D  ## All forms: the coat's long skirts, left and right of the split at the back. rotation.x swings one back (positive), z out.
var _tail_low_l: Node3D  ## The lower half of each, a joint of its own (a child of the upper half; the same turns).
var _tail_r: Node3D
var _tail_low_r: Node3D
var _masts: Array[Node3D] = []  ## Form 3: main, left, right. Each leans from its foot.
var _canvas: Array[Node3D] = []  ## Form 3: their sails, hung at the top yard (children of the masts). scale.y furls, rotation.x fills them.
var _ports_l: Node3D  ## Form 2 on: the row of gun port lids on each upper skirt, hinged at the top. Swing on rotation.z a little to clap them.
var _ports_r: Node3D
var _lantern: Node3D  ## Form 3: the stern lantern over her belt at the back. Swings on x and z.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.1, 0), head)
	_tail_l = pivot(Vector3(0.11, 0.02, -0.04), hips)
	_tail_low_l = pivot(Vector3(0.05, -0.34, -0.05), _tail_l)
	_tail_r = pivot(Vector3(-0.11, 0.02, -0.04), hips)
	_tail_low_r = pivot(Vector3(-0.05, -0.34, -0.05), _tail_r)
	for at: Vector3 in MASTS:
		var m := pivot(at, torso)
		m.rotation.z = -SPLAY * signf(at.x)
		_masts.append(m)
		_canvas.append(pivot(Vector3(0, 0.54 if at.x == 0.0 else 0.42, 0), m))
	_ports_l = pivot(Vector3(0.1, -0.12, 0), _tail_l)
	_ports_r = pivot(Vector3(-0.1, -0.12, 0), _tail_r)
	_lantern = pivot(Vector3(0, 0.2, -0.2), torso)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	_tail_l.rotation = _coat_l.rotation
	_tail_r.rotation = _coat_r.rotation
	_tail_low_l.rotation = Vector3(0.10 * gait_wave(-0.7) + 0.4 * _coat_b.rotation.x, 0, 0)
	_tail_low_r.rotation = Vector3(-0.10 * gait_wave(-0.7) + 0.4 * _coat_b.rotation.x, 0, 0)
	# The rolling deck.
	for i in 3:
		_masts[i].rotation.x = -0.03 - 0.06 * run + 0.02 * sin(time * 1.1 + i)
		_canvas[i].rotation.x = 0.04 * sin(time * 1.4 + 0.7 * i) + 0.10 * run + 0.18 * _heat * _heat
	_ports_l.rotation.z = 0.10 * _heat
	_ports_r.rotation.z = -0.10 * _heat
	_lantern.rotation = Vector3(0.10 * gait_wave(0.4), 0, 0.12 * sin(time * 1.6))
