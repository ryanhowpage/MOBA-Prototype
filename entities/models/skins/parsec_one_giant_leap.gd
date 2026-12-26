extends "res://entities/models/parsec.gd"
## One Giant Leap, a skin for Parsec in three forms (Track Athlete, Folded
## Boots, Star Leaper). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/parsec_one_giant_leap.py) and rest at zero turn;
## they carry something in every form unless the line says otherwise.
## Parsec's own pivots carry on: _pack the small pack, _shield the lane board
## (later a folded shield), _flap_l and _flap_r the pack's short fins, _ribbon
## the baton's cloth under the pack.

var _number: Node3D  ## The number bib on his chest, from its top edge: turn x to lift it (negative swings it out).
var _band_l: Node3D  ## The left tail of his headband, from the knot behind the head: turn x and y.
var _band_r: Node3D  ## The right one.
var _fold_l: Node3D  ## The plates of the left boot, round the ankle: turn y, or scale to open them. Form 1: the wings of a running shoe; form 2: folded space; form 3: a small spiral galaxy.
var _fold_r: Node3D  ## The right one.
var _wing_l: Node3D  ## Forms 2 and 3: the left folded wing on the pack, from its root: turn z and y. Empty in form 1.
var _wing_r: Node3D  ## The right one.
var _trail: Node3D  ## The star trail from the small of his back: turn x and z. Form 1: his jacket, tied round the waist.
var _trail_tip: Node3D  ## Its lower half, on _trail.


func _build() -> void:
	super()
	_number = pivot(Vector3(0, 0.585, 0.198), torso)
	_band_l = pivot(Vector3(0.025, 0.055, -0.185), head)
	_band_r = pivot(Vector3(-0.025, 0.055, -0.185), head)
	_fold_l = pivot(Vector3(0, -0.80, 0.0), leg_l)
	_fold_r = pivot(Vector3(0, -0.80, 0.0), leg_r)
	_wing_l = pivot(Vector3(0.13, 0.10, -0.06), _pack)
	_wing_r = pivot(Vector3(-0.13, 0.10, -0.06), _pack)
	_trail = pivot(Vector3(0, 0.03, -0.17), hips)
	_trail_tip = pivot(Vector3(0, -0.32, -0.04), _trail)
