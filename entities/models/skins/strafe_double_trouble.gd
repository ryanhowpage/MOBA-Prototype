extends "res://entities/models/strafe.gd"
## Double Trouble (Flagship), a skin for Strafe: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## All forms: the hat. It lands on the last card when she dies.
var _coat_l: Node3D  ## All forms: the coat's skirts, left and right of the split at the back. Turn x to blow one back (positive swings it out).
var _coat_r: Node3D
var _coat_low_l: Node3D  ## All forms: the lower half of each skirt, a joint of its own (a child of the upper half; the same turns).
var _coat_low_r: Node3D
var _sack: Node3D  ## Form 1: the money sack over her shoulder.
var _fan: Node3D  ## Form 3: the wheel of six guns behind her. Turns on rotation.z.
var _guns: Array[Node3D] = []  ## Form 3: the six guns, in firing order round the wheel, muzzles out. Move one along its own -Y to kick it back.
var _cards: Node3D  ## Form 2 on: the five cards that hang over her left shoulder.

const WHEEL := 0.4


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.12, 0), head)
	_coat_l = pivot(Vector3(0.09, 0.16, -0.1), torso)
	_coat_r = pivot(Vector3(-0.09, 0.16, -0.1), torso)
	_coat_low_l = pivot(Vector3(0.1, -0.36, -0.06), _coat_l)
	_coat_low_r = pivot(Vector3(-0.1, -0.36, -0.06), _coat_r)
	_sack = pivot(Vector3(0.05, 0.5, -0.16), torso)
	_fan = pivot(Vector3(0, 0.56, -0.34), torso)
	for i in 6:
		var g := pivot(Vector3.ZERO, _fan)
		var a := TAU * (i + 0.5) / 6.0
		g.position = Vector3(sin(a), cos(a), 0) * WHEEL
		g.rotation.z = -a
		_guns.append(g)
	_cards = pivot(Vector3(0.3, 0.86, -0.1), torso)
	acts_recall = true
	stride = 0.53
	motion_style({
		"breath_rate": 2.1, "breath": 0.8, "sway_rate": 1.3, "sway": 0.72,
		"fidget": "glance", "fidget_every": 6.5, "fidget_len": 1.6,
		"bounce": 0.25, "hip_roll": 0.8, "swagger": 1.65, "nod": -0.1, "tilt": 0.1,
		"atk_lean": 0.15, "atk_twist": -0.4, "atk_recoil": 0.8, "atk_follow": 5.2,
		"cast_snap": 3.0, "cast_accent": "recoil", "cast_amp": 1.0,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(windup_blend, attack_kick)) * 4.0)
	var calm := idle_weight() * free
	var walk := move_blend * free
	var roll := cos(gait_phase) * walk
	var trick := flourish() * free
	var open := ease01((flourish_t() - 0.61) / 0.17)
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	_hat.visible = true
	_hat.rotation = Vector3(0.24 * calm, 0, -0.12 * calm + 0.07 * roll)
	_fan.rotation.z = time * 1.28
	_cards.rotation = Vector3(0.09 * sin(time * 1.7), 0.16 * sin(time * 2.1), 0.15 * roll)
	_sack.rotation.x = 0.21 * gait_wave(-0.7)
	var kick := cast_env() if cast_pulse > 0.0 else attack_kick
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var r := WHEEL + 0.081 * sin(2.2 * time + i) - 0.13 * kick
		_guns[i].position = Vector3(sin(a), cos(a), 0) * r
	_coat_l.rotation = Vector3(0.39 * move_blend + 0.16 * gait_wave(-0.52) + 0.27 * kick, 0, 0.23 * walk)
	_coat_r.rotation = Vector3(0.39 * move_blend - 0.16 * gait_wave(-0.52) + 0.27 * kick, 0, -0.23 * walk)
	_coat_low_l.rotation = Vector3(0.21 * gait_wave(-1.18), 0, 0.16 * roll)
	_coat_low_r.rotation = Vector3(-0.21 * gait_wave(-1.18), 0, 0.16 * roll)
	if dying:
		return
	hips.position.x += 0.082 * calm + 0.042 * roll
	hips.rotation.z -= 0.16 * calm - 0.12 * roll
	torso.rotation.z += 0.24 * calm - 0.23 * roll
	head.rotation.y -= 0.3 * calm
	_arm(arm_r, Vector3(-0.21 if form != 2 else -0.88, 0, -0.38), calm)
	_arm(arm_l, Vector3(-0.29, 0, -0.15), calm)
	_arm(arm_l, Vector3(-1.44 - 0.41 * open, 0, 0.39 + 0.52 * open), trick)
	_arm(arm_l, Vector3(-0.27 - 0.49 * step, 0, 0.16), walk)
	_arm(arm_r, Vector3(-0.28 + 0.49 * step, 0, -0.27), walk)
	if free > 0.0:
		var spin := _spin if form == 2 else 0.0
		_gun_r.rotation.x = lerp_angle(_gun_r.rotation.x, _wrist(arm_r) + spin + 0.51, free)
		_gun_l.rotation.x = lerp_angle(_gun_l.rotation.x, _wrist(arm_l) + 0.71, free)
		_fist_l.rotation.x = _wrist(arm_l) + 0.86 * trick * open


func _recall_pose(w: float) -> void:
	var cards: Node3D = props["cards"]
	var hat: Node3D = props["hat"]
	hat.visible = false
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	_gun_l.visible = true
	_gun_r.visible = true
	cards.visible = false
	if w <= 0.0:
		if not dying:
			_knuckles(cards)
		return
	_gun_l.visible = w < 0.34
	_gun_r.visible = w < 0.34
	var t := recall_t / maxf(0.1, recall_t + recall_left - 1.5)
	var tip := sin(PI * ease01(t / 0.24))
	var deal := clampf((t - 0.21) / 0.53, 0.0, 1.0)
	var flick := sin(PI * fposmod(deal * 5.0, 1.0))
	var watch := ease01((t - 0.7) / 0.18)
	var turn := ease01((1.5 - recall_left) / 0.85)
	var vanish := ease01((1.02 - recall_left) / 0.36)
	var snap := ease01((0.68 - recall_left) / 0.24)
	var rise := ease01((0.45 - recall_left) / 0.45)
	hips.rotation.y = lerp_angle(hips.rotation.y, TAU * turn, w)
	hips.position.x *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(0.12 * tip + 0.16 * watch, -0.31 * flick, 0.07 * watch), w)
	head.rotation = head.rotation.lerp(Vector3(0.17 * tip - 0.16 * watch, -0.21 + 0.15 * sin(recall_t * 2.4), -0.12 * watch), w)
	_hat.rotation.x += (0.38 * tip - 0.27 * watch) * w
	_arm(arm_l, Vector3(-0.39 - 1.84 * tip, 0, 0.12 - 0.18 * tip), w)
	_arm(arm_r, Vector3(-0.72 - 0.69 * flick, 0, 0.15 + 0.23 * flick), w)
	_coat_l.rotation.z += 0.71 * sin(PI * turn) * w
	_coat_r.rotation.z -= 0.71 * sin(PI * turn) * w
	hips.scale = Vector3.ONE * (1.0 - 0.985 * vanish * w)
	hips.visible = vanish * w < 0.98
	if fx != null:
		fx.visible = hips.visible
	cards.visible = deal > 0.0
	for i in 5:
		var ace: Node3D = props["cards/" + "abcde"[i]]
		var fly := ease01(deal * 5.0 - i)
		var side := float(i - 2)
		var width := 1.0 - snap
		ace.visible = fly > 0.0
		ace.scale = Vector3.ONE * maxf(0.01, 1.26 * fly * w)
		var end := Vector3(0.093 * side * width, 1.04 + 0.06 * watch + 1.23 * rise, 0.58 + 0.014 * i)
		ace.position = Vector3(-0.18, 1.11, 0.47).lerp(end, fly)
		ace.position.y += 0.16 * sin(PI * fly)
		ace.rotation = Vector3(-0.18, PI * (1.0 - fly), -0.34 * side * width - 0.63 * (1.0 - fly))


func _knuckles(cards: Node3D) -> void:
	var f := flourish_t()
	var show := flourish() * ease01(f / 0.23) * (1.0 - ease01((f - 0.56) / 0.09))
	_gun_l.visible = flourish() < 0.06
	cards.visible = show > 0.0
	if not cards.visible:
		return
	for i in 5:
		var ace: Node3D = props["cards/" + "abcde"[i]]
		ace.visible = i == 0
	var card: Node3D = props["cards/a"]
	var palm := hips.transform * torso.transform * arm_l.transform * hand_l.transform
	var spin := f * TAU * 3.0
	card.rotation = Vector3(-0.32, spin, 0.39 * sin(spin))
	card.scale = Vector3.ONE * maxf(0.01, 0.71 * show)
	card.position = palm.origin + Vector3(0.094 * sin(spin), 0.089, 0.041 * cos(spin)) - card.basis * Vector3(0, 0.15, 0)


func _death_extra(d: float) -> void:
	super(d)
	rotation = Vector3.ZERO
	position.y = 0.0
	var spin := ease01(d / 0.32)
	var grab := sin(PI * ease01((d - 0.12) / 0.3))
	var knees := ease01((d - 0.26) / 0.29)
	var back := ease01((d - 0.52) / 0.32)
	var cross := ease01((d - 0.71) / 0.23)
	hips.position = Vector3(0.082 * (1.0 - spin), hip_height - 0.61 * knees - 0.08 * back, 0.18 * knees)
	hips.rotation = Vector3(-1.55 * back, TAU * spin, 0)
	torso.rotation = Vector3(0.18 * knees * (1.0 - back), 0, 0)
	head.rotation = Vector3(-0.24 * grab + 0.17 * back, 0.28 * back, 0)
	arm_l.rotation = Vector3(-0.36 - 1.95 * grab + 0.81 * back, 0, 0.15 + 0.91 * back)
	arm_r.rotation = Vector3(-0.48 + 0.93 * back, 0, -0.21 - 0.87 * back)
	# Start with the shins tucked behind. Swing the feet out along the
	# floor before one boot hooks across the other.
	var swing := ease01((d - 0.52) / 0.19)
	var trail := ease01((d - 0.6) / 0.19)
	var tuck := 1.32 * knees
	var unwind := Basis(Vector3.RIGHT, 1.55 * back)
	leg_l.basis = unwind * Basis(Vector3.UP, -PI * swing) * Basis(Vector3.RIGHT, tuck)
	leg_r.basis = unwind * Basis(Vector3.UP, PI * trail) * Basis(Vector3.RIGHT, tuck)
	var left := Vector3(-0.19, 0.015, 0.98).normalized()
	var right := Vector3(0.15, -0.16, 0.98).normalized()
	leg_l.quaternion = leg_l.quaternion.slerp(unwind.get_rotation_quaternion() * Quaternion(Vector3.DOWN, left), cross)
	leg_r.quaternion = leg_r.quaternion.slerp(unwind.get_rotation_quaternion() * Quaternion(Vector3.DOWN, right), cross)
	_coat_l.rotation = Vector3.ZERO
	_coat_r.rotation = Vector3.ZERO
	_fan.scale = Vector3.ONE * (1.0 - 0.98 * knees)
	_cards.scale = _fan.scale
	if knees >= 1.0:
		# Hidden bones still draw an outline. Tuck both inside the torso
		# until the model undoes this pose next frame or on revive.
		_motion_nodes = [_fan, _cards]
		_motion_base = [_fan.transform, _cards.transform]
		_fan.position = Vector3(0, 0.32, 0)
		_cards.position = _fan.position
		_motion_written = [_fan.transform, _cards.transform]
	_gun_l.visible = d < 0.19
	_gun_r.visible = d < 0.19
	# The inherited gun skid leaves outlined points even on hidden guns.
	if not _gun_l.visible:
		_gun_l.position = Vector3.ZERO
		_gun_r.position = Vector3.ZERO
	_hat.visible = d < 0.2
	_hat.rotation.z = -0.39 * spin
	leg_l.scale.y = 1.0 - 0.48 * sin(PI * swing)
	leg_r.scale.y = 1.0 - 0.48 * sin(PI * trail)
	var hat: Node3D = props["hat"]
	var card: Node3D = props["hat/card"]
	var drop := ease01((d - 0.31) / 0.65)
	hat.visible = not _hat.visible
	hat.position = Vector3(1.06 * ease01((d - 0.2) / 0.52), 1.81 * (1.0 - drop) + 0.28 * grab, -0.17 * drop)
	hat.rotation = Vector3(0.21 * sin(TAU * drop), -TAU * drop, 0.37 * sin(TAU * drop))
	# Leave the ace on the floor before the brim reaches it.
	var dealt := ease01((d - 0.35) / 0.31)
	card.visible = dealt > 0.0
	var place := Vector3(1.17, 0.012 + 0.91 * (1.0 - dealt), -0.02)
	var face := Basis.from_euler(Vector3(-PI * 0.5 * dealt, 0, 0.35 + TAU * dealt))
	card.transform = hat.transform.affine_inverse() * Transform3D(face.scaled(Vector3.ONE * maxf(0.01, dealt)), place)


func on_revive() -> void:
	super()
	_fan.scale = Vector3.ONE
	_cards.scale = Vector3.ONE
	_recall_pose(0.0)
