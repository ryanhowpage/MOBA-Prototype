extends "res://entities/models/lagrange.gd"
## Still Point, a skin for Lagrange in three forms (Five Beads, Five Planets,
## Stopped Worlds). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/lagrange_still_point.py) and rest at zero turn;
## all of them carry something in every form unless the line says otherwise.
## Lagrange's own pivots carry on: _gyro the whole orbit, _buoys a singing bowl
## (form 1) or a small moon on each shoulder, _fins the two long scarf ends
## behind her shoulders, _tabard_f and _tabard_b the hanging front and back of
## the robe.

const BEADS := 5
## How far out the beads ride, from the middle of the orbit.
const BEAD_R := 0.60

var _beads: Array[Node3D] = []  ## The five beads, later planets. Each pivot is the middle of the orbit: turn y to move one along its ring, move it outward to let it go. Bead i rides at 72 * i degrees from +X toward +Z.
var _orbit_in: Node3D  ## Form 3 only: the thin inner ring with its small moons, round the same middle.
var _orbit_out: Node3D  ## Form 3 only: the tilted outer ring.
var _halo: Node3D  ## Behind her head, facing +Z. Form 1: the round straw hat on her back; form 2: a thin ring; form 3: a sun. Turn z.
var _sleeve_l: Node3D  ## The hanging end of the left sleeve, from the wrist: turn x and z to swing it.
var _sleeve_r: Node3D  ## The right one.


func _build() -> void:
	super()
	for i in BEADS:
		_beads.append(pivot(Vector3.ZERO, _gyro))
	_orbit_in = pivot(Vector3.ZERO, _gyro)
	_orbit_out = pivot(Vector3.ZERO, _gyro)
	_halo = pivot(Vector3(0, 0.03, -0.20), head)
	_sleeve_l = pivot(Vector3(0, 0.14, 0), hand_l)
	_sleeve_r = pivot(Vector3(0, 0.14, 0), hand_r)
