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
	acts_recall = true
	step_scale = 2.15
	motion_style({
		"breath_rate": 1.35, "breath": 0.8, "sway_rate": 0.7, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 8.5, "fidget_len": 2.0,
		"hip_roll": 0.1, "crouch": 0.0, "tilt": 0.15,
		"atk_lean": 0.4, "atk_recoil": 0.3, "atk_follow": 4.8,
		"cast_snap": 2.0, "cast_accent": "lean", "cast_amp": 1.6,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_coma.visible = false
	# Nor Comet's straight streamers: they stick out of a bent body.
	for st in _streamers:
		st.visible = false
	var bite := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var free := 1.0 - ease01(bite * 3.0)
	var swim := move_blend
	var breath := flourish() if not dying else 0.0
	var draw := breath * (1.0 - smoothstep(0.3, 0.67, flourish_t()))
	var blow := breath * smoothstep(0.24, 0.54, flourish_t())
	var wave := lerpf(sin(time * 1.52), sin(gait_phase), swim)
	var drift := Vector3(0.075 * wave + 0.16 * draw, HOVER + 0.055 * sin(time * 1.38) - 0.22 * swim + 0.21 * draw,
			0.26 - 0.22 * draw + 0.14 * blow)
	_core.position = _core.position.lerp(drift, free)
	_core.rotation = _core.rotation.lerp(Vector3(0.045 * swim, 0.09 * wave, -0.17 * wave * swim), free)
	_spin.rotation = _spin.rotation.lerp(Vector3(-0.48 * draw + 0.12 * blow, 0.12 * wave + 0.83 * draw - 0.2 * blow, -0.16 * draw), free)
	_tail.rotation = _tail.rotation.lerp(Vector3(-0.08, 0.0, 0.0), free)
	_tail.scale = _tail.scale.lerp(Vector3.ONE, free)
	# Local bends are differences of headings. A wave reaches the fluke
	# without the nine nested rotations winding up into a knot.
	var previous := Vector3.ZERO
	for i in _tail_bits.size():
		var seg: Node3D = _tail_bits[i]
		var heading := _heading(i, time, swim)
		heading.y -= draw * 0.72 * maxf(0.0, 1.0 - i / 4.0)
		heading.x -= draw * 0.55 * maxf(0.0, 1.0 - i / 3.0)
		seg.rotation = seg.rotation.lerp(heading - previous, free)
		previous = heading
	_jaw.rotation.x = 0.12 + 0.06 * sin(time * 1.8) + 0.45 * bite + 0.62 * blow
	_beard.rotation = Vector3(-0.16 * sin(time * 1.8) + 0.46 * swim - 0.32 * bite - 0.55 * blow, 0, 0.18 * wave)
	var flare := 0.13 * sin(time * 1.4) - 0.32 * bite + 0.32 * swim - 0.42 * breath
	_frill_l.rotation.y = flare
	_frill_r.rotation.y = -flare
	var flap := lerpf(0.36 * sin(time * 1.52 - 0.8), 0.22 * sin(gait_phase - 0.8), swim) + 0.5 * draw
	_fin_l.rotation = Vector3(0.16 * wave, 0.32 * swim, flap)
	_fin_r.rotation = Vector3(0.16 * wave, -0.32 * swim, -flap)
	_whisker_l.rotation = Vector3(0.22 * sin(time * 1.7), 0.38 * swim + 0.16 * sin(time * 1.1), 0.22 * wave + 0.34 * blow)
	_whisker_r.rotation = Vector3(0.22 * sin(time * 1.7 + 0.8), -0.38 * swim - 0.16 * sin(time * 1.1 + 0.6), -0.22 * wave - 0.34 * blow)


func _heading(i: int, clock: float, swim: float) -> Vector3:
	var slow := clock * 1.52 - 0.75 * i
	var fast := gait_phase - 0.88 * i
	var bend := lerpf(0.68 * sin(slow), 0.99 * sin(fast), swim)
	var heave := lerpf(0.32 * cos(slow - 0.6), 0.16 * cos(fast), swim)
	return Vector3(heave, bend * (0.72 + 0.05 * i), 0.18 * bend)


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var close := smoothstep(0.0, maxf(0.5, t + left - 2.0), t)
	var hook := smoothstep(0.0, 0.85, t)
	var turn := 1.28 * t + 0.22 * t * t
	var launch := maxf(0.0, 1.5 - left)
	var rise := smoothstep(0.0, 0.66, launch)
	var radius := lerpf(0.69, 0.405, close)
	var tilt := 0.18 * sin(2.4 * t) + 0.82 * (1.0 - smoothstep(1.35, 2.35, left))
	var wheel := Basis(Vector3.BACK, tilt * (1.0 - rise)) * Basis(Vector3.UP, turn)
	var center := Vector3(0, HOVER + 0.08 * sin(t * 3.0) + 2.35 * launch * launch, 0)
	var orbit := wheel * Vector3(-radius, 0.0, 0.15)
	_core.position = _core.position.lerp(center + orbit * hook * (1.0 - rise), w)
	var pitch := -1.54 * smoothstep(0.0, 0.48, launch)
	var frame := wheel * Basis(Vector3.RIGHT, pitch)
	_core.basis = _core.basis.orthonormalized().slerp(frame, w)
	_spin.rotation = _spin.rotation.lerp(Vector3(-0.12 * rise, 0.36 + 0.38 * (1.0 - hook), -0.12), w)
	_tail.rotation = _tail.rotation.lerp(Vector3.ZERO, w)
	_tail.scale = _tail.scale.lerp(Vector3.ONE, w)
	# Peel the ring open from the snout. Each joint follows the last
	# one's path upward a fraction of a second later.
	var arc := 0.2 / radius
	for i in _tail_bits.size():
		var seg: Node3D = _tail_bits[i]
		var delay := 0.115 + i * 0.067
		var peel := smoothstep(delay, delay + 0.48, launch)
		var yaw := -(1.27 + i) * arc
		yaw += 0.21 * sin(3.0 * t - i * 0.7) * (1.0 - close)
		var next := wheel * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -1.54 * peel)
		seg.basis = seg.basis.slerp(frame.transposed() * next, w * smoothstep(0.0, 0.55, t - i * 0.055))
		frame = next
	_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.18 + 0.35 * close - 0.4 * rise, w)
	_fin_l.rotation.z = lerpf(_fin_l.rotation.z, 0.48 - rise, w)
	_fin_r.rotation.z = lerpf(_fin_r.rotation.z, -0.48 + rise, w)
	_frill_l.rotation.y = lerpf(_frill_l.rotation.y, 0.52 * rise, w)
	_frill_r.rotation.y = lerpf(_frill_r.rotation.y, -0.52 * rise, w)


func _death_extra(d: float) -> void:
	# Keep the frozen silhouette upright until gravity takes it all at once.
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var lift := smoothstep(0.12, 0.42, d)
	var fall := pow(clampf((d - 0.47) / 0.26, 0.0, 1.0), 2.0)
	var slide := ease01((d - 0.73) / 0.24)
	var rebound := sin(PI * clampf((d - 0.73) / 0.13, 0.0, 1.0))
	_tow.rotation = Vector3.ZERO
	var last_rest := Transform3D.IDENTITY
	var start := time - d * DEATH_TIME
	var stop := minf(time, start + 0.42 * DEATH_TIME)
	_core.position = Vector3(0.075 * sin(stop * 1.52) * (1.0 - slide), lerpf(HOVER + 0.055 * sin(stop * 1.38), 0.25, fall) + 0.07 * rebound, 0.26 + 0.16 * slide)
	_core.rotation = Vector3.ZERO
	_spin.rotation = Vector3(-0.53 * lift + 0.66 * fall, 0.13 * sin(stop) * (1.0 - slide), -1.12 * slide * death_side)
	_jaw.rotation.x = 0.15 + 0.37 * lift - 0.42 * fall
	_beard.rotation = Vector3(-0.14 * sin(stop * 1.8) * (1.0 - slide) + 0.72 * fall, 0, 0)
	_fin_l.rotation = Vector3(0, 0, 0.32 * sin(stop * 1.52) * (1.0 - slide) + 0.4 * fall)
	_fin_r.rotation = -_fin_l.rotation
	_frill_l.rotation.y = 0.15 * sin(stop) * (1.0 - slide) + 0.34 * fall
	_frill_r.rotation.y = -_frill_l.rotation.y
	_whisker_l.rotation = Vector3(0.17 * sin(stop) * (1.0 - slide), 0.2, 0.35 * lift)
	_whisker_r.rotation = Vector3(0.17 * cos(stop) * (1.0 - slide), -0.2, -0.35 * lift)
	_tail.rotation = Vector3(-0.08 * (1.0 - fall), 0, 0)
	var previous := Vector3.ZERO
	for i in _tail_bits.size():
		var seg: Node3D = _tail_bits[i]
		var lock_at := start + (8 - i) * 0.045 * DEATH_TIME
		var heading := _heading(i, minf(time, lock_at), 0.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		# Set the landed joints in the tail's space. A rolled joint must
		# not send all the pieces behind it through the floor.
		var rest := Transform3D(Basis.from_euler(Vector3(0, side * 0.38, side * 0.94)),
				Vector3(side * 0.12, -0.09 - 0.014 * i, -0.09 - 0.235 * i))
		var local := last_rest.affine_inverse() * rest
		seg.transform = seg.transform.interpolate_with(local, slide)
		last_rest = rest
		previous = heading
	for i in _shards.size():
		var side := 1.0 if i == 1 else -1.0
		var sh := _shards[i]
		sh.position = Vector3(side * (0.52 + 0.26 * slide), -0.04 - 0.13 * fall + 0.13 * rebound, 0.12 + side * 0.21 * slide)
		sh.rotation = Vector3(0, side * slide, 1.35 * slide)
