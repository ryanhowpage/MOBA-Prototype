extends "res://entities/models/bulkhead.gd"
## Bank Vault, a skin for Bulkhead: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The round door hangs on the Voyager's own `_slats` (hinged on +X, with a
## dark empty safe behind it), the gold rides on `_sensor`, the ring of keys
## on `_tags`.

var _wheel: Node3D  ## The six-handled wheel on the door. Turns on rotation.z.
var _bolts: Node3D  ## The eight locking bars round the wheel: scale x and y to 0.8 to draw them in.
var _dials: Array[Node3D] = []  ## Combination dials beside the window, right and left. Turn on rotation.z.
var _gold: Array[Node3D] = []  ## Six gold bars, bottom row of three first, the top one last.
var _sacks: Array[Node3D] = []  ## Money sacks on the back, hung from their necks, right and left.


func _build() -> void:
	super()
	_wheel = pivot(Vector3(0, 0.285, 0.1), _slats)
	_bolts = pivot(Vector3(0, 0.285, 0.05), _slats)
	for s in [-1.0, 1.0]:
		_dials.append(pivot(Vector3(0.33 * s, 1.36, 0.25), _frame))
		_sacks.append(pivot(Vector3(0.29 * s, 0.63, -0.27), _frame))
	for row in [[-0.215, 0.06], [0.0, 0.06], [0.215, 0.06], [-0.108, 0.137], [0.108, 0.137], [0.0, 0.214]]:
		_gold.append(pivot(Vector3(row[0], row[1], -0.06), _sensor))


func _pose(delta: float) -> void:
	super(delta)
	# A steel door does not stretch the way the slats do.
	_slats.scale = Vector3.ONE
