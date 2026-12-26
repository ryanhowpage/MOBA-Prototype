extends "res://entities/models/spall.gd"
## Crystal Stag, a skin for Spall: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _antler_l: Node3D  ## Crystal antlers, each from its root on the skull. They may break off.
var _antler_r: Node3D
var _ear_l: Node3D  ## Ears: rotation.z droops one (left: negative), rotation.y turns it to listen.
var _ear_r: Node3D
var _skirt: Array[Node3D] = []  ## Leaf panels on the hips: front, left, back, right.
var _tail: Node3D  ## The short white tail. rotation.x flicks it up (positive).


func _build() -> void:
	super()
	_antler_l = pivot(Vector3(0.075, 0.185, -0.02), head)
	_antler_r = pivot(Vector3(-0.075, 0.185, -0.02), head)
	_ear_l = pivot(Vector3(0.155, 0.12, -0.02), head)
	_ear_r = pivot(Vector3(-0.155, 0.12, -0.02), head)
	for at: Vector3 in [Vector3(0, 0.08, 0.13), Vector3(0.17, 0.08, 0), Vector3(0, 0.08, -0.13), Vector3(-0.17, 0.08, 0)]:
		_skirt.append(pivot(at, hips))
	_tail = pivot(Vector3(0, 0.12, -0.165), hips)


func _pose(delta: float) -> void:
	super(delta)
	var step := sin(time * 8.0) * move_blend
	var twitch := pow(maxf(sin(time * 1.3), 0.0), 30.0)
	_ear_l.rotation = Vector3(0, 0.35 * sin(time * 0.6), -0.1 - 0.35 * twitch)
	_ear_r.rotation = Vector3(0, 0.3 * sin(time * 0.5 + 1.4), 0.1 + 0.35 * pow(maxf(sin(time * 1.3 + 2.0), 0.0), 30.0))
	_skirt[0].rotation = Vector3(-0.2 * move_blend - 0.1 * absf(step) + 0.02 * sin(time * 1.4), 0, 0)
	_skirt[1].rotation = Vector3(0, 0, 0.08 * move_blend + 0.03 * sin(time * 1.2))
	_skirt[2].rotation = Vector3(0.24 * move_blend + 0.08 * step, 0, 0)
	_skirt[3].rotation = Vector3(0, 0, -0.08 * move_blend - 0.03 * sin(time * 1.2 + 0.7))
	_tail.rotation = Vector3(0.35 * move_blend + 0.5 * twitch, 0.2 * sin(time * 2.1), 0)
