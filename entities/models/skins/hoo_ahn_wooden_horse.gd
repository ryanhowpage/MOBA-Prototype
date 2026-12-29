extends "res://entities/models/hoo_ahn.gd"
## The Wooden Horse, a Deep Space skin for Hoo-Ahn: a horse of old planks that
## somebody left outside a gate. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). What was there already carries something new:
##   _front_l/_front_r  the two halves of its chest: small city gates on hinges
##                      at their outer edges (rotation.y, 0 shut)
##   _side_l/_side_r    a little door in each flank, hinged below (rotation.z)
##   _rear_l/_rear_r    two plank doors round the breech
##   _shells            sealed clay jars in a slot along its spine
## Asleep in Tank form: eyes shut, head low over the short barrel. In Cannon
## form the neck slides back along the spine, the eyes open and the chest does.
## The gates and the flank doors keep to their hinges whatever turns them.

var _neck: Node3D  ## The neck with its rope mane. It slides along the spine in Z.
var _head: Node3D  ## The head on the neck. rotation.x + is nose down.
var _ears: Node3D  ## Both ears. rotation.x + lays them forward.
## Both eyes, amber beads. scale.y 0.02 is shut (the carved line shows), 1 open.
var _eyes: Node3D
var _tail: Node3D  ## The rope tail behind the breech.
## The hatch in its belly, hinged at the back edge: rotation.x 0 shut, 1.6 open.
var _hatch: Node3D
## A rope ladder's length of rope under the hatch: scale.y 0.01 hidden, 1 on the floor
## while it kneels.
var _rope: Node3D

const NECK_AT := Vector3(0, 0.72, 0.40)
const NECK_BACK := Vector3(0, 0.80, -0.47)
const GATE := Vector3(0.50, 0.40, 0.665)
const FLANK := Vector3(0.552, 0.405, 0.0)
## This one's gun stays between its gates: it rises and tilts less.
const LIFT := 0.12
const PITCH := -0.15


func _build() -> void:
	super()
	_neck = pivot(NECK_AT, _hull)
	_head = pivot(Vector3(0, 0.20, 0.13), _neck)
	_ears = pivot(Vector3(0, 0.124, -0.062), _head)
	_eyes = pivot(Vector3(0, 0.043, 0.124), _head)
	_tail = pivot(Vector3(0, 0.72, -0.62), _hull)
	_hatch = pivot(Vector3(0, -0.145, -0.22), _hull)
	_rope = pivot(Vector3(0, -0.13, 0.02), _hull)
	_eyes.scale.y = 0.02
	_rope.scale = Vector3(1, 0.01, 1)
	acts_recall = true


func _fold(k: float) -> void:
	super(k)
	var gates := _stage(k, 0.05, 0.5)
	var rise := _stage(k, 0.24, 0.65)
	var back := _stage(k, 0.0, 0.52)
	_mount.position.y = LIFT * rise
	_cradle.rotation.x = PITCH * _stage(k, 0.4, 0.9)
	_front_l.rotation = Vector3(0, 2.15 * gates, 0)
	_front_r.rotation = -_front_l.rotation
	_side_l.rotation = Vector3(0, 0, -2.2 * _stage(k, 0.3, 0.7))
	_side_r.rotation = -_side_l.rotation
	# The neck lifts clear of the barrel, slides to the rear and sits up.
	_neck.position = NECK_AT.lerp(NECK_BACK, back) + Vector3.UP * 0.10 * sin(PI * back)
	_neck.rotation = Vector3(-0.95 * back, 0, 0)
	_head.rotation = Vector3(0.52 * back, 0, 0)
	_ears.rotation = Vector3(0.75 * _stage(k, 0.4, 0.7), 0, 0)


func _pose(delta: float) -> void:
	super(delta)
	_follow()


func _death_pose(d: float) -> void:
	super(d)
	_follow()


## Keeps the gates and the little doors on their hinges, the tail clear of the
## breech door, and the eyes shut or open.
func _follow() -> void:
	for s: float in [1.0, -1.0]:
		var side := Vector3(s, 1, 1)
		var gate := _front_l if s > 0.0 else _front_r
		gate.position = (GATE * side - _mount.position) + gate.basis * ((PLATE_AT - GATE) * side)
		var door := _side_l if s > 0.0 else _side_r
		door.position = FLANK * side + door.basis * ((SIDE_AT - FLANK) * side)
	_tail.rotation = Vector3(0, 0.5 * _breech.rotation.y, 0)
	_eyes.scale.y = lerpf(0.02, 1.0, _stage(_open, 0.45, 0.6)) * (1.0 - 0.98 * clampf(_lid.rotation.x / 1.5, 0.0, 1.0))
