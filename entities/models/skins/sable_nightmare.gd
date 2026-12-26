extends "res://entities/models/sable.gd"
## Nightmare, a skin for Sable: a sleeper in a dark robe, then the robe grows
## eyes, then a horse of black mist with a crescent horn. The pivots hold parts
## of the skin's mesh (tools/voyager_meshes/skins/sable_nightmare.py).

## Where the robe's eyes sit: [parent, place, turn about Y and X in degrees, size].
const EYES := [
	["torso", Vector3(0.09, 0.47, 0.165), 20.0, 0.0, 1.0], ["torso", Vector3(-0.1, 0.36, 0.16), -22.0, 0.0, 0.8],
	["torso", Vector3(0.02, 0.24, 0.16), 4.0, 0.0, 0.62], ["cloak", Vector3(-0.15, -0.16, -0.1), 180.0, 0.0, 1.35],
	["cloak", Vector3(0.09, -0.34, -0.13), 180.0, 0.0, 1.8], ["cloak", Vector3(-0.17, -0.56, -0.16), 180.0, 0.0, 1.2],
	["cloak", Vector3(0.14, -0.7, -0.19), 180.0, 0.0, 1.0],
]

var _mask: Node3D  ## The horse's head over the sealed helmet (third form).
var _horse_jaw: Node3D  ## Its lower jaw, a child of `_mask`. Opens about X (third form).
var _mane: Node3D  ## The mane down its neck (third form). Swings about X and Z.
var _tail: Node3D  ## The horse's tail (third form). Swings about X.
var _cap: Node3D  ## The end of the sleeper's nightcap (first form). Swings about X and Z.
var _eyes: Array[Node3D] = []  ## The robe's eyes (second and third form), facing their own +Z. Scale Y to shut one.


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0.04, 0), head)
	_horse_jaw = pivot(Vector3(0, -0.02, 0.08), _mask)
	_mane = pivot(Vector3(0, 0.16, -0.08), _mask)
	_tail = pivot(Vector3(0, 0.1, -0.14), hips)
	_cap = pivot(Vector3(0, 0.2, -0.08), head)
	for e: Array in EYES:
		var eye := pivot(e[1], torso if e[0] == "torso" else _cloak)
		eye.rotation_degrees = Vector3(e[3], e[2], 0)
		_eyes.append(eye)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.63) * move_blend
	_cap.rotation = Vector3(0.1 * sin(time * 1.4) + 0.25 * move_blend, 0, 0.14 * sin(time * 0.9) + 0.2 * lag)
	_mane.rotation = Vector3(0.12 * move_blend + 0.05 * sin(time * 1.8), 0, 0.08 * sin(time * 1.2) + 0.1 * lag)
	_tail.rotation = Vector3(0.18 + 0.45 * move_blend + 0.08 * sin(time * 1.6), 0, 0.2 * lag + 0.12 * sin(time * 1.1))
	_horse_jaw.rotation.x = 0.06 + 0.3 * attack_kick + 0.35 * spell
	for i in _eyes.size():
		# Each one blinks in its own time.
		var beat := fmod(time * (0.21 + 0.017 * i) + i * 0.37, 1.0)
		var shut := 1.0 - ease01(absf(beat - 0.5) / 0.05)
		if dying:
			shut = ease01((death_t - 0.1 * i) / 0.25)
		_eyes[i].scale.y = maxf(0.06, 1.0 - shut)
