extends "res://entities/models/ferrite.gd"
## Meteor Golem, a skin for Ferrite: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _boulder_l: Node3D  ## The shoulder boulders, their crystals and team lights.
var _boulder_r: Node3D
var _slabs: Array[Node3D] = []  ## Crater slabs floating behind his shoulders: right, middle, left.
## Pebbles that circle him. They move by position round `torso`; `_orbit` is
## the angle of the first one, `pebble_speed` how fast they go and
## `pebble_reach` how far out (1 is at rest).
var _pebbles: Array[Node3D] = []
var _orbit := 0.0
var pebble_speed := 0.35
var pebble_reach := 1.0

const SLABS: Array[Vector3] = [Vector3(-0.29, 0.8, -0.36), Vector3(0, 0.95, -0.38), Vector3(0.29, 0.8, -0.36)]


func _build() -> void:
	super()
	_boulder_l = pivot(Vector3(0.42, 0.66, -0.02), torso)
	_boulder_r = pivot(Vector3(-0.43, 0.68, -0.03), torso)
	for at in SLABS:
		_slabs.append(pivot(at, torso))
	for i in 8:
		_pebbles.append(pivot(pebble_at(i, 0.0), torso))


## Where pebble `i` is when the ring has turned by `angle`.
func pebble_at(i: int, angle: float) -> Vector3:
	var a := angle + TAU * i / 8.0 + 0.3 * sin(i * 2.1)
	var r := (0.80 + 0.10 * sin(i * 4.7)) * pebble_reach
	return Vector3(sin(a) * r, 0.42 + 0.42 * sin(i * 2.6), cos(a) * r * 0.86)


func _pose(delta: float) -> void:
	super(delta)
	var push := maxf(attack_kick, cast_env() if cast_pulse > 0.0 else 0.0)
	_orbit += delta * pebble_speed * (1.0 + 2.0 * move_blend + 7.0 * push)
	for i in _pebbles.size():
		var p := pebble_at(i, _orbit)
		p.y += 0.035 * sin(time * 1.2 + i * 1.9)
		_pebbles[i].position = p * Vector3(1.0 + 0.18 * push, 1, 1.0 + 0.18 * push)
		_pebbles[i].rotation = Vector3(time * 0.5 + i, time * 0.7 + i * 2.0, 0)
	for i in _slabs.size():
		_slabs[i].position = SLABS[i] + Vector3(0, 0.022 * sin(time * 1.0 + i * 1.4) + 0.05 * push, -0.05 * push)
		_slabs[i].rotation.z = 0.03 * sin(time * 0.8 + i)
	_boulder_l.position.y = 0.66 + 0.008 * sin(time * 1.3)
	_boulder_r.position.y = 0.68 + 0.008 * sin(time * 1.3 + 0.8)
