extends "res://entities/models/sapper.gd"
## Issue Number One, a skin for Sapper (Flagship): pivots of its own. They hold
## parts of the skin's meshes (tools/voyager_meshes/skins/sapper_issue_number_one.py).
## Every form has the same pivots; the first has no cape and no panels yet.

var _cape: Node3D  ## The cape from the shoulders (short in form 2, long in form 3).
var _cape_b: Node3D  ## Its lower half.
var _panel_a: Node3D  ## Three comic panels that hang behind his back (form 3): left,
var _panel_b: Node3D  ## middle,
var _panel_c: Node3D  ## and right.
var _sash: Node3D  ## The bandolier of charges.


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.7, -0.17), torso)
	_cape_b = pivot(Vector3(0, -0.62, -0.1), _cape)
	_panel_a = pivot(Vector3(0.4, 0.62, -0.46), torso)
	_panel_b = pivot(Vector3(0, 1.0, -0.52), torso)
	_panel_c = pivot(Vector3(-0.4, 0.62, -0.46), torso)
	_sash = pivot(Vector3(0, 0.48, 0), torso)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	_cape.rotation.x = 0.05 + 0.02 * sin(time * 1.6) + 0.36 * run
	_cape_b.rotation.x = 0.04 * sin(time * 1.6 - 0.8) + (0.16 + 0.1 * sin(gait_phase * 2.0)) * run
	for i in 3:
		var p: Node3D = [_panel_a, _panel_b, _panel_c][i]
		p.position.y = [0.62, 1.0, 0.62][i] + 0.025 * sin(time * 1.3 + i * 2.1)
		p.rotation.z = 0.04 * sin(time * 0.9 + i * 1.4)
