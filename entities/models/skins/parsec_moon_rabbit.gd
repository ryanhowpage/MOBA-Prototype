extends "res://entities/models/parsec.gd"
## Moon Rabbit, a skin for Parsec: pivots and moves of its own. The pivots hold
## parts of the skin's mesh (tools/voyager_meshes/skins). The moon on his back
## hangs on `_pack` and shines with every jump; his shield (`_shield`) is the
## mortar's lid. He keeps the mallet up in front of him while nothing happens.

var _ear_l: Node3D  ## Lower half of each ear: rotation.x < 0 lays it back.
var _ear_r: Node3D
var _ear_tip_l: Node3D  ## Upper halves, children of the lower: they droop and lag.
var _ear_tip_r: Node3D
var _mallet: Node3D  ## The mallet, held at its grip in the right fist, head along +Z.
var _tail: Node3D  ## The round tail under the coat.


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.078, 0.185, -0.015), head)
	_ear_r = pivot(Vector3(-0.078, 0.185, -0.015), head)
	_ear_tip_l = pivot(Vector3(0, 0.2, 0), _ear_l)
	_ear_tip_r = pivot(Vector3(0, 0.2, 0), _ear_r)
	_ear_l.rotation = Vector3(-0.08, 0, -0.16)
	_ear_r.rotation = Vector3(-0.08, 0, 0.16)
	_ear_tip_l.rotation = Vector3(0.05, 0, -0.06)
	_ear_tip_r.rotation = Vector3(0.5, 0, 0.42)
	_mallet = pivot(Vector3(0, -0.02, 0.02), hand_r)
	_tail = pivot(Vector3(0, -0.03, -0.2), hips)


func _pose(delta: float) -> void:
	super(delta)
	for j in _jets:
		j.visible = false
	if dying:
		return
	var busy := maxf(maxf(windup_blend, ease01(attack_kick)), cast_env() if cast_pulse > 0.0 else 0.0)
	var ready := 1.0 - minf(busy, 1.0)
	arm_r.rotation += Vector3(-0.2, -0.75, -0.12) * ready
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var lag := gait_wave(-0.9) * run
	var perk := flourish()
	# Every few seconds one ear turns to listen.
	var listen := ease01(sin(time * 0.7) * 4.0 - 3.0)
	_ear_l.rotation = Vector3(-0.08 - 0.5 * run + 0.18 * lag + 0.1 * perk, 0.5 * listen, -0.16 - 0.1 * listen)
	_ear_r.rotation = Vector3(-0.08 - 0.5 * run - 0.18 * lag + 0.1 * perk, 0, 0.16)
	_ear_tip_l.rotation = Vector3(0.05 - 0.35 * run + 0.3 * gait_wave(-1.6) * run, 0, -0.06 + 0.04 * sin(time * 2.0))
	_ear_tip_r.rotation = Vector3(0.5 - 0.7 * run + 0.3 * gait_wave(-1.6) * run, 0, 0.42 - 0.2 * run)
	_tail.rotation = Vector3(0.12 * sin(time * 9.0) * perk, 0.25 * sin(time * 11.0) * perk + 0.2 * lag, 0)
