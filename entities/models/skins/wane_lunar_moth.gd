extends "res://entities/models/wane.gd"
## Lunar Moth, a skin for Wane: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## Fore and hind wings, at the shoulder blades. rotation.y folds a wing back
## (left: positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
var _hind_l: Node3D
var _hind_r: Node3D
## The long tails of the hind wings, three joints each, every joint a child of
## the one before and the first a child of its hind wing. They hang along -Y:
## rotation.x swings them forward and back, rotation.z sideways.
var _tail_l: Array[Node3D] = []
var _tail_r: Array[Node3D] = []
var _feeler_l: Node3D  ## Antennae, on the brow. rotation.x tips them forward.
var _feeler_r: Node3D
var _collar: Node3D  ## White fur and long feathers round her neck.

const TAIL := 0.25  ## Length of one tail joint.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.06, 0.62, -0.13), torso)
	_wing_r = pivot(Vector3(-0.06, 0.62, -0.13), torso)
	_hind_l = pivot(Vector3(0.05, 0.46, -0.13), torso)
	_hind_r = pivot(Vector3(-0.05, 0.46, -0.13), torso)
	for s in [1.0, -1.0]:
		var at: Node3D = _hind_l if s > 0.0 else _hind_r
		for i in 3:
			at = pivot(Vector3(0.205 * s, -0.385, -0.13) if i == 0 else Vector3(0, -TAIL, 0), at)
			(_tail_l if s > 0.0 else _tail_r).append(at)
	_feeler_l = pivot(Vector3(0.05, 0.13, 0.06), head)
	_feeler_r = pivot(Vector3(-0.05, 0.13, 0.06), head)
	_collar = pivot(Vector3(0, 0.70, 0), torso)


func _pose(delta: float) -> void:
	super(delta)
	if _wing_l == null or time <= 0.0:
		return
	var run := move_blend
	var busy := maxf(maxf(windup_blend, attack_kick), cast_env())
	var beat := sin(time * 1.1)
	var fan := 0.11 * beat * (1.0 - run) + 0.09 * sin(time * 7.0) * run
	var back := 0.10 + 0.32 * run - 0.16 * busy + fan
	for s in [1.0, -1.0]:
		var left: bool = s > 0.0
		(_wing_l if left else _wing_r).rotation = Vector3(0, back * s, (0.05 * beat - 0.10 * run + 0.10 * busy) * s)
		(_hind_l if left else _hind_r).rotation = Vector3(0, (back + 0.05 * sin(time * 1.1 - 0.7)) * s, 0.03 * sin(time * 1.1 - 0.6) * s)
		var tail := _tail_l if left else _tail_r
		for i in 3:
			var lag := time * 1.5 - 0.7 * i + (0.0 if left else 0.9)
			tail[i].rotation = Vector3(0.05 * sin(lag) + (0.26 - 0.05 * i) * run, 0, 0.08 * sin(lag * 0.8 + 0.5) + 0.05 * s)
		(_feeler_l if left else _feeler_r).rotation = Vector3(0.07 * sin(time * 1.7 + s) - 0.25 * run + 0.16 * flourish(), 0, -0.04 * sin(time * 1.3) * s)
	_collar.scale = Vector3.ONE * (1.0 + 0.012 * sin(time * 1.2))
