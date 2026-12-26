extends "res://entities/models/accretor.gd"
## Sunken Temple, a skin for Accretor: the temple's five columns ride his
## rubble disk, its small side temples are his shoulder plates (_plates) and
## the fallen blocks between the columns are his rocks (_rocks).
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const COLUMNS := 5
const COLUMN_FAR := 0.96

## The columns, standing on the disk. Each pivot is at its column's foot, so
## it can tip over, stack or sink by itself. y is up while the disk is level.
var _columns: Array[Node3D] = []
var _dome: Node3D  ## The copper dome of the round temple over his head, at its lower rim.
## Weed hanging from the shoulders, left and right: rotation.x swings it
## forward and back, rotation.z sideways.
var _kelp_l: Node3D
var _kelp_r: Node3D


func _build() -> void:
	super()
	for i in COLUMNS:
		var c := pivot(column_place(i), _disk)
		c.rotation = column_lean(i)
		_columns.append(c)
	_dome = pivot(Vector3(0, 0.12, 0), head)
	_kelp_l = pivot(Vector3(0.36, 0.78, 0.24), torso)
	_kelp_r = pivot(Vector3(-0.36, 0.78, 0.24), torso)


## Where column `i` stands on the disk, and how the sea left it leaning.
static func column_place(i: int) -> Vector3:
	var a := TAU * (i + 0.28) / COLUMNS
	return Vector3(sin(a) * COLUMN_FAR, -0.24, cos(a) * COLUMN_FAR)


static func column_lean(i: int) -> Vector3:
	return Vector3([0.12, -0.10, 0.07, -0.14, 0.09][i], i * 1.1, [-0.09, 0.13, -0.12, 0.06, 0.11][i])


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.4, death_t) if dying else 1.0
	for i in COLUMNS:
		_columns[i].position = column_place(i) + Vector3(0, 0.035 * sin(time * 1.1 + i * 1.9) * live, 0)
	var drag := 0.16 * minf(stride_scale, 1.0)
	_kelp_l.rotation = Vector3(-drag + 0.09 * sin(time * 1.5), 0, 0.10 * sin(time * 1.15)) * live
	_kelp_r.rotation = Vector3(-drag + 0.09 * sin(time * 1.5 + 1.3), 0, 0.10 * sin(time * 1.15 + 0.9)) * live
