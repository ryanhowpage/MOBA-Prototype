extends "res://entities/models/tachyon.gd"
## Clockwork Racer, a skin for Tachyon: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The hand of the chest clock is on the Voyager's own `_dial`, the leather
## coat tails on `_coat`.

var _key: Node3D  ## The big winding key on her back. Turns on rotation.z.
var _cogs: Array[Node3D] = []  ## The three wheels in the chest clock, big, middle, small. Turn on rotation.z (neighbors turn opposite ways).
var _ears: Array[Node3D] = []  ## The cogs on the sides of her helmet, right and left. Turn on rotation.x.
var _goggles: Node3D  ## The goggles. Up on her brow at rotation.x -0.7.
var _pipes: Array[Node3D] = []  ## Three exhaust pipes a side, from the engine up, right and left. They fan out on rotation.z and shake.
var _scarf: Array[Node3D] = []  ## The two ends of the racing scarf, at the back of her neck. Trail on rotation.x (positive is up and back).


func _build() -> void:
	super()
	_key = pivot(Vector3(0, 0.5, -0.27), torso)
	for row in [[0.045, 0.435], [-0.06, 0.5], [-0.035, 0.385]]:
		_cogs.append(pivot(Vector3(row[0], row[1], 0.15), torso))
	_goggles = pivot(Vector3(0, 0.03, 0), head)
	for s in [-1.0, 1.0]:
		_ears.append(pivot(Vector3(0.155 * s, 0.03, -0.02), head))
		_pipes.append(pivot(Vector3(0.13 * s, 0.27, -0.2), torso))
		_scarf.append(pivot(Vector3(0.05 * s, 0.69, -0.13), torso))
