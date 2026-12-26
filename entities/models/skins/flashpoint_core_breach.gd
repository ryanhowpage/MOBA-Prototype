extends "res://entities/models/flashpoint.gd"
## Core Breach (Flagship), a skin for Flashpoint: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const CORE_AT := Vector3(0, 0.42, 0.0)

var _heart: Node3D  ## The open core (third form), in the middle of the chest.
## Ring shields round the core, one inside the other. Each turns round its own Y axis.
var _ring_a: Node3D
var _ring_b: Node3D
var _ring_c: Node3D
var _cover: Node3D  ## The taped chest cover (first form) and its broken half (second). Hinged at the top: rotation.x opens it (negative).
var _beacon: Node3D  ## The one warning light, on top of the pack. rotation.y turns its reflector.
var _plates_l: Node3D  ## The suit's left side, cracked off and floating (third form): move it outward.
var _plates_r: Node3D  ## The right side.
var _turned := 0.0  ## How far the rings have come round.


func _build() -> void:
	super()
	_heart = pivot(CORE_AT, torso)
	_ring_a = pivot(CORE_AT, torso)
	_ring_b = pivot(CORE_AT, torso)
	_ring_c = pivot(CORE_AT, torso)
	_cover = pivot(Vector3(0, 0.66, 0.26), torso)
	_beacon = pivot(Vector3(0, 1.02, -0.30), torso)
	_plates_l = pivot(Vector3(0.30, 0.62, 0), torso)
	_plates_r = pivot(Vector3(-0.30, 0.62, 0), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_beacon.rotation.y = fmod(time * 2.4, TAU)
	if form < 3:
		return
	# The rings turn against each other, faster while she casts.
	var pace := 1.0 + 1.6 * cast_env()
	_turned = fmod(_turned + delta * pace, TAU * 10.0)
	_ring_a.rotation.y = _turned * 1.3
	_ring_b.rotation.y = -_turned * 0.9
	_ring_c.rotation.y = _turned * 0.6
	# What is left of the shell drifts out and back.
	var out := 0.018 + 0.018 * sin(time * 1.3)
	_plates_l.position = Vector3(0.30 + out, 0.62, 0)
	_plates_r.position = Vector3(-0.30 - out, 0.62, 0)
	_heart.scale = Vector3.ONE * (1.0 + 0.04 * sin(time * 5.0))
