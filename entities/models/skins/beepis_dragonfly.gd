extends "res://entities/models/beepis.gd"
## Dragonfly, a skin for Beepis: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## Four glass wings: upper left, upper right, lower left, lower right.
## rotation.y beats one forward and back (left: negative goes forward),
## rotation.z lifts it (left: positive).
var _wings: Array[Node3D] = []
var _goggles: Node3D  ## Both compound eyes, bridge and feelers, over the helmet.
var _tail: Array[Node3D] = []  ## The long abdomen: five joints, each a child of the one before. rotation.x curls it up (positive).

const TAIL: Array[Vector3] = [Vector3(0, 0.2, -0.17), Vector3(0, 0.15, -0.33), Vector3(0, 0.07, -0.48), Vector3(0, -0.02, -0.62), Vector3(0, -0.095, -0.77)]


func _build() -> void:
	super()
	for at: Vector3 in [Vector3(0.055, 0.63, -0.265), Vector3(-0.055, 0.63, -0.265), Vector3(0.055, 0.49, -0.275), Vector3(-0.055, 0.49, -0.275)]:
		_wings.append(pivot(at, _torso))
	_goggles = pivot(Vector3(0, 0.87, 0.03), _torso)
	for i in TAIL.size():
		_tail.append(pivot(TAIL[i] - (TAIL[i - 1] if i > 0 else Vector3.ZERO), _tail[i - 1] if i > 0 else _torso))


func _pose(delta: float) -> void:
	super(delta)
	# The wings rest with a slow breath, shiver now and then, and blur when he moves.
	var shiver := pow(maxf(sin(time * 0.8), 0.0), 18.0)
	var beat := 0.05 * sin(time * 1.6) + (0.10 * shiver + 0.24 * move_blend + 0.2 * attack_kick) * sin(time * 46.0)
	for i in _wings.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var turn := beat if i < 2 else -beat
		_wings[i].rotation = Vector3(0, side * (0.10 + turn), side * (0.05 * sin(time * 1.6 + i) - 0.12 * move_blend))
	for i in _tail.size():
		_tail[i].rotation = Vector3(0.05 * sin(time * 1.4 - i * 0.7) + 0.09 * move_blend, 0.035 * sin(time * 0.9 - i * 0.6), 0)
	_goggles.rotation.z = 0.05 * sin(time * 0.7)
