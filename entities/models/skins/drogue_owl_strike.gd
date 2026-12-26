extends "res://entities/models/drogue.gd"
## Owl Strike, a skin for Drogue: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The wings at the shoulder blades, half open at rest. rotation.y folds one
## back (left: positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
## Their outer halves with the long feathers, at the wrist: the same turns.
## Folding one back and down closes the fan.
var _tip_l: Node3D
var _tip_r: Node3D
var _fan: Node3D  ## The tail feathers. rotation.x lifts them (positive).
## The three claws of the striking talon on _piton, hinged at the knuckle.
## rotation.x opens them (_claws[0] and [1] positive, [2], the thumb, negative).
var _claws: Array[Node3D] = []


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.1, 0.62, -0.15), torso)
	_wing_r = pivot(Vector3(-0.1, 0.62, -0.15), torso)
	_tip_l = pivot(Vector3(0.36, 0.17, -0.02), _wing_l)
	_tip_r = pivot(Vector3(-0.36, 0.17, -0.02), _wing_r)
	_fan = pivot(Vector3(0, 0.02, -0.12), hips)
	for i in 3:
		_claws.append(pivot(Vector3(-0.09 + [0.026, -0.026, 0.0][i], -0.15, [0.03, 0.03, -0.034][i]), _piton))


func _pose(delta: float) -> void:
	super(delta)
	if _wing_l == null or time <= 0.0:
		return
	var breath := sin(time * 1.7)
	var run := move_blend
	# Broad and still at rest, folded back in a run, wide open as he lands.
	var land := 1.0 - ease01(absf(_chute_t - 0.35) / 0.55) if _chute_t < 1.2 else 0.0
	var strike := maxf(windup_blend, attack_kick)
	var fold := clampf(0.18 + 0.4 * run + 0.25 * strike - land, -0.3, 1.0)
	var lift := 0.05 * breath + 0.10 * run * sin(gait_phase * 2.0) + 0.35 * land + 0.30 * cast_env() - 0.25 * strike
	for s in [1.0, -1.0]:
		var wing := _wing_l if s > 0.0 else _wing_r
		var tip := _tip_l if s > 0.0 else _tip_r
		wing.rotation = Vector3(0, 0.95 * fold * s, lift * s)
		tip.rotation = Vector3(0, 0.55 * fold * s, (0.6 * lift - 0.7 * maxf(fold, 0.0)) * s)
	_fan.rotation = Vector3(0.08 * breath + 0.35 * run + 0.5 * land, 0, 0.12 * gait_wave())
	var open := 0.55 * windup_blend - 0.25 * attack_kick
	for i in 3:
		_claws[i].rotation.x = open * (1.0 if i < 2 else -1.0)
