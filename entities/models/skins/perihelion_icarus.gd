extends "res://entities/models/perihelion.gd"
## Icarus (Flagship), a skin for Perihelion: pivots of its own. The mesh hangs
## on them (tools/voyager_meshes/skins/perihelion_icarus.py).

## The wings, three joints each, every form: the root between the shoulder
## blades, the elbow, the wrist with the longest feathers. Half open at rest.
## On the left wing rotation.z (positive) lifts and rotation.y (positive) sweeps
## back; the right wing is the mirror (negate both). rotation.x tips the edge.
var _wing_l: Node3D
var _wing_l2: Node3D
var _wing_l3: Node3D
var _wing_r: Node3D
var _wing_r2: Node3D
var _wing_r3: Node3D
## One feather that has come loose, on a thread under the right wrist joint.
## Form 1; in form 2 a lit one; empty in form 3.
var _loose: Node3D
## The free ends of the harness, at the left and right hip (every form).
var _strap_l: Node3D
var _strap_r: Node3D


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.12, 0.56, -0.20), torso)
	_wing_l2 = pivot(Vector3(0.27, 0.22, -0.05), _wing_l)
	_wing_l3 = pivot(Vector3(0.25, -0.05, -0.02), _wing_l2)
	_wing_r = pivot(Vector3(-0.12, 0.56, -0.20), torso)
	_wing_r2 = pivot(Vector3(-0.27, 0.22, -0.05), _wing_r)
	_wing_r3 = pivot(Vector3(-0.25, -0.05, -0.02), _wing_r2)
	_loose = pivot(Vector3(0.02, -0.14, 0.03), _wing_r3)
	_strap_l = pivot(Vector3(0.20, 0.16, 0.10), hips)
	_strap_r = pivot(Vector3(-0.20, 0.16, 0.10), hips)


func _pose(delta: float) -> void:
	super(delta)
	if dying or time <= 0.0:
		return
	# Until the animation pass: the wings breathe, trail on a run and flare on a cast.
	var run := minf(stride_scale, 1.0)
	var flap := 0.07 * sin(time * 1.5)
	var flare := maxf(cast_env(), 0.6 * windup_blend)
	for q: float in [1.0, -1.0]:
		var root := _wing_l if q > 0.0 else _wing_r
		var mid := _wing_l2 if q > 0.0 else _wing_r2
		var end := _wing_l3 if q > 0.0 else _wing_r3
		root.rotation = Vector3(0.1 - 0.15 * flare, (0.18 + 0.40 * run - 0.15 * flare) * q, (flap - 0.10 * run + 0.22 * flare) * q)
		mid.rotation = Vector3(0, 0.10 * run * q, (0.8 * flap + 0.15 * flare) * q)
		end.rotation = Vector3(0, 0.10 * run * q, (0.09 * sin(time * 1.5 - 0.7) + 0.20 * flare) * q)
	_loose.rotation = Vector3(0.3 * run, 0.4 * sin(time * 1.1), 0.25 * sin(time * 1.7))
	var step_ := sin(gait_phase) * move_blend
	_strap_l.rotation = Vector3(0.25 * step_, 0, 0.05 * sin(time * 1.4))
	_strap_r.rotation = Vector3(-0.25 * step_, 0, 0.05 * sin(time * 1.4))
