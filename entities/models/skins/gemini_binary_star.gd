extends "res://entities/models/gemini.gd"
## Binary Star (Flagship), a skin for Gemini: pivots of its own. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins); each form fills
## only its own. The right half (_r) is the gold star, the left the violet one.

const EMBER := Color("FFB53A")
const PALE := Color("CDB4FF")

var _coal_r: Node3D  ## All forms: the light in each chest. Scale it to dim or swell it.
var _coal_l: Node3D
var _stream: Node3D  ## Form 2 on: the stream of light from one chest to the other. Hidden while a half is away.
var _ring: Node3D  ## Form 3: the thin ring round both, at the waist. Turns on rotation.y; keep the tilt.
var _planets: Array[Node3D] = []  ## Form 3: two small planets that ride the ring (its children). Each spins on y.
var _arc_r: Node3D  ## Form 3: the sun arcs that stand on each shoulder. Turn on x, breathe with scale.
var _arc_l: Node3D
var _coal_mat_r: StandardMaterial3D
var _coal_mat_l: StandardMaterial3D


func _build() -> void:
	super()
	_coal_mat_r = DarkRelay.glow_mat(EMBER, 1.5)
	_coal_mat_l = DarkRelay.glow_mat(PALE, 1.5)
	_coal_r = pivot(Vector3(-0.17, 0.47, 0.2), torso)
	_coal_l = pivot(Vector3(0.17, 0.47, 0.2), torso)
	_stream = pivot(Vector3(0, 0.47, 0.2), torso)
	_ring = pivot(Vector3(0, 0.34, 0), torso)
	_ring.rotation.z = 0.16
	for i in 2:
		var at := pivot(Vector3(0.62 if i == 0 else -0.62, 0, 0), _ring)
		_planets.append(at)
	_arc_r = pivot(Vector3(-0.03, 0.05, 0), arm_r)
	_arc_l = pivot(Vector3(0.03, 0.05, 0), arm_l)
	acts_recall = true


func _fold(helm: Node3D, arm: Node3D, away: bool, side: float) -> void:
	super(helm, arm, away, side)
	helm.scale = Vector3.ONE * (0.02 if away else 1.0)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# Only the star that is here burns; the stream needs both.
	var gone_l := not _helm_l.scale.is_equal_approx(Vector3.ONE)
	var gone_r := not _helm_r.scale.is_equal_approx(Vector3.ONE)
	_stream.visible = not gone_l and not gone_r
	_coal_l.scale = Vector3.ONE * (0.4 if gone_l else 1.0 + 0.06 * sin(time * 2.2))
	_coal_r.scale = Vector3.ONE * (0.4 if gone_r else 1.0 + 0.06 * sin(time * 2.2 + PI))
	_coal_mat_l.emission_energy_multiplier = 0.2 if gone_l else 1.5 + 0.4 * _form
	_coal_mat_r.emission_energy_multiplier = 0.2 if gone_r else 1.9 - 0.4 * _form
	_ring.rotation = Vector3(0.05 * sin(time * 0.7), time * 0.7, 0.16)
	for i in 2:
		_planets[i].rotation.y = time * 1.6
	_arc_r.scale = Vector3.ONE * (1.0 + 0.05 * sin(time * 1.9))
	_arc_l.scale = Vector3.ONE * (1.0 + 0.05 * sin(time * 1.9 + PI))
