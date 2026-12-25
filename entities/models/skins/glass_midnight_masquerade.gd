extends "res://entities/models/glass.gd"
## Midnight Masquerade, a skin for Glass: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The three-cornered hat and its feathers.
var _mask: Node3D  ## The gold half mask.
var _cape: Node3D  ## The cape.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.14, 0), head)
	_mask = pivot(Vector3(0, 0, 0.165), head)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)


## A simple swing until the animation pass: the cape follows the stride and
## streams out behind a cast. The mask's burst is in the effects.
func _pose(delta: float) -> void:
	super(delta)
	if _cape == null or time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var stream := cast_env() if cast_pulse > 0.0 else 0.0
	_cape.rotation = Vector3(0.10 + 0.34 * walk + 0.04 * sin(time * 1.6) + 0.45 * stream * (1.0 if cast_key == "W" else 0.4), 0.0, 0.05 * sin(gait_phase) * walk)
