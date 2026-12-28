extends "res://entities/models/bloom.gd"
## Venus Trap, a skin for Bloom: pivots and idle moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The two big lobes behind her shoulders, hinged up her back. rotation.y shuts
## one over her like a hand (left: negative to -1.9, right: positive).
var _lobe_l: Node3D
var _lobe_r: Node3D
var _bud_l: Node3D  ## Small trap on a stalk, left shoulder. Turns to look at things.
var _bud_r: Node3D
var _jaw_l: Node3D  ## Its upper half: rotation.x 0.8 snaps it shut, negative opens it wider.
var _jaw_r: Node3D
var _pitchers: Array[Node3D] = []  ## Pitcher plants on the belt: far right, right, left, far left.


func _build() -> void:
	super()
	_lobe_l = pivot(Vector3(0.05, 0.86, -0.33), torso)
	_lobe_r = pivot(Vector3(-0.05, 0.86, -0.33), torso)
	_bud_l = pivot(Vector3(0.25, 0.7, -0.08), torso)
	_bud_r = pivot(Vector3(-0.25, 0.7, -0.08), torso)
	_jaw_l = pivot(Vector3(0.13, 0.225, 0.125), _bud_l)
	_jaw_r = pivot(Vector3(-0.13, 0.225, 0.125), _bud_r)
	for at: Vector3 in [Vector3(-0.3, 0.2, 0.06), Vector3(-0.13, 0.2, 0.215), Vector3(0.13, 0.2, 0.215), Vector3(0.3, 0.2, 0.06)]:
		_pitchers.append(pivot(at, hips))
	acts_recall = true
	foot_lift = 0.085


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
	super(delta)
	var breath := sin(time * 1.1)
	var snap := maxf(attack_kick, cast_env() if cast_pulse > 0.0 else 0.0)
	var shut := 0.14 + 0.05 * breath + 0.55 * snap + 0.18 * move_blend
	_lobe_l.rotation = Vector3(0.03 * breath, -shut, 0.0)
	_lobe_r.rotation = Vector3(0.03 * breath, shut, 0.0)
	# The small traps look about and bite at passing flies.
	var bite := pow(maxf(sin(time * 0.9), 0.0), 24.0)
	_bud_l.rotation = Vector3(0.06 * sin(time * 0.8), 0.3 * sin(time * 0.53), 0.05 * sin(time * 1.3))
	_bud_r.rotation = Vector3(0.06 * sin(time * 0.9 + 2.0), 0.3 * sin(time * 0.47 + 1.0), 0.05 * sin(time * 1.2))
	_jaw_l.rotation.x = 0.85 * maxf(bite, snap)
	_jaw_r.rotation.x = 0.85 * maxf(pow(maxf(sin(time * 0.9 + 2.3), 0.0), 24.0), snap)
	for i in _pitchers.size():
		_pitchers[i].rotation = Vector3(-0.35 * move_blend + 0.06 * sin(time * 1.5 + i), 0.0, 0.07 * sin(time * 1.25 + i * 1.7) + 0.1 * move_blend * sin(time * 7.0 + i))
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var action := maxf(snap, windup_blend)
	var free_w := (1.0 - _stun_blend) * (1.0 - ease01(action / 0.26))
	var tend := free_w * (1.0 - run)
	var ft := flourish_t()
	var show := ease01(flourish() * 1.8)
	var catch := ease01((ft - 0.24) / 0.055) * (1.0 - ease01((ft - 0.57) / 0.12))
	var chew := pow(sin(PI * 2.0 * ease01((ft - 0.31) / 0.27)), 2.0)
	var pat := sin(PI * ease01((ft - 0.59) / 0.35))
	var cock := sin(PI * ease01((ft - 0.48) / 0.49))
	var sway := gait_wave(-1.2)
	hips.position.x += 0.037 * sway * free_w
	torso.rotation.y += (0.16 * breath * tend - 0.18 * step * free_w)
	head.rotation = head.rotation.lerp(Vector3(0.1 - 0.28 * show, 0.56 + 0.22 * breath, -0.13 - 0.12 * cock), tend)
	_arm(arm_l, Vector3(-1.69 + 0.24 * breath + 0.37 * show - 1.13 * pat, 0.19, 0.42 + 0.21 * show - 0.45 * pat), tend)
	_arm(arm_r, Vector3(-0.59 + 0.12 * breath, -0.31, -0.37), tend)
	# Separate stems scan opposite verges and lag the footfalls.
	_lobe_l.rotation += Vector3(0.12 * sway, -0.17 * show, 0.08 * sway - 0.13 * catch)
	_lobe_r.rotation += Vector3(-0.12 * sway, 0.09 * breath, -0.1 * sway)
	_bud_l.rotation = Vector3(0.32 + 0.21 * breath + 0.34 * catch - 0.32 * cock + 0.17 * sway,
			-0.33 * tend + 0.55 * run * sin(time * 2.1), -0.42 * tend + 0.24 * pat - 0.12 * sway)
	_bud_r.rotation = Vector3(0.09 + 0.19 * sin(time * 1.8) - 0.17 * sway,
			-0.44 + 0.52 * sin(time * 1.22), 0.13 + 0.16 * sway)
	_jaw_l.rotation.x = lerpf(0.18 + 0.36 * sin(time * 1.65), -0.35 + 1.15 * catch - 0.37 * chew + 0.64 * cock, show)
	_jaw_l.rotation.x = lerpf(_jaw_l.rotation.x, 0.8, action)
	_jaw_r.rotation.x = lerpf(0.19 + 0.5 * sin(time * 1.32 + 1.1), 0.8, action)
	var fly := _spores[2]
	var mouth := hips.transform * torso.transform * _bud_l.transform * Vector3(0.13, 0.225, 0.24)
	var approach := ease01(ft / 0.27)
	fly.position = fly.position.lerp(mouth + Vector3(0.48, 0.23, 0.21) * (1.0 - approach), show)
	fly.scale *= 1.0 - show * (0.42 + 0.57 * ease01((ft - 0.23) / 0.07))


func _recall_pose(w: float) -> void:
	var trap: Node3D = props["trap"]
	var left: Node3D = props["trap/half_l"]
	var right: Node3D = props["trap/half_r"]
	trap.visible = w > 0.0
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	for sp in _spores:
		sp.visible = true
	if w <= 0.0:
		trap.transform = Transform3D.IDENTITY
		left.rotation.z = 0.0
		right.rotation.z = 0.0
		return
	var t := recall_t
	var water := sin(PI * ease01(t / 1.19))
	var grow := ease01((t - 0.52) / 1.37)
	var sit := ease01((t - 1.38) / 0.84)
	var pat := sin(PI * 2.0 * ease01((t - 2.19) / 1.29))
	var shut := ease01((2.29 - recall_left) / 0.69)
	var bite := sin(PI * ease01((1.57 - recall_left) / 0.56))
	var lift := ease01((1.01 - recall_left) / 1.01)
	var gape := 1.01 * (1.0 - shut) + 0.21 * bite
	trap.visible = grow > 0.0
	trap.position.y = w * (0.94 * lift - 0.055 * bite)
	trap.scale = Vector3.ONE * maxf(0.001, grow * w * (1.0 + 0.07 * sin(PI * grow)))
	trap.rotation.z = w * (0.065 * bite + 0.09 * sin(PI * lift))
	left.rotation.z = -gape * w
	right.rotation.z = gape * w
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.43 * sit - 0.09 * shut, -0.09 * sit), w)
	hips.scale = Vector3.ONE * (1.0 - w * (0.19 * sit + 0.75 * shut))
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.32 * sit, 0, 0.13 * sit), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.48 * sit, 0, -0.14 * sit), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.52 * water - 0.18 * sit + 0.21 * shut, -0.32 * water, -0.09 * pat), w)
	head.rotation = head.rotation.lerp(Vector3(0.23 + 0.27 * water - 0.39 * sit, 0.43 * sit, 0.12 * pat), w)
	_arm(arm_r, Vector3(-0.49 - 1.01 * water, -0.22 * water, -0.27 - 0.65 * sit), w)
	_arm(arm_l, Vector3(-0.44 - 0.31 * sit, 0.25, 0.31 + 0.84 * sit + 0.29 * pat), w)
	_lobe_l.rotation.y = lerpf(_lobe_l.rotation.y, -0.55 * sit, w)
	_lobe_r.rotation.y = lerpf(_lobe_r.rotation.y, 0.55 * sit, w)
	var palm := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	for i in _spores.size():
		var drop := ease01((t - 0.33 - 0.12 * i) / 0.54)
		var spot := Vector3(0.18 * (i - 1), 0.09, 0.48)
		var stream := (palm.origin + Vector3(0, -0.1, 0)).lerp(spot, drop)
		_spores[i].position = _spores[i].position.lerp(stream, w)
		_spores[i].scale *= 1.0 - w * (0.24 + 0.75 * drop)
		_spores[i].visible = drop * w < 0.99
	hips.visible = shut * w < 0.81
	if fx != null:
		fx.visible = hips.visible


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	super(d)
	var wilt_l := ease01((d - 0.04) / 0.36)
	var wilt_r := ease01((d - 0.17) / 0.37)
	var sink := ease01((d - 0.21) / 0.45)
	var bow := ease01((d - 0.3) / 0.38)
	hips.position = Vector3(0, hip_height - 0.71 * sink, -0.15 * sink)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * (1.0 - 0.46 * sink)
	torso.rotation = Vector3(1.37 * bow, 0.16 * bow, 0.12 * bow)
	head.rotation = Vector3(0.71 * bow, 0, 0)
	arm_l.rotation = Vector3(-0.61 - 0.77 * bow, 0, 0.54)
	arm_r.rotation = Vector3(-0.57 - 0.82 * bow, 0, -0.61)
	leg_l.rotation = Vector3(-1.34 * sink, 0, 0.32 * sink)
	leg_r.rotation = Vector3(-1.32 * sink, 0, -0.31 * sink)
	_lobe_l.rotation = Vector3(-0.19 * bow, -0.16, -1.22 * wilt_l)
	_lobe_r.rotation = Vector3(-0.22 * bow, 0.16, 1.16 * wilt_r)
	_bud_l.rotation = Vector3(1.12 * wilt_l, 0, -0.91 * wilt_l)
	_bud_r.rotation = Vector3(1.08 * wilt_r, 0, 0.88 * wilt_r)
	_jaw_l.rotation.x = 0.75 * wilt_l
	_jaw_r.rotation.x = 0.75 * wilt_r
	for i in _pitchers.size():
		var wilt := ease01((d - 0.08 * i) / 0.36)
		_pitchers[i].rotation = Vector3(-0.55 * wilt, 0, (i - 1.5) * 0.71 * wilt)
	var shoot: Node3D = props["shoot"]
	var sprout := ease01((d - 0.61) / 0.27)
	var open := ease01((d - 0.82) / 0.16)
	shoot.visible = sprout > 0.0
	shoot.position = Vector3(0, 0.24 * sprout, 0.21)
	shoot.scale = Vector3.ONE * (0.001 + 1.42 * sprout + 0.13 * sin(PI * sprout))
	shoot.rotation.z = 0.23 * sin(TAU * sprout)
	props["shoot/l"].rotation.z = -0.97 * open
	props["shoot/r"].rotation.z = 0.97 * open


func on_revive() -> void:
	super()
	props["shoot"].visible = false
	props["shoot"].transform = Transform3D.IDENTITY
	props["shoot/l"].rotation.z = 0.0
	props["shoot/r"].rotation.z = 0.0
	_recall_pose(0.0)
