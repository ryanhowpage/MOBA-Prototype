extends "res://entities/models/ansible.gd"
## First Contact, a skin for Ansible: a listening dish, then the voice that
## answered, then both in one turning ring of letters. The pivots hold parts of
## the skin's mesh (tools/voyager_meshes/skins/ansible_first_contact.py). A
## pivot is empty in the forms that have no part for it.

var _voice: Node3D  ## Form 2: the second voice, a dark lens floating behind her right shoulder. Face to +Z.
var _voice_ring: Node3D  ## The letter on its face. Turns about Z.
var _ring: Node3D  ## Form 3: the great ring of letters behind her. Turns about Z.
var _ring_in: Node3D  ## Its inner ring; turns the other way.
var _orbit: Node3D  ## Forms 2 and 3: letters round her waist. Turns about Y.
var _robe_f: Node3D  ## Form 3: front cloth. Hangs from the belt, swings about X.
var _robe_b: Node3D  ## Form 3: back cloth.


func _build() -> void:
	super()
	_voice = pivot(Vector3(-0.40, 0.80, -0.30), torso)
	_voice_ring = pivot(Vector3(0, 0, 0.05), _voice)
	_ring = pivot(Vector3(0, 0.70, -0.27), torso)
	_ring_in = pivot(Vector3(0, 0, 0.02), _ring)
	_orbit = pivot(Vector3(0, 0.10, 0), hips)
	_robe_f = pivot(Vector3(0, 0.1, 0.12), hips)
	_robe_b = pivot(Vector3(0, 0.1, -0.12), hips)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var lag := sin(gait_phase - 0.6) * move_blend
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	_voice.position = Vector3(-0.40, 0.80 + 0.035 * sin(time * 1.1), -0.30)
	_voice.rotation = Vector3(0.05 * sin(time * 0.8), 0.12 + 0.10 * sin(time * 0.5), 0.06 * sin(time * 0.9))
	_voice_ring.rotation.z = -time * 0.5
	_ring.rotation = Vector3(0.03 * sin(time * 0.7) - 0.10 * move_blend, 0, time * 0.16 + spell * 0.5)
	_ring_in.rotation.z = -time * 0.42 - spell
	_orbit.rotation = Vector3(0.10 + 0.04 * sin(time * 0.8), time * 0.45, 0.06 * cos(time * 0.6))
	_robe_f.rotation = Vector3(-0.10 * absf(lag) - 0.04 * sin(time * 1.4), 0, 0.05 * lag)
	_robe_b.rotation = Vector3(0.18 * move_blend + 0.05 * sin(time * 1.4 + 1.0), 0, -0.05 * lag)
