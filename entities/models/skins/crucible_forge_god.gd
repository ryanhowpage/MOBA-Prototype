extends "res://entities/models/crucible.gd"
## Forge God, a skin for Crucible: a smith, an anvil, an iron mountain.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). What
## circles her (horseshoes, ingots, broken iron) hangs on her own _ring, and the
## long apron of form 1 on her own _apron. Forms 2 and 3 have nothing on _apron.

var _hammer: Node3D  ## The hammer in her right hand, its shaft along +Y with the head on top; it turns in the fist. All forms.
var _crown: Node3D  ## On the helmet: a leather cap, an iron crest, a crown of peaks. Tips on any axis.
var _chest: Node3D  ## On her chest: the bib's pocket and tools, the anvil, the heart the river starts from. Turns round X.
var _rock_l: Node3D  ## On her left shoulder: a leather cap, an anvil, a mountain top. Tips on any axis.
var _rock_r: Node3D  ## The one on her right shoulder.


func _build() -> void:
	super()
	_hammer = pivot(Vector3.ZERO, hand_r)
	_hammer.basis = Basis(Quaternion(Vector3.UP, Vector3(-0.42, 0.58, 0.72).normalized()))
	_crown = pivot(Vector3(0, 0.15, 0), head)
	_chest = pivot(Vector3(0, 0.45, 0.23), torso)
	_rock_l = pivot(Vector3.ZERO, arm_l)
	_rock_r = pivot(Vector3.ZERO, arm_r)
