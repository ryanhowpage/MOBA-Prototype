extends "res://entities/models/roche.gd"
## Moon Goddess, a skin for Roche: a tall crescent crown on the moon-plated
## helmet, a pleated gown, long silk, and two small moons that circle on their
## own above the ring of moon rock (_ring). The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins).

var _crown: Node3D  ## The crescent and the pearl over it. Turns about Z.
var _moons: Node3D  ## What the two moons circle on. Turns about Y.
var _moon_a: Node3D  ## The bigger moon with its ring of light, a child of _moons.
var _moon_b: Node3D  ## The smaller one, across from it.
var _gown: Node3D  ## The skirt of the gown, belt to floor. Swings about X and Z.
var _silk: Array[Node3D] = []  ## Long silk, first joint: left arm, right arm, the veil down the back. Swings about X and Z.
var _silk_end: Array[Node3D] = []  ## The lower half of each, a child of its first joint.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.1, -0.13), head)
	_moons = pivot(Vector3(0, 1.42, 0))
	_moon_a = pivot(Vector3(0.74, 0.16, 0), _moons)
	_moon_b = pivot(Vector3(-0.7, -0.14, 0), _moons)
	_gown = pivot(Vector3(0, 0.14, 0), hips)
	for at: Vector3 in [Vector3(0.22, 0.6, -0.1), Vector3(-0.22, 0.6, -0.1)]:
		_silk.append(pivot(at, torso))
	_silk.append(pivot(Vector3(0, 0.02, -0.19), head))
	for i in 3:
		_silk_end.append(pivot(Vector3(0, -0.52 if i < 2 else -0.6, -0.1), _silk[i]))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.7) * move_blend
	_moons.rotation = Vector3(0.1 * sin(time * 0.5), time * 0.55 + TAU * ease01(cast_t()) * float(cast_pulse > 0.0), 0.12)
	_moon_a.rotation.y = time * 0.4
	_moon_b.rotation.y = -time * 0.6
	_moon_a.position.y = 0.16 + 0.05 * sin(time * 1.2)
	_moon_b.position.y = -0.14 + 0.05 * sin(time * 1.2 + 2.0)
	_gown.rotation = Vector3(0.05 * move_blend, 0, 0.04 * lag + 0.02 * sin(time * 0.9))
	for i in 3:
		var tide := sin(time * 1.1 + i * 1.9)
		var out: float = [0.2, -0.2, 0.0][i]
		_silk[i].rotation = Vector3(0.1 + 0.4 * move_blend + 0.06 * tide + 0.25 * spell, 0, out * (0.6 + 0.8 * spell) + 0.05 * lag)
		_silk_end[i].rotation = Vector3(0.12 * sin(time * 1.1 + i * 1.9 - 0.9) + 0.25 * move_blend, 0, 0.1 * sin(time * 0.8 + i) + out * 0.3)
