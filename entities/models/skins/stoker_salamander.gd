extends "res://entities/models/stoker.gd"
## Salamander, a skin for Stoker: pivots of its own. They hold parts of the
## skin's mesh (tools/voyager_meshes/skins/stoker_salamander.py).

## Tail joints, each in the one before it (the first in the hips' space).
const TAIL := [Vector3(0, 0.0, -0.15), Vector3(0, -0.2, -0.16), Vector3(0.06, -0.22, -0.11), Vector3(0.14, -0.16, -0.05)]
## The three eggs, in the nest's space (_pack).
const EGGS := [Vector3(0.095, 0.03, -0.155), Vector3(-0.1, 0.015, -0.15), Vector3(0, -0.075, -0.17)]

var _tail_a: Node3D  ## The long thick tail, from the root,
var _tail_b: Node3D
var _tail_c: Node3D
var _tail_d: Node3D  ## to the tip.
var _throat: Node3D  ## The loose throat under the mask's jaw: it swells when he breathes.
var _lid_l: Node3D  ## Eyelids: open at rest, turned down (about 1.7 on X) they close.
var _lid_r: Node3D
var _egg_a: Node3D  ## The eggs in the nest. Egg c rolls out on death.
var _egg_b: Node3D
var _egg_c: Node3D
## The yellow patches: tail, legs, body, mask. On death they go dark in that order.
var _spots: Array[StandardMaterial3D] = []


func _build() -> void:
	super()
	for i in 4:
		_spots.append(DarkRelay.glow_mat(Color("F5B81E"), 0.45))
	_tail_a = pivot(TAIL[0], hips)
	_tail_b = pivot(TAIL[1], _tail_a)
	_tail_c = pivot(TAIL[2], _tail_b)
	_tail_d = pivot(TAIL[3], _tail_c)
	_throat = pivot(Vector3(0, -0.15, 0.13), head)
	_lid_l = pivot(Vector3(0.125, 0.125, 0.115), head)
	_lid_r = pivot(Vector3(-0.125, 0.125, 0.115), head)
	_egg_a = pivot(EGGS[0], _pack)
	_egg_b = pivot(EGGS[1], _pack)
	_egg_c = pivot(EGGS[2], _pack)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	for s in _spots:
		s.emission_energy_multiplier = 0.45
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var way := sin(time * 0.9) * (1.0 - run) * 0.1 + sin(gait_phase) * run * 0.2
	_tail_a.rotation.y = way
	_tail_b.rotation.y = way * 0.9
	_tail_c.rotation.y = 0.12 * sin(time * 0.9 - 0.9) * (1.0 - run) + 0.24 * sin(gait_phase - 0.8) * run
	_tail_d.rotation.y = 0.2 * sin(time * 0.9 - 1.6) * (1.0 - run) + 0.3 * sin(gait_phase - 1.5) * run
	_throat.scale = Vector3.ONE * (1.0 + 0.09 * sin(time * 3.4))
	var blink := 1.7 * pow(maxf(0.0, sin(time * 1.1)), 60.0)
	_lid_l.rotation.x = blink
	_lid_r.rotation.x = blink
