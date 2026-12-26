extends "res://entities/models/epoch.gd"
## Sand King, a skin for Epoch: pivots of its own. She has no dial ring: the
## two hourglasses keep her time.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _mask: Node3D  ## The gold mask with its striped headcloth. In her death it lands on the pile.
var _beard: Node3D  ## The braided beard under the mask's chin.
var _glass_l: Node3D  ## The hourglass over the left shoulder, at its waist: turn it over on z.
var _glass_r: Node3D  ## The one over the right shoulder.
var _apron: Node3D  ## The lapis panel down the front of the robe.
var _robe_l: Node3D  ## The robe of sand, at the hips: its left side, right side and back. The hem swings and spreads with them; scale them down to empty the robe.
var _robe_r: Node3D
var _robe_back: Node3D


func _build() -> void:
	super()
	_mask = pivot(Vector3(0, 0, 0), head)
	_beard = pivot(Vector3(0, -0.15, 0.13), _mask)
	_glass_l = pivot(Vector3(0.44, 1.0, -0.04), torso)
	_glass_r = pivot(Vector3(-0.44, 1.0, -0.04), torso)
	_apron = pivot(Vector3(0, 0.14, 0.18), hips)
	_robe_l = pivot(Vector3(0.12, 0.02, 0), hips)
	_robe_r = pivot(Vector3(-0.12, 0.02, 0), hips)
	_robe_back = pivot(Vector3(0, 0.02, -0.12), hips)
