extends "res://entities/models/coil.gd"
## Storm Drummer, a skin for Coil: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/coil_storm_drummer.py).

## The gold hoop behind his back that carries the drums. rotation.z rolls it,
## position.y lifts it off his shoulders.
var _hoop: Node3D
## The seven drums on the hoop, from his lower right over the top to his lower
## left. Each sits at its own middle: move one to drop it, scale one to beat it.
var _drums: Array[Node3D] = []
## The drumsticks in his fists, at the middle of the grip.
var _stick_l: Node3D
var _stick_r: Node3D
var _hair: Node3D  ## The swept-up hair, at the back of the helmet.
var _beard: Node3D  ## The cloud beard, at the chin.
## The belt of clouds: the front half and the back half, at the hips.
var _clouds_f: Node3D
var _clouds_b: Node3D


func _build() -> void:
	super()
	_hoop = pivot(Vector3(0, 0.83, -0.44), torso)
	for i in 7:
		var a := deg_to_rad(-123.0 + 41.0 * i)
		_drums.append(pivot(Vector3(sin(a), cos(a), 0) * 0.75, _hoop))
	_stick_l = pivot(Vector3(0, -0.165, 0.0), hand_l)
	_stick_r = pivot(Vector3(0, -0.165, 0.0), hand_r)
	_hair = pivot(Vector3(0, 0.08, -0.08), head)
	_beard = pivot(Vector3(0, -0.12, 0.13), head)
	_clouds_f = pivot(Vector3(0, 0.02, 0.1), hips)
	_clouds_b = pivot(Vector3(0, 0.02, -0.1), hips)


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	# Until the animation pass: the hoop breathes, and the drums take the beat.
	var beat := attack_kick + cast_env() * absf(sin(time * 14.0))
	_hoop.rotation = Vector3(0.05 * move_blend, 0, 0.03 * sin(time * 1.1))
	for i in _drums.size():
		_drums[i].scale = Vector3.ONE * (1.0 + 0.07 * beat * absf(sin(time * 9.0 + i * 0.9)))
	_hair.rotation = Vector3(-0.12 * move_blend + 0.03 * sin(time * 1.9), 0, 0.02 * sin(time * 1.3))
	_beard.rotation.x = 0.05 * sin(time * 1.7) + 0.12 * move_blend
	_clouds_f.position.y = 0.02 + 0.012 * sin(time * 1.6)
	_clouds_b.position.y = 0.02 + 0.012 * sin(time * 1.6 + 1.4)
