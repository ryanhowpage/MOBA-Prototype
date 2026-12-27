extends "res://entities/models/maser.gd"
## Electric Eel (Deep Space), a skin for Maser: a long-jawed eel mask over the
## sealed helmet, a wet dark skin with a yellow belly, a fin down the back and
## a long tail. The fork is an eel of its own: two long jaws with a spark
## between them.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins):
##   _jaw            the mask's lower jaw, in the head: rotation.x opens it (positive)
##   _fin[0..2]      the back fin's three parts from the neck down, one soft skin: rotation.y leans each to a side
##   _tail[0..4]     the tail, each a child of the one before: rotation.x lifts it (negative), rotation.y sways it
##   _prong_u, _prong_d   the fork's upper and lower jaw: rotation.x opens the upper one with a negative turn, the lower one with a positive turn; keep it under 0.2
## The base's _cape and _dish are empty here.

const GOLD := Color("FFD873")
const TAIL: Array[Vector3] = [Vector3(0, 1.0, -0.12), Vector3(0, 0.80, -0.34), Vector3(0, 0.55, -0.52), Vector3(0, 0.32, -0.70), Vector3(0, 0.24, -0.94)]
const FIN: Array[Vector3] = [Vector3(0, 0.56, -0.13), Vector3(0, 0.40, -0.13), Vector3(0, 0.24, -0.12)]

var _jaw: Node3D
var _fin: Array[Node3D] = []
var _tail: Array[Node3D] = []
var _prong_u: Node3D
var _prong_d: Node3D


func _build() -> void:
	super()
	_jaw = pivot(Vector3(0, 0.07, -0.02), head)
	for at in FIN:
		_fin.append(pivot(at, torso))
	for i in TAIL.size():
		_tail.append(pivot(TAIL[i] - (TAIL[i - 1] if i > 0 else Vector3(0, hip_height, 0)), _tail[i - 1] if i > 0 else hips))
	_prong_u = pivot(Vector3(0, 0.03, 0.34), _fork)
	_prong_d = pivot(Vector3(0, -0.03, 0.34), _fork)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var white := clampf(0.45 * in_phase + 0.5 * charge, 0.0, 0.8)
	_rod_mat.emission = GOLD.lerp(Color.WHITE, white)
	_slit_mat.emission = GOLD
	_swim()


## The fin ripples, the tail sways in one slow wave and the jaws breathe.
func _swim() -> void:
	var run := minf(move_blend, 1.0)
	for i in _fin.size():
		_fin[i].rotation.y = (0.16 + 0.10 * run) * sin(time * 2.6 - 1.1 * i)
	for i in _tail.size():
		_tail[i].rotation = Vector3(-0.10 * run + 0.03 * sin(time * 1.3 - 0.5 * i), (0.10 + 0.07 * run) * sin(time * (1.5 + 2.0 * run) - 0.7 * i), 0)
	_jaw.rotation.x = 0.03 + 0.03 * sin(time * 1.7) + 0.10 * cast_env()
	var open := 0.015 * sin(time * 1.7) + 0.05 * windup_blend + 0.10 * charge
	_prong_u.rotation.x = -open
	_prong_d.rotation.x = open
