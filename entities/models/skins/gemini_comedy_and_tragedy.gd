extends "res://entities/models/gemini.gd"
## Comedy And Tragedy (Deep Space), a skin for Gemini: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## right half (_r) is Comedy in gold, the left half (_l) Tragedy in silver.

var _mask_r: Node3D  ## The laughing mask, hung from its peg over the brow. Small tilts on x and z; in the death it slides off and lies looking up.
var _mask_l: Node3D  ## The weeping mask, the same.
var _horns_r: Node3D  ## The two horns of the jester's cap, with their bells. Sway on x and z.
var _horns_l: Node3D
var _ruff_r: Node3D  ## The ruffled collars, lying on the shoulders. A small bob on y, a small tilt.
var _ruff_l: Node3D
var _cape_r: Node3D  ## The curtain, right half: swings out behind on rotation.x (positive), sideways on z.
var _cape_low_r: Node3D  ## Its lower half, a joint of its own (a child of the upper half; the same turns).
var _cape_l: Node3D
var _cape_low_l: Node3D
var _bells_r: Node3D  ## Two bells on points of cloth over each shoulder. Swing on x and z.
var _bells_l: Node3D


func _build() -> void:
	super()
	_mask_r = pivot(Vector3(0, 0.16, 0.13), _helm_r)
	_mask_l = pivot(Vector3(0, 0.16, 0.13), _helm_l)
	_horns_r = pivot(Vector3(0, 0.16, -0.03), _helm_r)
	_horns_l = pivot(Vector3(0, 0.16, -0.03), _helm_l)
	_ruff_r = pivot(Vector3(-0.172, 0.735, 0), torso)
	_ruff_l = pivot(Vector3(0.172, 0.735, 0), torso)
	_cape_r = pivot(Vector3(-0.17, 0.66, -0.2), torso)
	_cape_low_r = pivot(Vector3(-0.02, -0.6, -0.08), _cape_r)
	_cape_l = pivot(Vector3(0.17, 0.66, -0.2), torso)
	_cape_low_l = pivot(Vector3(0.02, -0.6, -0.08), _cape_l)
	_bells_r = pivot(Vector3(-0.02, 0.1, 0), arm_r)
	_bells_l = pivot(Vector3(0.02, 0.1, 0), arm_l)
	acts_recall = true


## The masks and caps are wider than a bare helmet: folded away, they shrink too.
func _fold(helm: Node3D, arm: Node3D, away: bool, side: float) -> void:
	super(helm, arm, away, side)
	helm.scale = Vector3.ONE * (0.02 if away else 1.0)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var sway := sin(time * 1.7)
	var run := minf(stride_scale, 1.0)
	for s in [-1.0, 1.0]:
		var cape := _cape_l if s > 0.0 else _cape_r
		var low := _cape_low_l if s > 0.0 else _cape_low_r
		cape.rotation = Vector3(0.05 * sway * idle_weight() + 0.32 * run, 0, 0.03 * s)
		low.rotation = Vector3(0.05 * sin(time * 1.7 - 0.8) + 0.2 * run + 0.08 * gait_wave(-0.6), 0, 0)
		var bells := _bells_l if s > 0.0 else _bells_r
		bells.rotation = Vector3(0.12 * gait_wave(0.3 * s), 0, 0.05 * sin(time * 2.3 + s))
		var horns := _horns_l if s > 0.0 else _horns_r
		horns.rotation = Vector3(0.08 * gait_wave(0.9) + 0.04 * sin(time * 2.1 + s), 0, 0.05 * sin(time * 1.6 + 2.0 * s))
