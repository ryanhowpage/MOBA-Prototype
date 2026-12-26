extends "res://entities/models/coil.gd"
## Heavyweight, a skin for Coil: a gym fighter, a contender, a champion of copper.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## back of the shorts is on Coil's own _flap, the drawstring or tassels on
## _tails, the skipping rope or medal on _chain.

var _towel_l: Node3D  ## Form 1 and 2: the towel's or robe's end in front of the left shoulder. Swings on rotation.x.
var _towel_r: Node3D  ## The right end.
var _robe: Node3D  ## Form 1 and 2: the hood (with the old gloves on it) or the robe down his back, from the shoulders. Trails on rotation.x.
var _belt: Node3D  ## Form 2 and 3: the plate of the champion's belt. It can lift off into his hands.
var _ropes: Array[Node3D] = []  ## Form 3: the three ropes round him, low to high, in his own space. They turn on rotation.y and bounce on position.y.
var _posts: Node3D  ## Form 3: the four corner posts that hold them.


func _build() -> void:
	super()
	_towel_l = pivot(Vector3(0.11, 0.66, 0.10), torso)
	_towel_r = pivot(Vector3(-0.11, 0.66, 0.10), torso)
	_robe = pivot(Vector3(0, 0.62, -0.19), torso)
	_belt = pivot(Vector3(0, 0.10, 0.20), hips)
	_posts = pivot(Vector3(0, 1.0, 0))
	for i in 3:
		_ropes.append(pivot(Vector3(0, 0.80 + 0.17 * i, 0)))
