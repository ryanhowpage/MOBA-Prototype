extends "res://entities/models/tachyon.gd"
## Before The Bell, a skin for Tachyon: a race starter, a racer whose next second
## runs ahead of her, a figure made of finish lines.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## tails of the coat are on Tachyon's own _coat, the stopwatch hand on _dial,
## the whistle on _fob. The coat tails are empty in form 3.

var _flag: Node3D  ## Form 1: the checkered flag on its pole, held on her back. Leans on rotation.z.
var _flag_cloth: Node3D  ## Form 1: the cloth, at the top of the pole. Waves on rotation.y.
var _ahead: Node3D  ## Form 2: the ghost of the next second, one step in front of her. It is see-through.
var _tape_l: Array[Node3D] = []  ## Form 2 and 3: the left ribbon of finish tape, three joints from her waist down, each a child of the one before. Plus on rotation.x trails up and back.
var _tape_r: Array[Node3D] = []  ## The right one.
var _trail_l: Node3D  ## Form 3: the light trails behind the left shoulder. They stream on rotation.x (plus is up and back).
var _trail_r: Node3D  ## The right ones.


func _build() -> void:
	super()
	_flag = pivot(Vector3(-0.10, 0.30, -0.19), torso)
	_flag_cloth = pivot(Vector3(0, 0.62, 0), _flag)
	_ahead = pivot(Vector3(0, 0, 0.42))
	for s in [1.0, -1.0]:
		var one: Array[Node3D] = [pivot(Vector3(0.09 * s, 0.20, -0.15), torso)]
		one.append(pivot(Vector3(0.03 * s, -0.27, -0.09), one[0]))
		one.append(pivot(Vector3(0.02 * s, -0.27, -0.08), one[1]))
		if s > 0.0:
			_tape_l = one
		else:
			_tape_r = one
	_trail_l = pivot(Vector3(0.14, 0.60, -0.12), torso)
	_trail_r = pivot(Vector3(-0.14, 0.60, -0.12), torso)
