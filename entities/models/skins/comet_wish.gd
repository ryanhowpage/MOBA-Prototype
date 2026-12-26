extends "res://entities/models/comet.gd"
## Wish (Flagship), a skin for Comet: a folded paper star, then half a silver
## horse on a long tail, then a white horse of starlight. He flies as Comet does,
## his feet never touch the floor. For the animators, all inside _spin and there
## in every form:
##   _neck               the neck; in form 1 the star's top point. rotation.x bows it
##   _skull              the head, on _neck (forms 2 and 3): rotation.x nods
##   _mane[0..2]         three bunches of the mane, on _neck, from the ears down
##                       (forms 2 and 3): rotation.x lifts, rotation.y swings
##   _legs[i], _shins[i] front left, front right, hind left, hind right: rotation.x
##                       swings them. Form 1: the star's four lower points sit on
##                       _legs. Form 2: front legs only, the hind ones are empty
##   _tail, _tail_bits   the paper chain (1) or the long tail (2 and 3)
##   _tow                the wish on its tag (form 1)
##   hand_l, hand_r      two small stars (1 and 2) or galaxies (3) that circle him

const HIPS: Array[Vector3] = [Vector3(0.1, -0.1, 0.19), Vector3(-0.1, -0.1, 0.19), Vector3(0.11, -0.05, -0.21), Vector3(-0.11, -0.05, -0.21)]
const KNEES: Array[Vector3] = [Vector3(0, -0.22, 0), Vector3(0, -0.22, 0), Vector3(0, -0.21, 0.04), Vector3(0, -0.21, 0.04)]
const MANES: Array[Vector3] = [Vector3(0, 0.3, 0.08), Vector3(0, 0.19, -0.02), Vector3(0, 0.08, -0.09)]

var _neck: Node3D
var _skull: Node3D
var _mane: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []


func _build() -> void:
	super()
	_neck = pivot(Vector3(0, 0.08, 0.2), _spin)
	_skull = pivot(Vector3(0, 0.29, 0.14), _neck)
	for at in MANES:
		_mane.append(pivot(at, _neck))
	for i in 4:
		var leg := pivot(HIPS[i], _spin)
		_legs.append(leg)
		_shins.append(pivot(KNEES[i], leg))


func _pose(delta: float) -> void:
	super(delta)
	_coma.visible = false
	if time <= 0.0:
		return
	var run := move_blend
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var beat := time * lerpf(2.2, 8.5, run)
	# The star's points only wiggle; a horse gallops, in the air.
	var much := 0.3 if form == 1 else 1.0
	var reach := lerpf(0.16, 0.8, run) * much
	for i in 4:
		# The front pair and the hind pair each land one hoof after the other.
		var at := beat + (0.0 if i < 2 else 2.4) + (0.55 if i % 2 == 1 else 0.0)
		_legs[i].rotation.x = -reach * sin(at) - 0.45 * cast * much * (1.0 if i < 2 else -0.6)
		_shins[i].rotation.x = (0.25 + reach * 0.9 * (1.0 + cos(at))) if i < 2 else 0.12 + reach * 0.5 * (1.0 + cos(at))
	_neck.rotation = Vector3((0.05 * sin(time * 1.7) + 0.16 * run * sin(beat + 0.8) + 0.25 * windup_blend - 0.3 * attack_kick - 0.2 * cast) * much, 0.08 * sin(time * 0.9) * much, 0)
	_skull.rotation.x = -0.5 * _neck.rotation.x + 0.05 * sin(time * 2.3)
	for i in 3:
		_mane[i].rotation = Vector3(0.14 * run + 0.10 * sin(time * 2.6 - i * 0.7) + 0.25 * cast, 0.14 * sin(time * 1.9 - i * 0.6), 0)


func _death_extra(d: float) -> void:
	super(d)
	_coma.visible = false
