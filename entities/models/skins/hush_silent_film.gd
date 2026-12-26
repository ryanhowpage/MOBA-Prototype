extends "res://entities/models/hush.gd"
## Silent Film, a skin for Hush: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her
## headset and radio are gone, so _cups, _antenna, _cord and _scarf are empty.

var _cap: Node3D  ## Form 1: the flat cap, on the crown of the head. May be tipped.
var _film_l: Node3D  ## Form 2: the loose film off the left arm, from the elbow. Swings about X.
var _film_l_end: Node3D  ## Form 2: its far half, a child of _film_l.
var _film_r: Node3D  ## Form 2: the loose film off the right arm.
var _film_r_end: Node3D  ## Form 2: its far half.
var _reel_a: Node3D  ## Form 3: the front reel on the projector. Turns about X.
var _reel_b: Node3D  ## Form 3: the rear reel.
var _lens: Node3D  ## Form 3: the projector's lens. Slides along Z.
var _screen_l: Node3D  ## Form 3: the left half of the screen cloak, from the shoulder. Swings about X, opens about Y.
var _screen_r: Node3D  ## The right half.
var _coat_l: Node3D  ## All forms: the left skirt of the jacket, later of the long coat. Hangs on the thigh.
var _coat_r: Node3D  ## The right one.


func _build() -> void:
	super()
	_cap = pivot(Vector3(0, 0.12, -0.01), head)
	_film_l = pivot(Vector3(0.03, -0.24, -0.05), arm_l)
	_film_l_end = pivot(Vector3(0.05, -0.2, -0.16), _film_l)
	_film_r = pivot(Vector3(-0.03, -0.24, -0.05), arm_r)
	_film_r_end = pivot(Vector3(-0.05, -0.2, -0.16), _film_r)
	_reel_a = pivot(Vector3(0.02, 0.2, 0.05), head)
	_reel_b = pivot(Vector3(0.02, 0.18, -0.13), head)
	_lens = pivot(Vector3(0, 0.0, 0.14), head)
	_screen_l = pivot(Vector3(0.08, 0.56, -0.12), torso)
	_screen_r = pivot(Vector3(-0.08, 0.56, -0.12), torso)
	_coat_l = pivot(Vector3.ZERO, leg_l)
	_coat_r = pivot(Vector3.ZERO, leg_r)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var sway := sin(time * 1.7)
	_film_l.rotation = Vector3(0.35 * walk + 0.10 * sway, 0, 0.05 * sin(time * 1.2))
	_film_l_end.rotation = Vector3(0.25 * walk + 0.16 * sin(time * 1.7 - 0.8), 0, 0)
	_film_r.rotation = Vector3(0.35 * walk - 0.10 * sway, 0, 0.05 * sin(time * 1.2 + 1.0))
	_film_r_end.rotation = Vector3(0.25 * walk + 0.16 * sin(time * 1.7 + 0.9), 0, 0)
	# The reels run all the time, a frame at a time.
	var turn := floorf(time * 16.0) / 16.0 * 2.4
	_reel_a.rotation.x = fmod(turn, TAU)
	_reel_b.rotation.x = fmod(turn * 0.8, TAU)
	_lens.position.z = 0.14 + 0.02 * maxf(windup_blend, attack_kick)
	_screen_l.rotation = Vector3(0.30 * walk + 0.03 * sway, 0.05 * sway, 0)
	_screen_r.rotation = Vector3(0.30 * walk + 0.03 * sway, -0.05 * sway, 0)
