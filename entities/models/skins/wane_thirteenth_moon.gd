extends "res://entities/models/wane.gd"
## Thirteenth Moon, a skin for Wane: a navigator under a thin moon, then the
## moon's phases circling behind her, then a silver moon face looking down over
## her shoulders. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/wane_thirteenth_moon.py).

var _moon: Node3D  ## Every form. Facing +Z, above and behind her head: the thin moon, later the silver face.
var _phases: Node3D  ## The ring of moon phases (second and third form). Turns about Z.
var _moons: Array[Node3D] = []  ## Phase 0 (new) to 7, each on the middle of `_phases`: scale one to nothing to put it out (second and third form).
var _lid_l: Node3D  ## The silver face's left eyelid: rotate X 0 (half open) to 0.9 (shut) (third form).
var _lid_r: Node3D  ## Its right eyelid, the same way (third form).
var _cape: Node3D  ## The long cape on her back, in every form. Swings about X.
var _cape_low: Node3D  ## Its lower half, a child of `_cape`, in every form. Swings about X.


func _build() -> void:
	super()
	_moon = pivot(Vector3(0, 1.14, -0.24), torso)
	_phases = pivot(Vector3(0, 1.08, -0.28), torso)
	for i in 8:
		_moons.append(pivot(Vector3.ZERO, _phases))
	_lid_l = pivot(Vector3(0.145, 0.07, 0.1), _moon)
	_lid_r = pivot(Vector3(-0.145, 0.07, 0.1), _moon)
	_cape = pivot(Vector3(0, 0.66, -0.13), torso)
	_cape_low = pivot(Vector3(0, -0.66, -0.12), _cape)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.63) * move_blend
	_cape.rotation = Vector3(0.05 + 0.28 * move_blend + 0.03 * sin(time * 1.1) + 0.14 * spell, 0, 0.05 * lag)
	_cape_low.rotation = Vector3(0.12 * move_blend + 0.04 * sin(time * 1.1 - 0.9), 0, 0.06 * lag)
	if dying:
		return
	_moon.rotation = Vector3(0.05 * sin(time * 0.7), 0.06 * sin(time * 0.45), 0.04 * sin(time * 0.6))
	_phases.rotation.z = time * 0.22
	var blink := pow(maxf(sin(time * 0.9), 0.0), 60.0)
	_lid_l.rotation.x = 0.9 * blink
	_lid_r.rotation.x = 0.9 * blink
