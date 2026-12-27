extends "res://entities/models/sapper.gd"
## Siege Engineer, a skin for Sapper: pivots of its own. They hold parts of the
## skin's mesh (tools/voyager_meshes/skins/sapper_siege_engineer.py).

var _horn_l: Node3D  ## The curled horns of the helm, each on its root.
var _horn_r: Node3D
var _shield: Node3D  ## The siege shield strapped to the left forearm.
var _skirt_f: Node3D  ## Mail skirt, front and back, hung from the belt.
var _skirt_b: Node3D
var _kegs: Node3D  ## The stack of powder kegs on the back.
var _keg: Node3D  ## The loose keg on top: it rolls away on death.
var _fuse: Node3D  ## The loose end of the fuse, down his right side.


func _build() -> void:
	super()
	_horn_l = pivot(Vector3(0.13, 0.11, -0.02), head)
	_horn_r = pivot(Vector3(-0.13, 0.11, -0.02), head)
	_shield = pivot(Vector3(0.1, -0.46, 0.0), arm_l)
	_skirt_f = pivot(Vector3(0, 0.12, 0.13), hips)
	_skirt_b = pivot(Vector3(0, 0.12, -0.13), hips)
	_kegs = pivot(Vector3(0, 0.5, -0.16), torso)
	_keg = pivot(Vector3(0, 0.15, -0.13), _kegs)
	_fuse = pivot(Vector3(-0.17, -0.04, -0.12), _kegs)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# Blast Mat: the shield on his arm grows into the full siege shield (_mat).
	_shield.scale = Vector3.ONE * (0.05 if _mat.scale.y > 0.3 else 1.0)
	var run := minf(stride_scale, 1.0)
	_skirt_f.rotation.x = -0.34 * absf(sin(gait_phase)) * run
	_skirt_b.rotation.x = 0.3 * absf(sin(gait_phase)) * run
	_fuse.rotation.x = 0.08 * sin(time * 1.7) + 0.25 * sin(gait_phase * 2.0) * run
