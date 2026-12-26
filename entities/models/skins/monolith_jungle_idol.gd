extends "res://entities/models/monolith.gd"
## Jungle Idol, a skin for Monolith: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _eye: Node3D  ## The jade eye. Turn it a little to look: at most 0.25 each way.
var _lid_t: Node3D  ## Upper lid, a stone shell. rotation.x 0 shuts it, -1.15 is wide open.
var _lid_b: Node3D  ## Lower lid. rotation.x 0 shuts it, 1.15 is wide open.
var _brow: Node3D  ## The heavy brow slab. rotation.x frowns (positive), position.y lifts it.
var _jaw: Node3D  ## Lower lip and teeth. position.y -0.09 opens the mouth, rotation.x drops it.
var _crown: Node3D  ## The stepped crown, plumes, moss and its team light: the top blocks.
var _vines: Array[Node3D] = []  ## Hanging vines: front right, front left, back left, back right.
var _bird: Node3D  ## The toucan on the crown. It turns its head by turning whole.


func _build() -> void:
	super()
	_eye = pivot(Vector3(0, 1.28, 0.335), _slab)
	_lid_t = pivot(Vector3(0, 1.28, 0.345), _slab)
	_lid_b = pivot(Vector3(0, 1.28, 0.345), _slab)
	_brow = pivot(Vector3(0, 1.56, 0.1), _slab)
	_jaw = pivot(Vector3(0, 0.75, 0.15), _slab)
	_crown = pivot(Vector3(0, 1.72, 0), _slab)
	for at: Vector3 in [Vector3(-0.47, 1.77, 0.385), Vector3(0.48, 1.77, 0.385), Vector3(0.42, 1.77, -0.35), Vector3(-0.44, 1.77, -0.35)]:
		_vines.append(pivot(at, _slab))
	_bird = pivot(Vector3(0.33, 1.963, 0.17), _slab)


func _pose(delta: float) -> void:
	super(delta)
	var blink := pow(maxf(sin(time * 0.62), 0.0), 60.0)
	var stare := maxf(attack_kick, cast_env() if cast_pulse > 0.0 else 0.0)
	var open := (0.72 + 0.28 * stare) * (1.0 - blink)
	_lid_t.rotation.x = -1.15 * open
	_lid_b.rotation.x = 1.15 * open
	_eye.rotation = Vector3(0.1 * sin(time * 0.37), 0.24 * sin(time * 0.29) * (1.0 - stare), 0)
	_brow.rotation.x = 0.05 * stare
	_brow.position.y = 1.56 - 0.02 * stare
	_jaw.position.y = 0.75 - 0.045 * stare - 0.006 * (1.0 + sin(time * 0.9))
	# The loose stones circle low, clear of the face.
	for i in _debris.size():
		_debris[i].position.y -= 0.35 + 0.21 * i
	for i in _vines.size():
		var back := -1.0 if i > 1 else 1.0
		_vines[i].rotation = Vector3(back * -0.05 - 0.16 * move_blend * back, 0, 0.06 * sin(time * 1.05 + i * 1.9))
	# He looks about in quick jerks, the way birds do.
	var look := floorf(time * 0.7)
	_bird.rotation.y = lerp_angle(_bird.rotation.y, 0.5 + 0.9 * sin(look * 2.4), 0.2)
	_bird.position.y = 1.963 + 0.012 * absf(sin(time * 5.0)) * move_blend
