extends "res://entities/models/bloom.gd"
## Four Seasons, a skin for Bloom, in three forms: spring blossom, high summer,
## autumn with the first frost. Pivots of its own, for the animators (a form
## that has nothing on one leaves it empty):
##   _branch_l, _branch_r   the branches that grow out of the dome's base, from
##                their roots
##   _crown       what the hood wears: blossoms, a straw hat, a crown of frost
##   _hang_l, _hang_r   what hangs at the hips: a spray of blossom, ripe fruit, a
##                lantern plant; they swing

var _branch_l: Node3D
var _branch_r: Node3D
var _crown: Node3D
var _hang_l: Node3D
var _hang_r: Node3D


func _build() -> void:
	super()
	_branch_l = pivot(Vector3(0.20, 0.42, -0.34), torso)
	_branch_r = pivot(Vector3(-0.20, 0.42, -0.34), torso)
	_crown = pivot(Vector3(0, 0.16, -0.02), head)
	_hang_l = pivot(Vector3(0.23, 0.26, 0.06), torso)
	_hang_r = pivot(Vector3(-0.23, 0.26, 0.06), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var sway := 0.04 * sin(time * 1.1)
	var lag := gait_wave(-0.8)
	_branch_l.rotation = Vector3(0.05 * lag, 0, sway - 0.10 * cast_pulse)
	_branch_r.rotation = Vector3(0.05 * lag, 0, sway + 0.10 * cast_pulse)
	_crown.rotation = Vector3(0.03 * lag, 0, 0.02 * sin(time * 1.4))
	_hang_l.rotation = Vector3(-0.28 * lag + 0.2 * attack_kick, 0, 0.05 * sin(time * 1.5))
	_hang_r.rotation = Vector3(0.28 * lag, 0, 0.05 * sin(time * 1.5 + 1.0))
