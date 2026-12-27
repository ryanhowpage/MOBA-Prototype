extends "res://entities/models/wiretap.gd"
## Pirate Radio, a skin for Wiretap: a gramophone horn under a three-cornered
## hat, a sea coat in two tails and a clockwork parrot. _reel is the ship's
## wheel round the horn's throat, _spool the one on the back, _clamp the hook
## and _jaw_l its spring catch, _tails and _tips two rope ends.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The three-cornered hat, sitting on the horn: tips and slides. Its feather is on it.
var _hat_feather: Node3D  ## The long purple feather: swings about X and Z from its quill, off the left fold and back.
var _parrot: Node3D  ## The clockwork parrot on the left shoulder, its feet at the pivot. Facing +Z.
var _parrot_head: Node3D  ## Its head: turns about Y, nods about X.
var _parrot_wing_l: Node3D  ## Its left wing (+X), folded down its side: opens outward with +Z.
var _parrot_wing_r: Node3D  ## Its right wing: opens with -Z.
var _coat_tail_l: Node3D  ## The coat's left tail, from the belt: swings back with +X, out with +Z.
var _coat_tail_r: Node3D  ## The right tail: swings back with +X, out with -Z.
var _coat_end_l: Node3D  ## The lower half of each tail, on it.
var _coat_end_r: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.148, -0.02), _dial)
	_hat_feather = pivot(Vector3(0.115, 0.075, -0.03), _hat)
	_parrot = pivot(Vector3(0.266, 0.664, 0.045), torso)
	_parrot_head = pivot(Vector3(0, 0.214, 0.062), _parrot)
	_parrot_wing_l = pivot(Vector3(0.069, 0.163, 0.025), _parrot)
	_parrot_wing_r = pivot(Vector3(-0.069, 0.163, 0.025), _parrot)
	_coat_tail_l = pivot(Vector3(0.12, 0.08, -0.05), hips)
	_coat_tail_r = pivot(Vector3(-0.12, 0.08, -0.05), hips)
	_coat_end_l = pivot(Vector3(0.05, -0.32, -0.05), _coat_tail_l)
	_coat_end_r = pivot(Vector3(-0.05, -0.32, -0.05), _coat_tail_r)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var o := sin(time * 1.3) * 0.03
	_coat_tail_l.rotation = _coat_l.rotation * 0.4 + _coat_b.rotation * 0.6
	_coat_tail_r.rotation = _coat_r.rotation * 0.4 + _coat_b.rotation * 0.6
	_coat_end_l.rotation = Vector3(_coat_tail_l.rotation.x * 0.5 + o, 0, 0)
	_coat_end_r.rotation = Vector3(_coat_tail_r.rotation.x * 0.5 - o, 0, 0)
	_hat_feather.rotation = Vector3(0.10 * sin(time * 1.7), 0, 0.06 * sin(time * 1.1))


func on_revive() -> void:
	super()
	# Both wheels start again from the mark.
	_spin = 0.0
