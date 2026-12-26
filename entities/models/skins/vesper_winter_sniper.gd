extends "res://entities/models/vesper.gd"
## Winter Sniper, a skin for Vesper: a fox mask, a birch cloak and a tail.
## Pivots of its own, for the animators:
##   _ear_l, _ear_r   the fox ears: rotation.x lays them back, y turns them
##   _cape, _cape_low the cloak and its lower half: rotation.x lifts it behind
##   _tail[0..3]      the tail from root to tip, each on the one before
##   _icicles         the ice under the barrel, on _gun

const TAIL := [Vector3(0, -0.02, -0.15), Vector3(0, -0.07, -0.15), Vector3(0, -0.03, -0.17), Vector3(0, 0.03, -0.17)]

var _ear_l: Node3D
var _ear_r: Node3D
var _cape: Node3D
var _cape_low: Node3D
var _icicles: Node3D
var _tail: Array[Node3D] = []


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.098, 0.17, -0.03), head)
	_ear_r = pivot(Vector3(-0.098, 0.17, -0.03), head)
	_cape = pivot(Vector3(0, 0.66, -0.13), torso)
	_cape_low = pivot(Vector3(0, -0.36, -0.1), _cape)
	_icicles = pivot(Vector3(0, -0.06, 1.2), _gun)
	var on: Node3D = hips
	for at: Vector3 in TAIL:
		on = pivot(at, on)
		_tail.append(on)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# The cloak follows the scarf it replaces, its lower half a beat later.
	_cape.rotation = Vector3(maxf(_scarf.rotation.x * 0.7, 0.0) + 0.02 * sin(time * 1.6), 0, _scarf.rotation.z * 0.35)
	_cape_low.rotation = Vector3(maxf(_scarf.rotation.x * 0.5, 0.0) + 0.04 * sin(time * 1.6 - 0.9) + 0.10 * move_blend * absf(gait_wave(-1.2)), 0, _scarf.rotation.z * 0.3)
	var hit := sin(PI * attack_kick)
	for i in _tail.size():
		_tail[i].rotation = Vector3(0.05 * sin(time * 1.2 - 0.8 * i) + 0.10 * move_blend, (0.14 * sin(time * 0.9 - 0.7 * i) + 0.16 * gait_wave(-0.5 - 0.5 * i) * move_blend) * (0.6 + 0.2 * i) + 0.12 * hit, 0)
	# Ears flat for the shot, and a turn toward a sound now and then.
	var flat := maxf(windup_blend, attack_kick)
	var turn := maxf(0.0, sin(time * 1.3) - 0.9) * 5.0
	_ear_l.rotation = Vector3(-0.55 * flat, 0.35 * turn, 0)
	_ear_r.rotation = Vector3(-0.55 * flat, -0.25 * maxf(0.0, sin(time * 1.9 + 1.0) - 0.9) * 5.0, 0)
	_icicles.rotation.x = -_gun.rotation.x * 0.25 + 0.10 * hit
