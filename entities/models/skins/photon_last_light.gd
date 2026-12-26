extends "res://entities/models/photon.gd"
## Last Light, a Flagship skin for Photon. First a keeper with a hand lamp,
## then the lamp room itself on her back, then a lighthouse of light with a
## beam that turns round her head like a halo.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

var _hat: Node3D  ## The keeper's cap, the roof on her helmet, then the tower's gallery.
var _hand_lamp: Node3D  ## Form 1: the lamp on her belt, at its hook. It swings.
var _room: Node3D  ## Between her shoulders. Form 2: the lamp room. Form 3: the great ring lens. Empty in form 1.
var _lens: Node3D  ## Forms 2 and 3: the lens inside it, which turns round Y.
var _vane: Node3D  ## Form 2: the weather vane on its roof, which turns with the wind.
var _halo: Node3D  ## Form 3: the turning beam, round her head (rotation.y).
## The coat's skirt, front and back: the keeper's, the striped tower's, then the tower of light.
var _skirt_f: Node3D
var _skirt_b: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.10, 0.0), head)
	_hand_lamp = pivot(Vector3(0.21, 0.14, 0.02), torso)
	_room = pivot(Vector3(0, 0.50, -0.21), torso)
	_lens = pivot(Vector3(0, 0.30, -0.16), _room)
	_vane = pivot(Vector3(0, 0.74, -0.16), _room)
	_halo = pivot(Vector3(0, 0.05, -0.02), head)
	_skirt_f = pivot(Vector3(0, 0.12, 0.10), hips)
	_skirt_b = pivot(Vector3(0, 0.12, -0.10), hips)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	_hand_lamp.rotation = Vector3(0.12 * sin(time * 1.8) + 0.35 * walk * sin(gait_phase) + 0.3 * attack_kick, 0, 0.10 * sin(time * 1.3) + 0.12 * walk) * live
	_room.rotation = Vector3(0.03 * walk * sin(gait_phase * 2.0) + 0.05 * attack_kick, 0, 0.02 * sin(time * 1.1) + 0.03 * walk * sin(gait_phase)) * live
	if not dying:
		_lens.rotation.y = fmod(time * 1.6, TAU)
		_halo.rotation.y = fmod(time * 1.1, TAU)
	_vane.rotation.y = (0.6 * sin(time * 0.7) + 0.3 * sin(time * 1.9)) * live
	_skirt_f.rotation = Vector3(-0.03 - 0.05 * walk, 0, 0.03 * walk * sin(gait_phase)) * live
	_skirt_b.rotation = Vector3(0.04 + 0.14 * move_blend + 0.02 * sin(time * 1.7) + 0.12 * cast, 0, 0.03 * walk * sin(gait_phase)) * live
