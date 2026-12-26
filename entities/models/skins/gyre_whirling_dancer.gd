extends "res://entities/models/gyre.gd"
## Whirling Dancer, a skin for Gyre: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## silks fly on `_ring_parts` and her finger cymbals sit on `_vortex`.

## The three skirts, top to bottom, turning round Y at the waist. A larger
## scale in x and z opens them, a smaller one in y lifts the hem.
var _skirts: Array[Node3D] = []
var _hat: Node3D  ## The felt hat, on the crown of the head.
var _hat_tail: Node3D  ## The loose end of its band, down her back (on the hat).
var _sash: Node3D  ## The two fringed ends of the sash, at her left hip.


func _build() -> void:
	super()
	for i in 3:
		_skirts.append(pivot(Vector3(0, 0.09 - 0.05 * i, 0), hips))
	_hat = pivot(Vector3(0, 0.16, -0.01), head)
	_hat_tail = pivot(Vector3(0.02, 0.04, -0.2), _hat)
	_sash = pivot(Vector3(0.215, 0.19, 0.14), hips)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# The skirts follow the storm rings: they turn a little slower the lower
	# they hang, and open the faster she spins.
	var open := ease01(maxf(cast_env() if cast_pulse > 0.0 else 0.0, maxf(windup_blend, attack_kick) * 0.6))
	for i in 3:
		_skirts[i].rotation = Vector3(0.05 * gait_wave(-0.5 * i) * minf(stride_scale, 1.0), _spin * (0.55 - 0.1 * i), 0.0)
		var wide := 1.0 + (0.12 - 0.02 * i) * open
		_skirts[i].scale = Vector3(wide, 1.0 - 0.22 * open, wide)
	_hat_tail.rotation = Vector3(0.12 + 0.35 * minf(stride_scale, 1.0) + 0.06 * sin(time * 2.8), 0.0, 0.12 * sin(time * 1.9) + 0.3 * open)
	_sash.rotation = Vector3(-0.12 * gait_wave(-0.8), 0.0, 0.08 + 0.35 * open + 0.04 * sin(time * 2.3))
