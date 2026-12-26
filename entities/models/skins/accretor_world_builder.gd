extends "res://entities/models/accretor.gd"
## World Builder, a Flagship skin for Accretor: bare rock, an ocean world, a
## garden world. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins), the same in all three forms: his shoulder
## plates (_plates) are small worlds, his rubble disk (_disk) is the ring and
## its twelve rocks (_rocks) are rubble / islands, ice and boats / garden islands.

## Two moons on their own middles, circling his chest inside the ring. They
## ride on _tilt, so they lean with the ring. position moves them.
var _moons: Array[Node3D] = []


func _build() -> void:
	super()
	for i in 2:
		_moons.append(pivot(moon_place(i, 0.0), _tilt))


## Where moon `i` is after `t` seconds.
static func moon_place(i: int, t: float) -> Vector3:
	var a: float = t * [0.7, -1.0][i] + [0.9, 3.6][i]
	return Vector3(sin(a) * 0.62, [0.3, -0.22][i], cos(a) * 0.62)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	for i in _moons.size():
		_moons[i].position = moon_place(i, time)
		_moons[i].rotation.y = time * 0.5
