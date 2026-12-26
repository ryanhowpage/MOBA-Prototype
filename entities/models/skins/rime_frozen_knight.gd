extends "res://entities/models/rime.gd"
## Frozen Knight, a skin for Rime: plate, a great helm and clear ice up his
## back. Pivots of its own, for the animators:
##   _plume     the frozen plume on the helm, from its socket
##   _tabard    the front of the tabard, from the belt: rotation.x swings it out
##   _tabard_b  the same behind

var _plume: Node3D
var _tabard: Node3D
var _tabard_b: Node3D


func _build() -> void:
	super()
	_plume = pivot(Vector3(0, 0.28, -0.015), head)
	_tabard = pivot(Vector3(0, 0.03, 0.262), torso)
	_tabard_b = pivot(Vector3(0, 0.03, -0.262), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# Frozen stiff: small, late moves.
	var swing := gait_wave(-0.6)
	var hit := sin(PI * attack_kick)
	_plume.rotation = Vector3(-0.10 * move_blend + 0.05 * swing + 0.16 * hit - 0.10 * windup_blend, 0, 0.04 * sin(time * 1.1))
	# The cloth hangs straight down whatever the chest does, clear of the knees.
	_tabard.rotation = Vector3(-torso.rotation.x - 0.16 * absf(swing) - 0.10 * stride_scale, 0, -torso.rotation.z)
	_tabard_b.rotation = Vector3(-torso.rotation.x * 0.6 + 0.14 * absf(swing) + 0.12 * stride_scale, 0, -torso.rotation.z)
