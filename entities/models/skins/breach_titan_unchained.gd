extends "res://entities/models/breach.gd"
## Titan Unchained (Flagship), a skin for Breach: pivots of its own. The mesh
## hangs on them (tools/voyager_meshes/skins/breach_titan_unchained.py).
## Every form uses all of them.

## The broken chain on each wrist: three joints, each a child of the last, hanging
## down -Y from the cuff at rest. Links on them in every form. Form 1: iron that
## hangs and drags. Form 2: hot and floating. Form 3: gold.
var _chain_l: Node3D
var _chain_l2: Node3D
var _chain_l3: Node3D
var _chain_r: Node3D
var _chain_r2: Node3D
var _chain_r3: Node3D
## The cuff on each wrist (every form). rotation.y turns it round the arm; the
## gap in it is on the outside in forms 1 and 2.
var _cuff_l: Node3D
var _cuff_r: Node3D
## The two ends off the neck collar. Form 1: down his chest. Form 2: up behind
## the shoulders. Form 3: one long gold chain that floats behind his back.
var _chain_neck: Node3D
## What stands on each shoulder: rough rock, then crags, then a mountain peak.
var _peak_l: Node3D
var _peak_r: Node3D
var _beard: Node3D  ## The carved beard under the helmet (every form).


func _build() -> void:
	super()
	_cuff_l = pivot(Vector3(0, -0.462, 0), arm_l)
	_cuff_r = pivot(Vector3(0, -0.462, 0), arm_r)
	_chain_l = pivot(Vector3(0.13, -0.47, -0.03), arm_l)
	_chain_l2 = pivot(Vector3(0, -0.14, 0), _chain_l)
	_chain_l3 = pivot(Vector3(0, -0.14, 0), _chain_l2)
	_chain_r = pivot(Vector3(-0.13, -0.47, -0.03), arm_r)
	_chain_r2 = pivot(Vector3(0, -0.14, 0), _chain_r)
	_chain_r3 = pivot(Vector3(0, -0.14, 0), _chain_r2)
	_chain_neck = pivot(Vector3(0, 0.72, 0), torso)
	_peak_l = pivot(Vector3(0.45, 0.80, 0), torso)
	_peak_r = pivot(Vector3(-0.45, 0.80, 0), torso)
	_beard = pivot(Vector3(0, -0.11, 0.10), head)


func _pose(delta: float) -> void:
	super(delta)
	if dying or time <= 0.0:
		return
	# Until the animation pass: the chains hang and swing, or float once they glow.
	var pace := sin(gait_phase) * move_blend
	var drift := sin(time * 1.3)
	for q: float in [1.0, -1.0]:
		var arm := arm_l if q > 0.0 else arm_r
		var root := _chain_l if q > 0.0 else _chain_r
		var mid := _chain_l2 if q > 0.0 else _chain_r2
		var end := _chain_l3 if q > 0.0 else _chain_r3
		if form == 1:
			root.basis = arm.basis.inverse() * Basis(Vector3.RIGHT, 0.25 * pace * q)
			mid.rotation = Vector3(0.18 * pace * q, 0, 0.04 * drift)
			end.rotation = Vector3(0.22 * pace * q, 0, 0.05 * drift)
		else:
			var lift := 1.0 if form == 2 else 0.8
			root.basis = arm.basis.inverse() * Basis.from_euler(Vector3(0.5 * lift, 0, (1.15 * lift + 0.10 * drift) * q))
			mid.rotation = Vector3(0.15, 0, (0.75 + 0.14 * sin(time * 1.6 + q)) * q)
			end.rotation = Vector3(0.1, 0, (0.70 + 0.18 * sin(time * 1.6 + q - 0.7)) * q)
	if form == 1:
		_chain_neck.rotation = Vector3(-0.06 * absf(pace), 0, 0.05 * pace)
	else:
		_chain_neck.rotation = Vector3(0.05 * drift - 0.12 * move_blend, 0.05 * sin(time * 0.9), 0)
	_beard.rotation.x = 0.04 * drift - 0.05 * absf(pace)
