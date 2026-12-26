extends "res://entities/models/perihelion.gd"
## Sun Lion, a skin for Perihelion: pivots and moves of its own. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins). Her mane of
## metal sun rays does what the default's halo and back plates do: it opens
## and grows with Heat Flare, Orbit Lock and every hit.

const MANE := 11

## Rays round the head, from low on her right over the top to low on her left.
## Each stands on its root along its own +Y: scale.y makes it longer,
## rotation.x > 0 lays it forward, < 0 back.
var _mane: Array[Node3D] = []
var _jaw: Node3D  ## The lion's lower jaw: rotation.x > 0 opens it.
var _shield: Node3D  ## The round sun shield outside her left forearm, face to +X.
var _cape: Array[Node3D] = []  ## Two joints, shoulders and knees: rotation.x > 0 lifts it back.
var _tail: Array[Node3D] = []  ## Three joints, the dark tuft on the last.


func _build() -> void:
	super()
	_jaw = pivot(Vector3(0, -0.085, 0.03), head)
	for i in MANE:
		var a := deg_to_rad(-140.0 + 28.0 * i)
		var ray := pivot(Vector3(sin(a) * 0.165, 0.03 + cos(a) * 0.165, -0.05), head)
		ray.rotation = Vector3(0, 0, -a)
		_mane.append(ray)
	_shield = pivot(Vector3(0.16, 0.17, 0.0), hand_l)
	_cape.append(pivot(Vector3(0, 0.7, -0.19), torso))
	_cape.append(pivot(Vector3(0, -0.58, -0.05), _cape[0]))
	_cape[0].rotation.x = 0.06
	_tail.append(pivot(Vector3(0.05, -0.02, -0.16), hips))
	_tail.append(pivot(Vector3(0.1, -0.24, -0.1), _tail[0]))
	_tail.append(pivot(Vector3(0.16, -0.14, 0.02), _tail[1]))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	# How far the default's halo opens right now, 0 at rest.
	var fire := maxf(_halo.scale.x - 1.0, 0.0) + 0.35 * maxf(_plates[0].rotation.x - 0.05, 0.0)
	for i in MANE:
		var side := absf(i - 5) / 5.0
		var breath := 0.03 * sin(time * 2.0 - i * 0.55)
		_mane[i].scale = Vector3(1.0 + 0.2 * fire, 1.0 + breath + 0.75 * fire, 1.0)
		_mane[i].rotation.x = 0.05 * sin(time * 1.6 - side * 2.0) - 0.16 * run + 0.3 * fire
	_jaw.rotation.x = 0.03 * sin(time * 1.5) + 0.5 * clampf(fire * 1.6, 0.0, 1.0)
	var lag := gait_wave(-0.8) * run
	_cape[0].rotation = Vector3(0.06 + 0.34 * run + 0.05 * lag + 0.25 * fire, 0.06 * lag, 0.03 * sin(time * 1.2))
	_cape[1].rotation = Vector3(0.18 * run + 0.1 * gait_wave(-1.5) * run + 0.04 * sin(time * 1.6), 0.04 * lag, 0)
	for i in 3:
		_tail[i].rotation = Vector3(0.2 * run, 0.22 * sin(time * 1.7 - i * 0.9), 0.12 * sin(time * 1.3 - i * 0.7))
