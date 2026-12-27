extends "res://entities/models/wiretap.gd"
## Ghost In The Wires, a skin for Wiretap: a telegraph pole, then a switchboard,
## then a coat drawn in light with nobody in it. The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins/wiretap_ghost_in_the_wires.py). A
## pivot is empty in the forms that have no part for it.
## What the default pivots hold: _reel turns about Z in every form (the
## sounder's needle, the rotary dial, the ring of signal bars). _spool is the
## paper reel in form 1 and empty after. _tails and _tips are the ends of the
## paper tape in form 1 and empty after. _aerial, _coat_l, _coat_r and _coat_b
## are always empty. _jaw_l is the telegraph key's lever in form 1 (_jaw_r is
## empty then), both halves of the plug's tip in form 2, two prongs of light
## in form 3.

var _halo: Node3D  ## Form 3: the inner ring of dots and dashes in the head. Turns about Z, against _reel.
var _coat_tail_l: Node3D  ## All forms: the coat's left tail, from the belt. Swings back with +X, out with +Z.
var _coat_tail_r: Node3D  ## All forms: the right tail. Swings back with +X, out with -Z.
var _coat_end_l: Node3D  ## All forms: the lower half of each tail, on it.
var _coat_end_r: Node3D
var _lines: Array[Node3D] = []  ## All forms: three cords that hang from the back: left, right, middle.
var _line_ends: Array[Node3D] = []  ## All forms: the lower half of each cord, with its plug, on it.
var _screens: Array[Node3D] = []  ## Forms 2 and 3: three small screens on the back, the lowest first. Each may tilt and hop.
var _phones_ring: Node3D  ## Form 3: turns about Y and carries the three telephones round the body.
var _phones: Array[Node3D] = []  ## Form 3: the telephones themselves, each on _phones_ring facing out. Bob and shake.


func _build() -> void:
	super()
	_halo = pivot(Vector3.ZERO, _dial)
	_coat_tail_l = pivot(Vector3(0.12, 0.08, -0.05), hips)
	_coat_tail_r = pivot(Vector3(-0.12, 0.08, -0.05), hips)
	_coat_end_l = pivot(Vector3(0.05, -0.32, -0.05), _coat_tail_l)
	_coat_end_r = pivot(Vector3(-0.05, -0.32, -0.05), _coat_tail_r)
	for x: float in [0.15, -0.15, 0.0]:
		var line := pivot(Vector3(x, 0.30 if x != 0.0 else 0.22, -0.17), torso)
		_lines.append(line)
		_line_ends.append(pivot(Vector3(0, -0.34, -0.08), line))
	for i in 3:
		_screens.append(pivot(Vector3([0.0, 0.015, -0.01][i], [0.235, 0.405, 0.545][i], [-0.205, -0.195, -0.185][i]), torso))
	_phones_ring = pivot(Vector3(0, 0.30, 0), hips)
	for i in 3:
		var a := TAU * i / 3.0
		var phone := pivot(Vector3(sin(a) * 0.52, [0.06, -0.10, 0.18][i], cos(a) * 0.52), _phones_ring)
		phone.rotation.y = a
		_phones.append(phone)
	acts_recall = true


func on_revive() -> void:
	super()
	_spin = 0.0


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var o := sin(time * 1.3) * 0.03
	_coat_tail_l.rotation = _coat_l.rotation * 0.4 + _coat_b.rotation * 0.6
	_coat_tail_r.rotation = _coat_r.rotation * 0.4 + _coat_b.rotation * 0.6
	_coat_end_l.rotation = Vector3(_coat_tail_l.rotation.x * 0.5 + o, 0, 0)
	_coat_end_r.rotation = Vector3(_coat_tail_r.rotation.x * 0.5 - o, 0, 0)
	_halo.rotation.z = time * 0.6
	_phones_ring.rotation.y = time * 0.5
	for i in 3:
		_lines[i].rotation = Vector3(_coat_b.rotation.x * 0.8 + 0.04 * sin(time * 1.6 + i), 0, 0.05 * sin(time * 1.2 + 2.0 * i))
		_line_ends[i].rotation = Vector3(_coat_b.rotation.x * 0.4 + 0.05 * sin(time * 1.6 + i - 0.8), 0, 0)
