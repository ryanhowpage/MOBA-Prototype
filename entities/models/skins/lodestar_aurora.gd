extends "res://entities/models/lodestar.gd"
## Aurora, a skin for Lodestar: a sealed white helm with her star (_star)
## turning behind it like a halo, a night-sky cloak with a fur collar, and four
## curtains of northern light behind her shoulders. The pivots hold parts of
## the skin's mesh (tools/voyager_meshes/skins).

## Where each curtain starts (torso space, left ones) and which way it points.
const VEILS := [[Vector3(0.13, 0.7, -0.27), 0.3, 0.16], [Vector3(0.1, 0.5, -0.3), 0.5, -0.12]]

var _cloak: Node3D  ## The fur-lined cloak on her back. Swings about X.
var _veil: Array[Node3D] = []  ## The curtains, first joint: left high, left low, right high, right low. Fold back about Y.
var _veil_end: Array[Node3D] = []  ## Their outer halves, each a child of its first joint. Fold about Y.
var _apron: Node3D  ## The star-sewn cloth in front. Hangs from the belt, swings about X.


func _build() -> void:
	super()
	_cloak = pivot(Vector3(0, 0.76, -0.17), torso)
	for s in [1.0, -1.0]:
		for v: Array in VEILS:
			var at: Vector3 = v[0]
			var root := pivot(Vector3(at.x * s, at.y, at.z), torso)
			_veil.append(root)
			_veil_end.append(pivot(Vector3(0.36 * s, 0, 0), root))
	_apron = pivot(Vector3(0, 0.1, 0.135), hips)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.63) * move_blend
	_cloak.rotation = Vector3(0.04 + 0.2 * move_blend + 0.03 * sin(time * 1.1) + 0.12 * spell, 0, 0.03 * lag)
	_apron.rotation = Vector3(-0.08 * absf(lag) - 0.03 * sin(time * 1.3), 0, 0.05 * lag)
	for i in 4:
		var s := 1.0 if i < 2 else -1.0
		var row: Array = VEILS[i % 2]
		var wave := sin(time * 0.9 + i * 1.7)
		var back: float = row[1] + 0.16 * wave + 0.4 * move_blend - 0.3 * spell
		_veil[i].rotation = Vector3(0, back * s, (row[2] + 0.06 * sin(time * 0.7 + i) + 0.14 * spell) * s)
		_veil_end[i].rotation = Vector3(0, (0.3 * sin(time * 0.9 + i * 1.7 - 1.1) + 0.2 * move_blend) * s, 0.08 * sin(time * 0.8 + i * 2.1) * s)
