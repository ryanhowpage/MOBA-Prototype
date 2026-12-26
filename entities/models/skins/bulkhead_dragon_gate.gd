extends "res://entities/models/bulkhead.gd"
## Dragon Gate (Flagship), a skin for Bulkhead: pivots of its own. The mesh
## hangs on them (tools/voyager_meshes/skins/bulkhead_dragon_gate.py).
## Every form has something on all of them, except where it says so.

## How far the leaves stand open at rest: shut, a crack, wide open.
const OPEN := [0.0, 0.0, 0.34, 1.35]

## The two temple doors on the front, hinged on the outer edge: rotation.y
## swings one open (left leaf: positive, right leaf: negative). 0 is shut.
var _leaf_l: Node3D
var _leaf_r: Node3D
## The dragon on each leaf, looking out along the leaf's face (+Z). Form 1: a
## flat bronze knocker, asleep. rotation.x tips the head down.
var _dragon_l: Node3D
var _dragon_r: Node3D
## Its lower jaw: rotation.x opens it (forms 2 and 3; in form 1 the knocker's ring).
var _jaw_l: Node3D
var _jaw_r: Node3D
var _bar: Node3D  ## The wooden bar across both leaves (form 1 only; empty later).
## The lanterns under the corners of the roof, team lit, and the tassel under each.
var _lantern_l: Node3D
var _lantern_r: Node3D
var _tassel_l: Node3D
var _tassel_r: Node3D
var _clouds: Node3D  ## Golden clouds and the sun disc behind the roof (form 3 only).


func _build() -> void:
	super()
	_leaf_l = pivot(Vector3(0.352, 0, 0.035), _slats)
	_leaf_r = pivot(Vector3(-0.352, 0, 0.035), _slats)
	_dragon_l = pivot(Vector3(-0.176, 0.33, 0.03), _leaf_l)
	_dragon_r = pivot(Vector3(0.176, 0.33, 0.03), _leaf_r)
	_jaw_l = pivot(Vector3(0, -0.035, 0.03), _dragon_l)
	_jaw_r = pivot(Vector3(0, -0.035, 0.03), _dragon_r)
	_bar = pivot(Vector3(0, 0.10, 0.09), _slats)
	_lantern_l = pivot(Vector3(0.56, 1.50, 0.30), _frame)
	_lantern_r = pivot(Vector3(-0.56, 1.50, 0.30), _frame)
	_tassel_l = pivot(Vector3(0, -0.22, 0), _lantern_l)
	_tassel_r = pivot(Vector3(0, -0.22, 0), _lantern_r)
	_clouds = pivot(Vector3(0, 1.45, -0.30), _frame)
	acts_recall = true
	stride = 0.49
	step_scale = 1.43


func _clear_gate() -> void:
	_frame.position.x = 0.0
	_clouds.scale = Vector3.ONE
	_frame.scale = Vector3.ONE
	_leaf_l.position = Vector3(0.352, 0, 0.035)
	_leaf_r.position = Vector3(-0.352, 0, 0.035)
	_bar.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.09))
	for i in 2:
		_legs[i].position.x = -0.28 if i == 0 else 0.28
		_legs[i].scale = Vector3.ONE
		_arms[i].scale = Vector3.ONE
	var gate: Node3D = props["gate"]
	var bar: Node3D = props["gate/bar"]
	gate.visible = false
	gate.transform = Transform3D.IDENTITY
	props["gate/leaf_l"].rotation = Vector3.ZERO
	props["gate/leaf_r"].rotation = Vector3.ZERO
	bar.position.y = 0.62
	bar.scale = Vector3.ONE
	bar.visible = true


func _pose(delta: float) -> void:
	if time > 0.0:
		_clear_gate()
	super(delta)
	if time <= 0.0:
		return
	var open: float = OPEN[clampi(form, 1, 3)]
	var bite := maxf(cast_env(), attack_kick)
	var free := 1.0 - ease01(3.0 * maxf(bite, windup_blend))
	var walk := minf(stride_scale, 1.0)
	var rock := gait_wave(-0.36)
	var late := gait_wave(-1.04)
	var breath := sin(time * 1.22)
	var ft := motion.fidget_t(time)
	var listen := minf(1.0, flourish() * 3.0)
	var knock := sin(PI * smoothstep(0.11, 0.27, ft)) + 0.81 * sin(PI * smoothstep(0.29, 0.43, ft))
	knock *= listen
	var down := smoothstep(0.31, 0.54, ft) * listen
	var glare := smoothstep(-0.24, 0.66, sin(time * 1.43 - 0.33)) * (1.0 - down)
	_frame.position.x = 0.087 * rock * free
	_frame.rotation.z += (0.137 * rock + 0.028 * breath) * free
	_frame.rotation.x += (-0.061 + 0.16 * down - 0.083 * knock) * free
	_slats.position.z += 0.08 * knock
	_bar.position.y += 0.044 * knock
	for i in 2:
		var q := -1.0 if i == 0 else 1.0
		var door := _leaf_l if i == 1 else _leaf_r
		var dragon := _dragon_l if i == 1 else _dragon_r
		var jaw := _jaw_l if i == 1 else _jaw_r
		var lantern := _lantern_l if i == 1 else _lantern_r
		var tassel := _tassel_l if i == 1 else _tassel_r
		var jiggle := 0.13 * gait_wave(-0.51 - 0.36 * i) + 0.059 * sin(time * 1.6 + q)
		var hinge := open + 0.2 * knock + 0.13 * bite + jiggle
		if form == 1:
			hinge = 0.085 * knock + 0.044 * absf(rock)
		elif form == 3:
			hinge -= 0.52 * glare
		door.rotation = Vector3(0, q * hinge, 0)
		var glance := q * lerpf(0.52, -0.96, glare) + 0.18 * sin(time * 2.19 + q)
		var pitch := 0.13 * sin(time * 1.72 + q) + 0.22 * late + 0.65 * down
		dragon.rotation = Vector3(pitch, glance - 0.47 * q * hinge, -0.12 * q * glare) if form > 1 else Vector3(0.23 * down, 0, 0)
		jaw.rotation.x = 0.12 + 0.075 * breath + 0.42 * bite + 0.22 * knock if form > 1 else -0.37 * knock + 0.23 * late
		_arms[i].rotation.y += q * (0.32 + 0.11 * breath + 0.19 * down) * free
		_arms[i].rotation.x += free * (0.17 + 0.21 * q * rock)
		lantern.rotation = Vector3(-0.31 * walk, 0, 0.19 * late + 0.11 * breath + 0.24 * q * knock)
		tassel.rotation.z = 0.32 * gait_wave(-1.54) + 0.11 * sin(time * 1.22 - 0.73)
	_clouds.position.y = 1.45 + 0.049 * sin(time * 1.26)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var brace := smoothstep(0.0, 0.69, t)
	var build := smoothstep(0.24, 1.26, t)
	var seal := smoothstep(3.29, 3.77, t)
	var drop := smoothstep(3.77, 4.21, t)
	var bounce := sin(PI * smoothstep(4.17, 4.4, t))
	var rise := smoothstep(1.5, 0.0, left)
	var vanish := smoothstep(0.83, 0.015, left)
	var gate: Node3D = props["gate"]
	var bar: Node3D = props["gate/bar"]
	gate.visible = build * w > 0.001
	gate.position = Vector3(0, 1.76 * rise * rise, -0.17)
	gate.scale = Vector3(1.18, 1.34 * build, 1.11) * maxf(0.001, (1.0 - 0.999 * vanish) * build * w)
	bar.visible = t > 3.46
	bar.scale = Vector3.ONE * maxf(0.001, smoothstep(3.46, 3.78, t))
	bar.position.y = 1.46 - 0.84 * drop + 0.071 * bounce
	var body := 1.0 - 0.999 * seal * w
	_frame.position = _frame.position.lerp(Vector3(0, 0.46 * body, -0.07), w)
	_frame.rotation = _frame.rotation.lerp(Vector3.ZERO, w)
	_frame.scale = Vector3.ONE * body
	for i in 2:
		var q := -1.0 if i == 0 else 1.0
		var door := _leaf_l if i == 1 else _leaf_r
		var dragon := _dragon_l if i == 1 else _dragon_r
		var jaw := _jaw_l if i == 1 else _jaw_r
		var panel: Node3D = props["gate/leaf_l"] if i == 1 else props["gate/leaf_r"]
		var start := 2.35 if i == 1 else 3.02
		var pull := smoothstep(start, start + 0.72, t)
		var nod := sin(PI * smoothstep(start - 1.15, start - 0.41, t))
		var stop := sin(PI * smoothstep(start + 0.69, start + 0.86, t))
		panel.rotation.y = q * (1.71 * (1.0 - pull) + 0.041 * stop)
		door.rotation.y = lerpf(door.rotation.y, q * 0.14, brace * w)
		dragon.rotation = dragon.rotation.lerp(Vector3(0.61 * nod, -q * 0.81, 0), brace * w)
		jaw.rotation.x = lerpf(jaw.rotation.x, 0.34 * nod, w)
		_legs[i].position = _legs[i].position.lerp(Vector3(q * (0.28 + 0.13 * brace), 0.45, 0) * body, w)
		_legs[i].rotation = _legs[i].rotation.lerp(Vector3(0, 0, 0.32 * q * brace), w)
		_legs[i].scale = Vector3.ONE * body
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(0.12, q * (1.06 * brace - 1.61 * pull), 0), w)
		_arms[i].scale.z = 1.0 + 0.46 * sin(PI * pull) * w


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	var snap := smoothstep(0.0, 0.16, d)
	var knee := smoothstep(0.31, 0.59, d)
	var fall := smoothstep(0.51, 0.81, d)
	var thud := sin(PI * smoothstep(0.76, 0.91, d))
	_frame.position = Vector3(0, 0.5 - 0.32 * knee + 0.09 * fall - 0.031 * thud, -0.51 * fall)
	_frame.rotation = Vector3(1.53 * fall - 0.08 * thud, 0, 0)
	_slats.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.28, 0.205))
	var mount := _frame.transform * _slats.transform
	_bar.position = Vector3(0, 0.1 + 0.18 * snap, 0.09 + 0.12 * snap)
	_bar.rotation.z = 0.53 * snap
	_bar.scale = Vector3.ONE * (1.0 - 0.999 * smoothstep(0.13, 0.34, d))
	_clouds.position.y = 1.45 - 0.23 * fall
	_clouds.scale = Vector3.ONE * (1.0 - 0.999 * fall)
	_lantern_l.rotation = Vector3(-1.41 * fall, 0, 0.39 * thud)
	_lantern_r.rotation = Vector3(-1.41 * fall, 0, -0.39 * thud)
	_tassel_l.rotation.z = 0.0
	_tassel_r.rotation.z = 0.0
	for i in 2:
		var q := -1.0 if i == 0 else 1.0
		var door := _leaf_l if i == 1 else _leaf_r
		var dragon := _dragon_l if i == 1 else _dragon_r
		var jaw := _jaw_l if i == 1 else _jaw_r
		var off := 0.059 * i
		var swing := smoothstep(0.08 + off, 0.32 + off, d)
		var land := smoothstep(0.26 + off, 0.57 + off, d)
		var rattle := sin(PI * smoothstep(0.55 + off, 0.71 + off, d))
		var chin := smoothstep(0.63 + 0.12 * i, 0.86 + 0.12 * i, d)
		_legs[i].position = Vector3(q * 0.28, 0.5 - 0.33 * knee, -0.5 * fall)
		_legs[i].rotation = Vector3(1.25 * knee, 0, 0.14 * q * knee)
		_arms[i].rotation = Vector3(0.27 * knee + 1.27 * fall, 0.44 * q, 0)
		door.rotation = Vector3(0, q * lerpf(OPEN[clampi(form, 1, 3)], 1.86, swing), 0)
		# Hold each loose leaf in floor space as its parent frame topples.
		var flat := Transform3D(Basis(Vector3.RIGHT, -1.57 + 0.14 * rattle), Vector3(q * 1.03, 0.039 + 0.062 * rattle, 0.69))
		door.transform = (mount * door.transform).interpolate_with(flat, land)
		door.transform = mount.affine_inverse() * door.transform
		dragon.rotation = Vector3(0.09 * snap + 1.04 * chin - 0.37 * rattle, -q * 0.22, 0)
		jaw.rotation.x = (0.49 * snap + 0.22 * rattle) * (1.0 - chin)


func on_revive() -> void:
	super()
	_clear_gate()
