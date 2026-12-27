extends "res://entities/models/sable.gd"
## Jackal Of The Dead, a skin for Sable: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _mask: Node3D  ## The whole jackal mask.
var _apron: Node3D  ## The linen front panel.


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0.04, 0), head)
	_apron = pivot(Vector3(0, 0.02, 0.2), hips)


## A simple swing until the animation pass: the linen hangs straight, and
## gives way to the knee.
func _pose(delta: float) -> void:
	super(delta)
	if _apron == null or time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	_apron.rotation.x = -torso.rotation.x * 0.35 - 0.16 * absf(sin(gait_phase)) * walk - 0.12 * (cast_env() if cast_pulse > 0.0 else 0.0)
