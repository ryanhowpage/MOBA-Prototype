extends "res://entities/models/coupler.gd"
## Transcontinental, a skin for Coupler: a yard engine, an express, a star engine.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). His lamp
## is the default's _lantern and the rods are the default's, in all three forms.

var _wheel_l: Node3D  ## The drive wheel on his left shoulder: turns round X.
var _wheel_r: Node3D  ## The one on his right shoulder.
var _bell: Node3D  ## The bell on the cab roof, hanging from its pin: swings round Z. Empty in form 3.
var _stack: Node3D  ## The smokestack, on the boiler behind his head: tips on any axis. All forms.
var _pilot: Node3D  ## The buffer beam (form 1) and cow catcher (forms 2, 3) in front of his hips: lifts round X.
var _track: Node3D  ## Form 3: the loop of glowing track round his knees. Tips a little; turns round Y.
var _cars: Node3D  ## Form 3: the tiny train that runs on the loop. Turns round Y inside _track.
var _miles := 0.0


func _build() -> void:
	super()
	_wheel_l = pivot(Vector3(0.16, -0.005, 0), arm_l)
	_wheel_r = pivot(Vector3(-0.16, -0.005, 0), arm_r)
	_bell = pivot(Vector3(0, 0.345, -0.05), head)
	_stack = pivot(Vector3(0, 0.7, -0.235), torso)
	_pilot = pivot(Vector3(0, 0.05, 0.3), hips)
	_track = pivot(Vector3(0, 0.6, 0.04))
	_track.rotation = Vector3(0.09, 0, 0.05)
	_cars = pivot(Vector3.ZERO, _track)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	if not dying:
		_miles += delta * (0.35 + 1.4 * run)
	_wheel_l.rotation.x = gait_phase
	_wheel_r.rotation.x = gait_phase
	_cars.rotation.y = _miles
	_bell.rotation.z = 0.25 * gait_wave() * run + 0.08 * sin(time * 1.9)
