extends "res://entities/models/shear.gd"
## Severed Thread (Flagship), a skin for Shear: pivots of its own. The mesh
## hangs on them (tools/voyager_meshes/skins/shear_severed_thread.py).

## The great scissors that take the saw's place, in the right fist (every
## form). `_shears` is the fist: its +Y runs out along the blades. `_blade_a`
## and `_blade_b` are the two halves, both on the screw, blade and finger ring
## in one piece. Opening: _blade_a.rotation.x positive, _blade_b.rotation.x
## negative, up to 0.45 each; at 0 they are shut.
var _shears: Node3D
var _blade_a: Node3D
var _blade_b: Node3D
## The ends of the measuring tape round the neck, down the chest (form 3: the
## ends of a gold stole). rotation.x lifts one forward.
var _tape_l: Node3D
var _tape_r: Node3D
## Loose threads at the hips, two joints each, the second a child of the first,
## hanging down -Y. Form 1: plain ones. Form 2 and 3: lit.
var _thread_l: Node3D
var _thread_l2: Node3D
var _thread_r: Node3D
var _thread_r2: Node3D
## The loom behind the shoulders: turns on rotation.z. Form 1 and 2: the three
## spools of thread on the back (they do not turn as one: leave it still).
## Form 3: the ring strung with stars, which turns slowly.
var _loom: Node3D
## The shuttle, form 3 only: slides across the loom on position.x (-0.3 to 0.3).
var _shuttle: Node3D


func _build() -> void:
	super()
	_shears = pivot(Vector3(-0.010, -0.60, -0.010), arm_r)
	_shears.basis = Basis(Vector3.UP, PI / 4) * Basis(Vector3.BACK, PI)
	_blade_a = pivot(Vector3(0, 0.22, 0), _shears)
	_blade_b = pivot(Vector3(0, 0.22, 0), _shears)
	_tape_l = pivot(Vector3(0.105, 0.52, 0.17), torso)
	_tape_r = pivot(Vector3(-0.105, 0.56, 0.165), torso)
	_thread_l = pivot(Vector3(0.20, 0.12, -0.06), hips)
	_thread_l2 = pivot(Vector3(0.02, -0.26, 0), _thread_l)
	_thread_r = pivot(Vector3(-0.20, 0.12, -0.06), hips)
	_thread_r2 = pivot(Vector3(-0.02, -0.26, 0), _thread_r)
	_loom = pivot(Vector3(0, 0.50, -0.30), torso)
	_shuttle = pivot(Vector3(0, 0.50, -0.33), torso)


func _pose(delta: float) -> void:
	super(delta)
	if dying or time <= 0.0:
		return
	# Until the animation pass: the scissors open on a wind-up and snap shut on
	# the hit, the threads and tape trail, the loom turns.
	var open := 0.10 + 0.015 * sin(time * 1.3) + 0.26 * maxf(windup_blend * (1.0 - attack_kick), 0.7 * sin(PI * cast_env()))
	open *= 1.0 - attack_kick
	_blade_a.rotation.x = open
	_blade_b.rotation.x = -open
	var step_ := sin(gait_phase) * move_blend
	var run := minf(stride_scale, 1.0) * move_blend
	_tape_l.rotation = Vector3(-0.12 - 0.10 * step_, 0, 0.03 * sin(time * 1.2))
	_tape_r.rotation = Vector3(-0.12 + 0.10 * step_, 0, 0.03 * sin(time * 1.2 + 1.0))
	for q: float in [1.0, -1.0]:
		var a := _thread_l if q > 0.0 else _thread_r
		var b := _thread_l2 if q > 0.0 else _thread_r2
		a.rotation = Vector3(0.10 + 0.55 * run + 0.06 * sin(time * 1.1 + q), 0, (0.12 + 0.05 * sin(time * 0.9)) * q)
		b.rotation = Vector3(0.10 + 0.35 * run + 0.12 * sin(time * 1.1 + q - 0.9), 0, 0.08 * q * sin(time * 0.9 - 0.8))
	if form >= 3:
		_loom.rotation.z = time * 0.15
		_shuttle.position.x = 0.26 * sin(time * 0.9)
