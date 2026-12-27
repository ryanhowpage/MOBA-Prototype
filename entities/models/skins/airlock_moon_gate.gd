extends "res://entities/models/airlock.gd"
## Moon Gate, a skin for Airlock: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/airlock_moon_gate.py). The door ring and its
## panels (`_ring`, `_panels`) hold nothing here: the gate does not turn.

## How wide the fans stand when they are only blades (scale.z; 1 is wide open).
const FAN_SHUT := 0.075

## The round stone gate on its back. Everything on it moves with it.
var _gate: Node3D
## The full moon in the opening. position.y lets it rise and set, position.x
## carries it behind the stone.
var _moon: Node3D
## The dark of the moon, a night-blue disc that waits out of sight behind the
## stone at its right (-X). position.x 0.0 covers the moon whole; on the way
## there it wanes to a thin line.
var _shade: Node3D
var _branch: Node3D  ## The plum branch across the opening, rooted at the lower left (-X). rotation.z sways it.
## Two hanging lanterns in team light. rotation.x and rotation.z swing them.
var _lantern_l: Node3D
var _lantern_r: Node3D
## The sleeves: the upper half hangs under the forearm, the hem on the lower
## joint. rotation.x swings them along the arm's own front and back.
var _sleeve_l: Node3D
var _sleeve_l2: Node3D
var _sleeve_r: Node3D
var _sleeve_r2: Node3D
## The pleated leaf of each fan, on the blade. scale.z opens it: FAN_SHUT to 1.
var _fan_l: Node3D
var _fan_r: Node3D


func _build() -> void:
	super()
	_gate = pivot(Vector3(0, 0.5, -0.17), torso)
	_moon = pivot(Vector3(0.03, 0.05, -0.012), _gate)
	_shade = pivot(Vector3(-0.21, 0, -0.012), _moon)
	_branch = pivot(Vector3(-0.27, -0.24, -0.062), _gate)
	_lantern_l = pivot(Vector3(0.375, -0.10, -0.03), _gate)
	_lantern_r = pivot(Vector3(-0.375, -0.10, -0.03), _gate)
	_sleeve_l = pivot(Vector3(0.01, -0.34, -0.06), arm_l)
	_sleeve_l2 = pivot(Vector3(0, -0.16, -0.07), _sleeve_l)
	_sleeve_r = pivot(Vector3(-0.01, -0.34, -0.06), arm_r)
	_sleeve_r2 = pivot(Vector3(0, -0.16, -0.07), _sleeve_r)
	_fan_l = pivot(Vector3(0.066, 0.05, -0.07), _blades[0])
	_fan_r = pivot(Vector3(-0.066, 0.05, -0.07), _blades[1])


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_shade.scale = Vector3(0.001, 0.001, 0.001)
	_fan_l.scale.z = FAN_SHUT
	_fan_r.scale.z = FAN_SHUT
