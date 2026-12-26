extends "res://entities/models/bulkhead.gd"
## Dragon Gate (Flagship), a skin for Bulkhead: pivots of its own. The mesh
## hangs on them (tools/voyager_meshes/skins/bulkhead_dragon_gate.py).
## Every form has something on all of them, except where it says so.

## How far the leaves stand open at rest: shut, a crack, wide open.
const OPEN := [0.0, 0.0, 0.34, 1.35]

## The two temple doors on the front, hinged on the outer edge: rotation.y
## swings one open (left leaf: positive, right leaf: negative). 0 is shut.
var _leaf_l: Node3D
var _leaf_r: Node3D
## The dragon on each leaf, looking out along the leaf's face (+Z). Form 1: a
## flat bronze knocker, asleep. rotation.x tips the head down.
var _dragon_l: Node3D
var _dragon_r: Node3D
## Its lower jaw: rotation.x opens it (forms 2 and 3; in form 1 the knocker's ring).
var _jaw_l: Node3D
var _jaw_r: Node3D
var _bar: Node3D  ## The wooden bar across both leaves (form 1 only; empty later).
## The lanterns under the corners of the roof, team lit, and the tassel under each.
var _lantern_l: Node3D
var _lantern_r: Node3D
var _tassel_l: Node3D
var _tassel_r: Node3D
var _clouds: Node3D  ## Golden clouds and the sun disc behind the roof (form 3 only).


func _build() -> void:
	super()
	_leaf_l = pivot(Vector3(0.352, 0, 0.035), _slats)
	_leaf_r = pivot(Vector3(-0.352, 0, 0.035), _slats)
	_dragon_l = pivot(Vector3(-0.176, 0.33, 0.03), _leaf_l)
	_dragon_r = pivot(Vector3(0.176, 0.33, 0.03), _leaf_r)
	_jaw_l = pivot(Vector3(0, -0.035, 0.03), _dragon_l)
	_jaw_r = pivot(Vector3(0, -0.035, 0.03), _dragon_r)
	_bar = pivot(Vector3(0, 0.10, 0.09), _slats)
	_lantern_l = pivot(Vector3(0.56, 1.50, 0.30), _frame)
	_lantern_r = pivot(Vector3(-0.56, 1.50, 0.30), _frame)
	_tassel_l = pivot(Vector3(0, -0.22, 0), _lantern_l)
	_tassel_r = pivot(Vector3(0, -0.22, 0), _lantern_r)
	_clouds = pivot(Vector3(0, 1.45, -0.30), _frame)


func _pose(delta: float) -> void:
	super(delta)
	if dying or time <= 0.0:
		return
	# Until the animation pass: the doors give a little, the dragons breathe and
	# snap on a cast, the lanterns swing.
	var open: float = OPEN[clampi(form, 1, 3)]
	var push := 0.10 * cast_pulse + 0.05 * windup_blend
	_leaf_l.rotation.y = open + push * (1.0 if form > 1 else 0.3) + 0.015 * sin(time * 1.1) * open
	_leaf_r.rotation.y = -open - push * (1.0 if form > 1 else 0.3) + 0.015 * sin(time * 1.1 + 0.8) * open
	var bite := maxf(cast_env(), attack_kick)
	for q: float in [1.0, -1.0]:
		var head_ := _dragon_l if q > 0.0 else _dragon_r
		var jaw := _jaw_l if q > 0.0 else _jaw_r
		if form == 1:
			jaw.rotation.x = -0.12 * bite
			continue
		head_.rotation = Vector3(0.05 * sin(time * 1.2 + q), 0.10 * sin(time * 0.7 + q * 1.4), 0)
		jaw.rotation.x = 0.10 + 0.05 * sin(time * 1.2 + q) + 0.45 * bite
	var sway := 0.10 * sin(time * 1.5) + 0.25 * sin(gait_phase) * move_blend
	_lantern_l.rotation = Vector3(-0.3 * move_blend, 0, sway)
	_lantern_r.rotation = Vector3(-0.3 * move_blend, 0, sway)
	_tassel_l.rotation.z = 0.8 * sway
	_tassel_r.rotation.z = 0.8 * sway
	_clouds.position.y = 1.45 + 0.02 * sin(time * 0.9)
