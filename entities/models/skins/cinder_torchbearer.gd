extends "res://entities/models/cinder.gd"
## Torchbearer (Flagship), a skin for Cinder: pivots of its own. The mesh hangs
## on them (tools/voyager_meshes/skins/cinder_torchbearer.py).

## The torch and the fist that holds it, at the right wrist. The torch stands
## along the pivot's +Y (0.36 m to the flame); rotation.x tips it forward. Every
## form: a small one, a wide gold cup, a winged one.
var _torch: Node3D
## The ribbon, three joints, each a child of the last, hanging down -Y from
## between the shoulders at rest. rotation.x (positive) trails it back. Form 1: a
## short plain cloth. Form 2: long and burning. Form 3: two broad bands of light.
var _ribbon: Node3D
var _ribbon2: Node3D
var _ribbon3: Node3D
var _laurel: Node3D  ## Form 1: a tied headband. Forms 2 and 3: the laurel crown.
## The wings on her heels, outer and inner, facing back. rotation.z spreads
## them. Forms 1 and 2: a small feather each. Form 3: full wings.
var _wing_lo: Node3D
var _wing_li: Node3D
var _wing_ro: Node3D
var _wing_ri: Node3D


func _build() -> void:
	super()
	_torch = pivot(Vector3(0, -0.015, 0.005), hand_r)
	_ribbon = pivot(Vector3(0, 0.62, -0.165), torso)
	_ribbon2 = pivot(Vector3(0, -0.34, -0.02), _ribbon)
	_ribbon3 = pivot(Vector3(0, -0.34, -0.02), _ribbon2)
	_laurel = pivot(Vector3(0, 0.055, -0.02), head)
	_wing_lo = pivot(Vector3(0.055, -0.86, -0.05), leg_l)
	_wing_li = pivot(Vector3(-0.055, -0.86, -0.05), leg_l)
	_wing_ro = pivot(Vector3(-0.055, -0.86, -0.05), leg_r)
	_wing_ri = pivot(Vector3(0.055, -0.86, -0.05), leg_r)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		_torch.rotation = Vector3(0.6, 0, 0)
		return
	if dying:
		return
	# Until the animation pass: the torch stays upright, the ribbon streams.
	_torch.rotation = Vector3(clampf(0.35 - arm_r.rotation.x, -0.9, 1.3), 0, clampf(-arm_r.rotation.z * 0.8, -0.6, 0.6))
	var run := minf(stride_scale, 1.0)
	var long := 0.55 if form == 1 else 1.0
	_ribbon.rotation = Vector3((0.22 + 0.85 * run) * long + 0.05 * sin(time * 1.9), 0.10 * sin(time * 1.3), 0.06 * sin(time * 1.6))
	_ribbon2.rotation = Vector3(0.10 * run + 0.16 * sin(time * 1.9 - 0.9), 0.14 * sin(time * 1.3 - 0.8), 0.10 * sin(time * 1.6 - 0.8))
	_ribbon3.rotation = Vector3(0.12 + 0.24 * sin(time * 1.9 - 1.8), 0.20 * sin(time * 1.3 - 1.6), 0.14 * sin(time * 1.6 - 1.6))
	var beat := 0.10 * sin(time * 3.1) + 0.35 * absf(sin(gait_phase)) * run + 0.4 * cast_pulse
	_wing_lo.rotation.z = -beat
	_wing_ri.rotation.z = -beat
	_wing_li.rotation.z = beat
	_wing_ro.rotation.z = beat
