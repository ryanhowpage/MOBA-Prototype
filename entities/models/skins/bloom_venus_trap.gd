extends "res://entities/models/bloom.gd"
## Venus Trap, a skin for Bloom: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The two big lobes behind her shoulders, hinged up her back. rotation.y shuts
## one over her like a hand (left: negative to -1.9, right: positive).
var _lobe_l: Node3D
var _lobe_r: Node3D
var _bud_l: Node3D  ## Small trap on a stalk, left shoulder. Turns to look at things.
var _bud_r: Node3D
var _jaw_l: Node3D  ## Its upper half: rotation.x 0.8 snaps it shut, negative opens it wider.
var _jaw_r: Node3D
var _pitchers: Array[Node3D] = []  ## Pitcher plants on the belt: far right, right, left, far left.


func _build() -> void:
	super()
	_lobe_l = pivot(Vector3(0.05, 0.86, -0.33), torso)
	_lobe_r = pivot(Vector3(-0.05, 0.86, -0.33), torso)
	_bud_l = pivot(Vector3(0.25, 0.7, -0.08), torso)
	_bud_r = pivot(Vector3(-0.25, 0.7, -0.08), torso)
	_jaw_l = pivot(Vector3(0.13, 0.225, 0.125), _bud_l)
	_jaw_r = pivot(Vector3(-0.13, 0.225, 0.125), _bud_r)
	for at: Vector3 in [Vector3(-0.3, 0.2, 0.06), Vector3(-0.13, 0.2, 0.215), Vector3(0.13, 0.2, 0.215), Vector3(0.3, 0.2, 0.06)]:
		_pitchers.append(pivot(at, hips))


func _pose(delta: float) -> void:
	super(delta)
	var breath := sin(time * 1.1)
	var snap := maxf(attack_kick, cast_env() if cast_pulse > 0.0 else 0.0)
	var shut := 0.14 + 0.05 * breath + 0.55 * snap + 0.18 * move_blend
	_lobe_l.rotation = Vector3(0.03 * breath, -shut, 0.0)
	_lobe_r.rotation = Vector3(0.03 * breath, shut, 0.0)
	# The small traps look about and bite at passing flies.
	var bite := pow(maxf(sin(time * 0.9), 0.0), 24.0)
	_bud_l.rotation = Vector3(0.06 * sin(time * 0.8), 0.3 * sin(time * 0.53), 0.05 * sin(time * 1.3))
	_bud_r.rotation = Vector3(0.06 * sin(time * 0.9 + 2.0), 0.3 * sin(time * 0.47 + 1.0), 0.05 * sin(time * 1.2))
	_jaw_l.rotation.x = 0.85 * maxf(bite, snap)
	_jaw_r.rotation.x = 0.85 * maxf(pow(maxf(sin(time * 0.9 + 2.3), 0.0), 24.0), snap)
	for i in _pitchers.size():
		_pitchers[i].rotation = Vector3(-0.35 * move_blend + 0.06 * sin(time * 1.5 + i), 0.0, 0.07 * sin(time * 1.25 + i * 1.7) + 0.1 * move_blend * sin(time * 7.0 + i))
