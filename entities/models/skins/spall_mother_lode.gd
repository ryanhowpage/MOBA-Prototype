extends "res://entities/models/spall.gd"
## Mother Lode, a skin for Spall: a prospector, crystal arms, a walking geode.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## On his head: the wide hat (forms 1, 2), the crown of crystal on the hood (form 3). Tips on any axis.
var _heart_l: Node3D  ## The left half of what is over his heart: the coat's lapel, the rock on his chest, half the geode's shell. Opens round Y, away from him.
var _heart_r: Node3D  ## The right half.
var _stone: Node3D  ## The one bright stone in the middle of his chest: on a cord, in the rock, his heart. All forms.
var _gems_l: Node3D  ## The rock and crystal over his left arm, moving with it. Empty in form 1.
var _gems_r: Node3D  ## The same over his right arm. Empty in form 1.
var _gems_back: Node3D  ## The crystals on his back (form 2), the open geode (form 3). Empty in form 1.
var _pick: Node3D  ## The pick in the loop at his right hip: swings round X and Z. All forms.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.06, 0), head)
	_heart_l = pivot(Vector3(0.15, 0.48, 0.08), torso)
	_heart_r = pivot(Vector3(-0.15, 0.48, 0.08), torso)
	_stone = pivot(Vector3(0.045, 0.6, 0.15), torso)
	_gems_l = pivot(Vector3.ZERO, arm_l)
	_gems_r = pivot(Vector3.ZERO, arm_r)
	_gems_back = pivot(Vector3(0, 0.47, -0.165), torso)
	_pick = pivot(Vector3(-0.215, 0.16, -0.05), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	_pick.rotation.x = 0.14 * gait_wave() * minf(stride_scale, 1.0)
