extends "res://entities/models/wingman.gd"
## Manta Ray (Deep Space), a skin for Wingman: the fighter is a living manta
## and the pilot kneels low on its back, holding two coral grips. The guns are
## spiral shells slung under the first joint of each wing.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Each
## wing is one soft skin over three joints, so turn them together:
##   _wing_l, _wing_r    the first joint, at the body: rotation.z lifts it (left: positive)
##   _ray_l2, _ray_r2    the second joint, a child of the first, the same way
##   _ray_l3, _ray_r3    the wing tip, a child of the second, the same way
##   _tail[0..3]         the tail, each a child of the one before: rotation.x lifts it (positive), rotation.y sways it
##   _horn_l, _horn_r    the head fins beside the mouth: rotation.x curls them down (positive), rotation.y in and out

const TAIL: Array[Vector3] = [Vector3(0, 0.01, -0.62), Vector3(0, 0.02, -0.86), Vector3(0, 0.035, -1.06), Vector3(0, 0.055, -1.25)]

var _ray_l2: Node3D
var _ray_r2: Node3D
var _ray_l3: Node3D
var _ray_r3: Node3D
var _tail: Array[Node3D] = []
var _horn_l: Node3D
var _horn_r: Node3D


func _build() -> void:
	super()
	_ray_l2 = pivot(Vector3(0.24, 0.03, 0.0), _wing_l)
	_ray_r2 = pivot(Vector3(-0.24, 0.03, 0.0), _wing_r)
	_ray_l3 = pivot(Vector3(0.28, 0.0, -0.08), _ray_l2)
	_ray_r3 = pivot(Vector3(-0.28, 0.0, -0.08), _ray_r2)
	for i in TAIL.size():
		_tail.append(pivot(TAIL[i] - (TAIL[i - 1] if i > 0 else Vector3.ZERO), _tail[i - 1] if i > 0 else _ship))
	_horn_l = pivot(Vector3(0.235, -0.02, 0.76), _ship)
	_horn_r = pivot(Vector3(-0.235, -0.02, 0.76), _ship)
	acts_recall = true


# Capture the moving joints once, so a hit can interrupt any part of a stroke.
var _last_wing := Vector3.ZERO
var _last_tail: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _last_fin := Vector3.ZERO


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	if dying:
		if death_t == 0.0:
			_last_wing = Vector3(_wing_l.rotation.z, _ray_l2.rotation.z, _ray_l3.rotation.z)
			_last_fin = _horn_l.rotation
			for i in _tail.size():
				_last_tail[i] = _tail[i].rotation
		return

	var run := clampf(move_blend, 0.0, 1.0)
	var rest := time * 1.65
	var beat := time * 2.65
	var bank := time * 1.48
	var pet := flourish()
	var quiet := 1.0 - maxf(maxf(windup_blend, attack_kick), maxf(cast_env(), _snap))
	quiet *= ease01(1.0 - (_blend_until - time) / 0.13)
	if stunned:
		quiet = 0.0
	# Steer from the tips. The centre of mass follows, then the nose.
	var roll := 0.32 * sin(bank) * run + 0.74 * pet + 0.065 * sin(rest * 0.5)
	var lift := lerpf(0.07 * sin(rest - 1.6), 0.115 * sin(beat - 1.65), run)
	var at := Vector3(-0.12 * sin(bank - 0.65) * run, HOVER + lift + 0.08 * pet, 0.09 * run)
	var facing := Vector3(0.07 * sin(rest) - 0.13 * pet + run * (0.085 + 0.09 * sin(beat)), -0.17 * sin(bank - 0.55) * run, roll)
	_ship.position = _ship.position.lerp(at, quiet)
	_ship.basis = _ship.basis.orthonormalized().slerp(Basis.from_euler(facing), quiet)
	_chest.rotation = _chest.rotation.lerp(Vector3(0.46 + 0.09 * run + 0.06 * sin(rest - 0.5) + 0.25 * pet, 0.18 * pet, -0.36 * roll), quiet)
	head.rotation = head.rotation.lerp(Vector3(-0.32 + 0.53 * pet, 0.24 * sin(time * 0.84) - 0.25 * run * sin(bank + 0.5), -0.2 * roll), quiet)
	_touch(pet * quiet, ease01((flourish_t() - 0.22) / 0.55), 0.0)

	var wave := Vector3(0.2 * sin(rest), 0.32 * sin(rest - 0.86), 0.46 * sin(rest - 1.72))
	var drive := Vector3(0.38 * _stroke(beat), 0.5 * _stroke(beat - 0.76), 0.64 * _stroke(beat - 1.52))
	var fold := cast_env() * sin(PI * cast_t())
	_wings(wave.lerp(drive, run) * (0.4 + 0.6 * quiet) + Vector3(0.02, 0.16, 0.34) * fold, 0.16 * run * sin(bank + 0.82) * quiet)
	_fins(Vector3(0.19 + 0.29 * sin(rest - 0.6) + 0.32 * fold, 0.16 * cos(rest) - 0.13 * run, 0))
	for i in _tail.size():
		var lag := 0.56 * i
		var pitch := lerpf(0.095 * sin(rest - lag), 0.034 * sin(beat - lag), run)
		var sway := lerpf(0.16 * sin(time * 1.22 - lag), -0.075 * sin(bank - lag), run)
		# Follow the loop in local space, without a jump at the Euler wrap.
		if cast_key == "R":
			pitch += 0.31 * fold
		else:
			sway -= 0.22 * _ship.basis.x.y * cast_env()
		_tail[i].rotation = Vector3(pitch, sway - 0.15 * pet, 0)


# Slow near the top to coast, then press down through the water.
func _stroke(t: float) -> float:
	return sin(t + 0.62 * cos(t))


func _wings(bend: Vector3, steer := 0.0) -> void:
	_wing_l.rotation.z = bend.x
	_wing_r.rotation.z = -bend.x
	_gun_l.rotation.z = -bend.x
	_gun_r.rotation.z = bend.x
	_ray_l2.rotation.z = bend.y + 0.5 * steer
	_ray_r2.rotation.z = -bend.y + 0.5 * steer
	_ray_l3.rotation.z = bend.z + steer
	_ray_r3.rotation.z = -bend.z + steer


func _fins(turn: Vector3) -> void:
	_horn_l.rotation = turn
	_horn_r.rotation = Vector3(turn.x, -turn.y, 0)


func _touch(amount: float, stroke: float, pat: float) -> void:
	_hands(0.0)
	if amount <= 0.0:
		return
	var grip := _throttle.transform * Vector3(0, 0.1, 0)
	var neck := Vector3(0.17, 0.215 - 0.044 * stroke + 0.115 * pat, 0.22 + 0.19 * stroke)
	var hand := grip.lerp(neck, amount) + Vector3(0.09, 0.065, 0) * sin(PI * amount)
	_grip(_upper_l, _fore_l, _palm_l, hand, _throttle.basis.y.slerp(Vector3.FORWARD, amount), Vector3(1, -0.35, -0.7))


func _recall_pose(w: float) -> void:
	if not props.has("surface"):
		return
	var sea: Node3D = props["surface"]
	var ripple: Node3D = props["surface/ripple"]
	sea.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		sea.scale = Vector3.ONE
		ripple.scale = Vector3.ONE
		return
	var t := recall_t
	var left := recall_left
	var opening := ease01(t / 0.77) * ease01(left / 0.42)
	var leap := ease01((1.35 - left) / 0.94)
	var gone := ease01((0.95 - left) / 0.53)
	var radius := maxf(0.001, w * opening * (0.66 + 0.36 * leap + 0.04 * sin(4.0 * t)))
	# Leave the diver in view from above until the surface widens for the leap.
	sea.position = Vector3(0, 2.07 + 0.035 * sin(t * 2.3), -0.45 * (1.0 - leap))
	sea.scale = Vector3(radius, 1, radius)
	ripple.rotation.y = t * 0.85 + leap * 1.6
	var swell := 1.0 + 0.06 * sin(t * 3.8)
	ripple.scale = Vector3(swell, 1, swell)

	# One circuit in either recall length. Roll in before turning the nose.
	var u := ease01(t / maxf(0.1, t + left - 1.65))
	var angle := TAU * u
	var arc := sin(PI * u)
	var rise := ease01((2.15 - left) / 1.32)
	var gather := sin(PI * ease01((1.8 - left) / 0.74))
	var at := Vector3(-0.31 * cos(angle) * arc, 0.9 + 0.085 * sin(t * 2.8) - 0.14 * gather, 0.34 * sin(angle))
	at.y += 1.21 * leap
	var turn := Vector3(0.09 * sin(t * 2.8) - 1.12 * rise, angle, -0.52 * sin(PI * sqrt(u)))
	_ship.position = _ship.position.lerp(at, w)
	_ship.basis = _ship.basis.orthonormalized().slerp(Basis.from_euler(turn), w)
	_ship.scale = Vector3.ONE * (1.0 - 0.999 * gone * w)
	if fx != null:
		fx.visible = gone * w < 0.95
	var pat := ease01((t - 0.75) / 0.48) * ease01((2.68 - t) / 0.52)
	_chest.rotation = _chest.rotation.lerp(Vector3(0.36 + 0.39 * pat + 0.34 * rise, 0.21 * pat, 0.14 * arc), w)
	head.rotation = head.rotation.lerp(Vector3(-0.68 + 0.91 * pat + 0.39 * rise, 0.51 * arc, 0), w)
	_touch(pat * w, 0.58, 0.5 + 0.5 * cos((t - 1.22) * TAU / 0.51))
	var bend := Vector3(_wing_l.rotation.z, _ray_l2.rotation.z, _ray_l3.rotation.z)
	var beat := t * 2.8
	var wave := Vector3(0.32 * sin(beat), 0.48 * sin(beat - 0.8), 0.64 * sin(beat - 1.6))
	var push := Vector3(0.47, 0.48, 0.38) * gather - Vector3(0.53, 0.51, 0.34) * leap
	_wings(bend.lerp(wave * (1.0 - rise) + push, w))
	for i in _tail.size():
		var trail := Vector3(0.09 * sin(beat - i * 0.64) + 0.2 * gather, -0.27 * arc, 0)
		_tail[i].rotation = _tail[i].rotation.lerp(trail, w)


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var level := ease01(d / 0.43)
	var drop := ease01((d - 0.09) / 0.7)
	var glide := ease01(d / 0.88)
	var reach := sin(PI * ease01(d / 0.39))
	var drift := sin(PI * glide)
	var land := ease01((d - 0.59) / 0.21)
	var slump := ease01((d - 0.13) / 0.48)
	var turn := Vector3(0.24 * drift - 0.12 * reach, 0.53 * glide * death_side, 0.29 * drift * death_side)
	_ship.basis = Basis.from_euler(turn) * _wreck_start.basis.orthonormalized().slerp(Basis.IDENTITY, level)
	_ship.position = _wreck_start.origin.lerp(Vector3(0, HOVER, 0), level)
	_ship.position += Vector3(0.31 * death_side * glide * glide, 0.06 * reach - 0.69 * drop, 0.57 * glide)
	_chest.rotation = _pilot_start.lerp(Vector3(1.29, 0.1 * death_side, 0), slump)
	head.rotation = _look_start.lerp(Vector3(0.12, 0.52 * death_side, 0), slump)
	_scarf_a.rotation = Vector3(-0.3, 0.12, 0) * slump
	_scarf_b.rotation = Vector3(-0.26, -0.12, 0) * slump
	_stick.rotation = Vector3(0.21 * slump, 0, 0)
	_throttle.rotation.x = -0.35
	_hands(0.0)
	_wing_l.rotation.x = 0.0
	_wing_r.rotation.x = 0.0
	var tips := sin(PI * ease01((d - 0.11) / 0.47))
	var bend := Vector3(0.31 * reach, 0.27 * tips, 0.42 * tips) + Vector3(0.03, -0.27, -0.22) * land
	_wings(_last_wing.lerp(bend, ease01(d / 0.21)))
	_fins(_last_fin.lerp(Vector3(0.54, -0.24, 0), drop))
	for i in _tail.size():
		var settle := ease01((d - 0.51 - 0.065 * i) / 0.29)
		var fall := Vector3(0.13 * drift - (0.37 if i == 0 else 0.015) * settle, -0.24 * death_side * glide, 0)
		_tail[i].rotation = _last_tail[i].lerp(fall, level)
