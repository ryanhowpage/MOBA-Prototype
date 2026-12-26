extends "res://entities/models/zerus.gd"
## Plague Doctor, a skin for Zerus: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The closed coat of Shroud Form hangs on `_coat`, which already billows. What
## belongs to one form hangs under that form's roots, so it goes with it.

## Condensed Form burns ember orange, not the lamp green of Shroud Form.
const EMBER := Color("FF9A2E")

var _hat: Node3D  ## The wide black hat.
var _cane: Node3D  ## The cane, by its handle in the right fist (Shroud Form).
var _bottles: Node3D  ## The three bottles on the coat's belt (Shroud Form).
var _tail_l: Node3D  ## The two long tails of the open coat (Condensed Form).
var _tail_r: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, -0.02), head)
	_cane = pivot(Vector3(0, -0.622, 0.004), _s_roots[4])
	_bottles = pivot(Vector3(0, 0.172, 0.17), _s_roots[1])
	_tail_l = pivot(Vector3(0.1, 0.16, -0.1), _c_roots[0])
	_tail_r = pivot(Vector3(-0.1, 0.16, -0.1), _c_roots[0])


func _pose(delta: float) -> void:
	if _crack_mat.emission != EMBER:
		for mat in [_crack_mat, _burst_mat]:
			mat.emission = EMBER
			mat.albedo_color = Color(EMBER, mat.albedo_color.a)
	super(delta)
	if time <= 0.0:
		return
	# The tails stream behind the low run and swing after a slash.
	var run := minf(stride_scale, 1.0)
	var kick := sin(PI * attack_kick)
	for t: Array in [[_tail_l, 1.0], [_tail_r, -1.0]]:
		var sway := sin(time * 2.3 + 0.9 * t[1]) * (0.05 + 0.07 * run)
		t[0].rotation = Vector3(0.10 + 0.72 * run + 0.35 * kick + sway, 0, t[1] * (0.05 + 0.12 * kick) + 0.6 * sway)
