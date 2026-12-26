extends "res://entities/models/geyser.gd"
## Hot Spring Monkey, a skin for Geyser: a snow monkey in a tub that walks.
## _tag carries the bath house's sign. The vents are gone, and steam comes off
## the water (visuals/skins). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins).

var _monkey: Node3D  ## Everything of him above the water: he can sink on Y.
var _face: Node3D  ## His head, on the neck.
var _towel: Node3D  ## The folded towel on his head.
var _paw_l: Node3D  ## His arms from the shoulder, hands hooked over the rim.
var _paw_r: Node3D
var _fruit: Array[Node3D] = []  ## Three yuzu bobbing on the water.
var _tray: Node3D  ## A tea tray, floating in front of him.
var _ladle: Node3D  ## A bucket ladle on the water behind him, its handle on the rim.


func _build() -> void:
	super()
	_monkey = pivot(Vector3(0, 0.42, -0.07), _body)
	_face = pivot(Vector3(0, 0.51, 0.03), _monkey)
	_towel = pivot(Vector3(0, 0.215, -0.02), _face)
	_paw_l = pivot(Vector3(0.21, 0.27, 0.01), _monkey)
	_paw_r = pivot(Vector3(-0.21, 0.27, 0.01), _monkey)
	for at in [Vector3(0.24, 0.44, 0.4), Vector3(-0.44, 0.44, -0.1), Vector3(0.38, 0.44, -0.27)]:
		_fruit.append(pivot(at, _body))
	_tray = pivot(Vector3(-0.09, 0.435, 0.45), _body)
	_ladle = pivot(Vector3(-0.17, 0.45, -0.47), _body)
	acts_recall = true
	stride = 0.54
	step_scale = 1.27
	motion_style({
		"breath_rate": 1.4, "breath": 0.2, "sway_rate": 0.68, "sway": 0.2,
		"fidget": "tilt", "fidget_every": 7.4, "fidget_len": 1.9,
		"bounce": 0.65, "hip_roll": 0.75, "swagger": 1.5, "nod": 0.36,
		"atk_lean": 0.9, "atk_follow": 3.2, "cast_snap": 2.3,
		"cast_accent": "brace", "cast_amp": 0.7,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var still := idle_weight() if not dying else 0.0
	var rock := sin(time * 1.45) * still
	var check := flourish() * still
	var peek := check * (1.0 - ease01((flourish_t() - 0.45) / 0.2))
	var dip := check - peek
	var trot := gait_wave()
	var lag := gait_wave(-1.1)
	var bank := 0.09 * rock + 0.18 * lag
	_body.rotation.z += 0.052 * trot
	_body.position.y += 0.026 * absf(trot)
	_monkey.position = Vector3(0, 0.42 - 0.124 * still + 0.027 * rock + 0.105 * peek - 0.072 * dip, -0.07)
	_monkey.rotation = Vector3(0.14 * move_blend - 0.08 * still, 0, bank)
	_monkey.scale = Vector3.ONE
	_face.rotation = Vector3(0.13 * still + 0.11 * rock - 0.27 * peek, 0.72 * peek - 0.14 * lag, -0.45 * bank - 0.19 * peek)
	_towel.position = Vector3(0, 0.215, -0.02)
	_towel.rotation = Vector3(-0.4 * _face.rotation.x, 0, -0.42 * bank)
	_towel.scale = Vector3.ONE
	# Counter the shoulder drop so the fingers keep their purchase on the rim.
	var grip := 0.29 * still - 0.065 * rock - 0.25 * peek + 0.16 * dip
	_paw_l.transform = Transform3D(Basis.from_euler(Vector3(-grip, 0, -1.75 * bank)), Vector3(0.21, 0.27, 0.01))
	_paw_r.transform = Transform3D(Basis.from_euler(Vector3(-grip, 0, -1.75 * bank)), Vector3(-0.21, 0.27, 0.01))
	var wash := 0.05 * lag + 0.023 * rock
	var bump := pow(maxf(0.0, sin(time * 1.45 - 0.41)), 4.0) * still
	_fruit[0].position = Vector3(0.24 + wash, 0.44 + 0.013 * rock, 0.4 - 0.045 * rock)
	_fruit[1].position = Vector3(-0.44 + 0.092 * bump, 0.44 + 0.025 * bump, -0.1 + wash)
	_fruit[2].position = Vector3(0.38 + wash, 0.44 - 0.015 * rock, -0.27 + 0.03 * lag)
	for i in 3:
		_fruit[i].rotation = Vector3(0.13 * rock, time * 0.27 if not dying else 0.0, 0.3 * lag + i * 0.1 * bump)
	_tray.position = Vector3(-0.09 + wash, 0.435 - 0.012 * lag, 0.45)
	_tray.rotation = Vector3(0.05 * rock, 0.26 * lag, -0.14 * trot)
	_ladle.rotation = Vector3(0.1 * lag, 0.19 * rock + 0.22 * lag, -0.08 * rock)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var bubble: Node3D = props["bubble"]
	bubble.visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var stretch := ease01(t / 0.71) - ease01((t - 1.12) / 0.81)
	var nose := ease01((t - 1.32) / 0.95)
	var under := ease01((t - 2.49) / 0.83)
	var lift := ease01((1.5 - left) / 1.5)
	var reach := ease01((1.49 - left) / 0.36)
	var tug := ease01((0.86 - left) / 0.52)
	var bob := sin(t * 4.2)
	_body.position.y += w * (0.95 * lift - 0.065 * sin(lift * TAU))
	_body.rotation.z += w * 0.09 * sin(lift * TAU)
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		_legs[i].rotation.z -= side * (0.81 + 0.14 * sin(t * 6.3 + i)) * lift * w
		_shins[i].rotation.z += side * 0.53 * lift * w
	_monkey.position.y = lerpf(_monkey.position.y, 0.36 + 0.125 * stretch - 0.33 * nose + 0.30 * under, w)
	_monkey.rotation = _monkey.rotation.lerp(Vector3(-0.22 * stretch, 0, 0), w)
	_face.rotation = _face.rotation.lerp(Vector3(-0.53 * stretch - 0.2 * nose, 0, 0), w)
	_paw_l.rotation = _paw_l.rotation.lerp(Vector3(-1.42 * stretch, 0, 0.97 * stretch), w)
	_paw_r.rotation = _paw_r.rotation.lerp(Vector3(-1.42 * stretch, 0, -0.97 * stretch), w)
	_monkey.scale = Vector3.ONE * (1.0 - (0.13 * nose + 0.85 * under) * w)
	var neck := _monkey.transform * _face.transform
	var towel := neck * _towel.transform
	var float_at := Vector3(0.17 * sin(t * 1.8), 0.458 + 0.014 * bob, 0.13)
	float_at = float_at.lerp(Vector3(0.12, 0.46 - 0.17 * tug, 0.13), reach)
	towel.origin = towel.origin.lerp(float_at, under * w)
	towel.basis = towel.basis.orthonormalized().slerp(Basis(Vector3.UP, 1.6 * sin(t * 1.22)), under * w)
	towel.basis = towel.basis.scaled(Vector3.ONE * (1.0 - 0.99 * tug * w))

	_towel.transform = (_monkey.transform * _face.transform).affine_inverse() * towel
	if reach > 0.0:
		var paw := _monkey.transform * _paw_l.transform
		var up := Basis(Vector3.RIGHT, -1.87).scaled(Vector3.ONE * 1.03)
		var palm := Vector3(0.12 + 0.15 * (1.0 - ease01((1.1 - left) / 0.24)), 0.31 + 0.31 * reach + 0.14 * sin(PI * clampf((1.27 - left) / 0.45, 0.0, 1.0)) - 0.39 * tug, 0.18)
		var grab := Transform3D(up, palm - up * Vector3(0.27, -0.162, 0.362))
		_paw_l.transform = _monkey.transform.affine_inverse() * paw.interpolate_with(grab, w * reach * (1.0 - tug))
	var swell := ease01((1.0 - left / 3.0) * 3.5)
	var pop := ease01((1.85 - left) / 0.15)
	bubble.visible = swell > 0.0 and pop < 1.0
	if bubble.visible:
		bubble.position = _body.transform * Vector3(-0.09 + 0.043 * bob, 0.42 + 0.68 * swell + 0.15 * pop, -0.03)
		bubble.scale = Vector3(1.0 + 0.48 * pop, 1.0 - 0.78 * pop, 1.0 + 0.48 * pop) * maxf(0.001, w * swell * 1.57)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var trip := sin(PI * clampf(d / 0.26, 0.0, 1.0))
	var tip := ease01((d - 0.07) / 0.32)
	var bounce := sin(PI * clampf((d - 0.39) / 0.13, 0.0, 1.0))
	var out := ease01((d - 0.13) / 0.33)
	var sit := ease01((d - 0.39) / 0.15)
	var hug := ease01((d - 0.42) / 0.13)
	var cold := sin(d * 117.0) * hug * (1.0 - ease01((d - 0.71) / 0.08))
	var glare := ease01((d - 0.59) / 0.12)
	var stiff := ease01((d - 0.76) / 0.19)
	_body.position = Vector3(0.52 * tip, HIP + 0.18 * tip + 0.08 * bounce - 0.09 * trip, -0.14 * tip)
	_body.rotation = Vector3(0.24 * trip, -0.29 * tip, 1.56 * tip - 0.14 * bounce)
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		_legs[i].rotation.z = (0.64 * tip - trip * 0.28) * side
		_shins[i].rotation.z = -1.1 * tip * side
	# The tub stops first. Carry the seated figure over its lip in model space.
	var tumble := _body.transform * _monkey.transform
	var arc := sin(out * PI)
	var roll := TAU * out + 0.74 * (out - sit) + 0.074 * cold + 1.56 * stiff
	var at := Vector3(-0.61 - 0.13 * out + 0.027 * cold, 0.25 + 0.08 * (1.0 - sit) + 0.68 * arc + 0.04 * stiff, 0.33)
	var spilled := Transform3D(Basis.from_euler(Vector3(0.28 * (out - sit), 0.36 * glare, roll + (1.0 - out) * _body.rotation.z)), tumble.origin.lerp(at, out) + Vector3(-0.32, 0.12, 0.18) * arc)
	_monkey.transform = _body.transform.affine_inverse() * spilled
	_face.rotation = Vector3(0.25 * hug - 0.47 * glare, -0.72 * glare, 0.07 * cold)
	_paw_l.rotation = Vector3(-0.64 * arc - 0.48 * hug, -1.64 * hug, 0.67 * arc - 0.18 * hug)
	_paw_r.rotation = Vector3(-0.64 * arc - 0.21 * hug, 1.69 * hug, -0.67 * arc + 0.18 * hug)
	_towel.rotation.z = 0.31 * arc + 0.1 * cold
	_tray.rotation.z = -0.26 * tip
	_ladle.rotation.y = 0.58 * tip
	for i in 3:
		var fruit := _fruit[i]
		var p := _body.transform * fruit.position
		var drop := ease01((d - 0.18 - i * 0.04) / 0.39)
		p = p.lerp(Vector3(-0.31 + 0.38 * i, 0.068, 0.79 + 0.095 * sin(i * 5.0)), drop)
		p.y += 0.21 * sin(drop * PI)
		fruit.position = _body.transform.affine_inverse() * p
		fruit.rotation.x = drop * 5.1
	_frost.visible = false


func on_revive() -> void:
	super()
	props["bubble"].visible = false
