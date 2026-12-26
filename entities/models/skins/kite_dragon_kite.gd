extends "res://entities/models/kite.gd"
## Dragon Kite, a skin for Kite: pivots and moves of its own. The pivots hold
## parts of the skin's mesh (tools/voyager_meshes/skins). She wears the
## dragon's paper head; its body is a chain of eight discs that leaves her
## shoulders and rides the wind over her right side. Her drones are lanterns.

const JOINTS := 8
const STEP := 0.165  ## From one disc to the next, along the chain's own +Y.
## How the chain bends at rest, degrees, from her back to the tail.
const ARC := [Vector3(-44, 0, 2), Vector3(-8, 0, 12), Vector3(8, 0, 24), Vector3(14, 0, 30),
		Vector3(10, 0, 30), Vector3(4, 0, 22), Vector3(-4, 0, 4), Vector3(-8, 0, -22)]

var _dragon: Node3D  ## The whole paper head, over her sealed helmet. It can lift off.
var _jaw: Node3D  ## Its lower jaw: rotation.x > 0 opens it.
var _whisker_l: Node3D  ## Long gold whiskers beside the nose.
var _whisker_r: Node3D
var _body: Array[Node3D] = []  ## Eight joints, each a child of the one before.
var _tail: Node3D  ## Three silk streamers at the end of the chain.
var _fin_l: Node3D  ## The silk fans at her back: rotation.z folds them up or down.
var _fin_r: Node3D
var _sash: Node3D  ## The loose ends of her sash at the right hip.


func _build() -> void:
	super()
	_dragon = pivot(Vector3.ZERO, head)
	_jaw = pivot(Vector3(0, -0.115, 0.02), _dragon)
	_whisker_l = pivot(Vector3(0.105, -0.005, 0.27), _dragon)
	_whisker_r = pivot(Vector3(-0.105, -0.005, 0.27), _dragon)
	var at := torso
	for i in JOINTS:
		var j := pivot(Vector3(-0.02, 0.53, -0.2) if i == 0 else Vector3(0, STEP, 0), at)
		j.rotation_degrees = ARC[i]
		_body.append(j)
		at = j
	_tail = pivot(Vector3(0, 0.1, 0), at)
	_fin_l = pivot(Vector3(0.09, 0.5, -0.17), torso)
	_fin_r = pivot(Vector3(-0.09, 0.5, -0.17), torso)
	_sash = pivot(Vector3(-0.16, 0.2, 0.06), torso)
	# The tassels hang under the lanterns instead of trailing behind a drone.
	for r in _ribbons:
		r.position = Vector3(0, -0.17, 0)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var kick := ease01(attack_kick)
	for i in JOINTS:
		# A wave that runs down the chain; running lays it out behind her.
		var wave := sin(time * 2.6 - i * 0.75)
		var much := 0.03 + 0.012 * i + 0.03 * run
		_body[i].rotation = Vector3(deg_to_rad(ARC[i].x) - 0.05 * run + much * wave,
				0.05 * sin(time * 1.7 - i * 0.6), deg_to_rad(ARC[i].z) + much * sin(time * 2.1 - i * 0.7) - 0.03 * kick)
	_tail.rotation = Vector3(0.25 * sin(time * 3.1 - 5.0), 0, 0.2 * sin(time * 2.6 - 5.6))
	_jaw.rotation.x = 0.05 + 0.03 * sin(time * 1.6) + 0.35 * maxf(kick, sin(PI * cast_t()) if cast_pulse > 0.0 else 0.0)
	var flap := 0.07 * sin(time * 2.3) + 0.16 * run * gait_wave(-0.4) + 0.3 * kick
	_fin_l.rotation = Vector3(0.0, 0.25 * run, flap)
	_fin_r.rotation = Vector3(0.0, -0.25 * run, -flap)
	_whisker_l.rotation = Vector3(0.12 * sin(time * 2.4), 0.3 * run, 0.12 * sin(time * 1.9))
	_whisker_r.rotation = Vector3(0.12 * sin(time * 2.4 + 0.7), -0.3 * run, -0.12 * sin(time * 1.9 + 0.5))
	_sash.rotation = Vector3(0.3 * run + 0.1 * gait_wave(-0.9) * run, 0, -0.05 + 0.05 * sin(time * 1.8))
	for i in _ribbons.size():
		_ribbons[i].rotation = Vector3(0.22 * sin(time * 3.0 - i * 2.1), 0, 0.3 * run + 0.15 * sin(time * 2.2 + i))
