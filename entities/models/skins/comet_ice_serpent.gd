extends "res://entities/models/comet.gd"
## Ice Serpent, a skin for Comet: the tail is a long finned body that swims.
## It bends over the nine _tail_bits; everything Comet does with its tail works
## here too. Pivots of its own, for the animators (all on the head, _spin):
##   _jaw                     the lower jaw: rotation.x opens the mouth
##   _beard                   the frost beard under the jaw (on _jaw)
##   _whisker_l, _whisker_r   the long whiskers, turning at the nostrils
##   _frill_l, _frill_r       the webbed frill: rotation.y folds it back
##   _fin_l, _fin_r           the front fins: rotation.z flaps them

var _jaw: Node3D
var _beard: Node3D
var _whisker_l: Node3D
var _whisker_r: Node3D
var _frill_l: Node3D
var _frill_r: Node3D
var _fin_l: Node3D
var _fin_r: Node3D


func _build() -> void:
	super()
	_jaw = pivot(Vector3(0, -0.135, 0.09), _spin)
	_jaw.rotation.x = 0.16
	_beard = pivot(Vector3(0, -0.04, 0.12), _jaw)
	_whisker_l = pivot(Vector3(0.07, 0.02, 0.545), _spin)
	_whisker_r = pivot(Vector3(-0.07, 0.02, 0.545), _spin)
	_frill_l = pivot(Vector3(0.19, 0.04, -0.18), _spin)
	_frill_r = pivot(Vector3(-0.19, 0.04, -0.18), _spin)
	_fin_l = pivot(Vector3(0.19, -0.085, -0.16), _spin)
	_fin_r = pivot(Vector3(-0.19, -0.085, -0.16), _spin)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# No haze cone: the body is the tail.
	_coma.visible = false
	# The head looks where it goes instead of tumbling like a rock.
	_spin.rotation *= Vector3(1.0, 0.6, 0.6)
	var swim := time * lerpf(2.0, 4.2, move_blend)
	for i in _tail_bits.size():
		var seg: Node3D = _tail_bits[i]
		var grow := 0.35 + 0.65 * minf(i / 4.0, 1.0)
		seg.rotation.y += 0.17 * sin(swim - 0.85 * i) * grow
		seg.rotation.x += (0.09 * sin(swim * 0.7 - 0.8 * i + 1.0) + (0.05 if i < 4 else -0.05)) * grow
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var bite := maxf(cast, maxf(windup_blend, attack_kick))
	_jaw.rotation.x = 0.16 + 0.05 * sin(time * 1.8) + 0.42 * bite
	_beard.rotation = Vector3(-0.10 * sin(time * 1.8) + 0.35 * move_blend - 0.3 * bite, 0, 0.10 * sin(time * 1.3))
	var flare := 0.10 * sin(time * 1.4) - 0.30 * bite + 0.28 * move_blend
	_frill_l.rotation.y = flare
	_frill_r.rotation.y = -flare
	var flap := 0.22 * sin(swim * 0.8)
	_fin_l.rotation = Vector3(0.10 * cos(swim * 0.8), 0, flap)
	_fin_r.rotation = Vector3(0.10 * cos(swim * 0.8), 0, -flap)
	_whisker_l.rotation = Vector3(0.10 * sin(time * 1.7), 0.30 * move_blend + 0.08 * sin(time * 1.1), 0.10 * sin(time * 1.5))
	_whisker_r.rotation = Vector3(0.10 * sin(time * 1.7 + 0.8), -0.30 * move_blend - 0.08 * sin(time * 1.1 + 0.6), -0.10 * sin(time * 1.5 + 0.5))
