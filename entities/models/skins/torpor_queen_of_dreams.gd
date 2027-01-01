extends "res://entities/models/torpor.gd"
## Queen Of Dreams (Flagship): Torpor. The same pivots in all three forms, for
## the animators. The four wings are the base model's `_wing_f` and `_wing_h`
## (0 left, 1 right), and the candle, the silver key and the moon she carries
## hang on its `_key`.

## The outer part of each wing; the wing bends softly between the two.
## rotation.y curls it back (left: positive), rotation.z lifts it (left: positive).
var _tip_f: Array[Node3D] = []
var _tip_h: Array[Node3D] = []
var _crown: Node3D  ## Between the antennae: a nightcap, then a small moon, then the crescent crown.
var _cap_tip: Node3D  ## The nightcap's tasseled end; the crown's hanging star in form 3.
var _train: Node3D  ## The silk train, at her waist: the ends of her blanket in form 1.
var _train_end: Node3D  ## Its lower half.
## Three stars on threads. rotation.x and rotation.z swing them.
var _stars: Array[Node3D] = []


func _build() -> void:
	super()
	for s in [1.0, -1.0]:
		_tip_f.append(pivot(Vector3(0.5 * s, 0.42, -0.06), _wing_f[_tip_f.size()]))
		_tip_h.append(pivot(Vector3(0.36 * s, -0.36, -0.05), _wing_h[_tip_h.size()]))
	_crown = pivot(Vector3(0, 0.17, 0.0), head)
	_cap_tip = pivot(Vector3(0.0, 0.2, -0.07), _crown)
	_train = pivot(Vector3(0, 0.08, -0.12), torso)
	_train_end = pivot(Vector3(0, -0.45, -0.16), _train)
	for i in 3:
		_stars.append(pivot([Vector3(0.24, 0.42, 0.14), Vector3(-0.24, 0.42, 0.14), Vector3(0, 0.02, 0.18)][i], torso))
	acts_recall = true
	stride = 0.33
	foot_lift = 0.055
	motion.fidget_len = 2.65


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(stride_scale, 1.0)
	var quiet := (1.0 - maxf(attack_kick, windup_blend)) * (1.0 - cast_env()) * ease01(time / 0.36)
	var yawn := flourish()
	var phase := time * 1.24
	var breath := sin(phase)
	var lag := sin(phase - 0.72)
	var page := ease01(0.5 + 0.5 * breath)
	var tuck := fmod(time, 3.9)
	var nod := smoothstep(0.32, 2.56, tuck) * (1.0 - smoothstep(2.6, 2.89, tuck))
	nod -= 0.31 * smoothstep(2.7, 2.94, tuck) * (1.0 - smoothstep(2.94, 3.46, tuck))
	nod *= (1.0 - run) * (1.0 - yawn) if form == 1 else 0.0
	var drift := run if form > 1 else 0.0
	var sway := gait_wave() * 0.095 if form == 1 else 0.05 * lag
	var fold := 0.92 + 0.22 * nod if form == 1 else (1.23 - 1.12 * page if form == 2 else 0.15 + 0.20 * breath)
	var fan := 0.1 * lag - 0.21 * nod + 0.32 * yawn
	fold = lerpf(fold, 0.48 + 0.25 * sin(phase * 1.7) if form == 2 else 0.25, drift)
	hips.position.y += quiet * (drift * (0.21 + (0.091 if form == 2 else 0.039) * breath) - 0.055 * nod + 0.037 * yawn)
	hips.rotation.z += sway * quiet
	torso.rotation = torso.rotation.lerp(Vector3(0.11 + 0.28 * nod - 0.24 * yawn, -0.09 * lag, sway * 0.5), quiet)
	head.rotation = head.rotation.lerp(Vector3(0.51 * nod - 0.42 * yawn, 0.20 * breath, -0.06 * lag), quiet)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var fore := _fore_l if i == 0 else _fore_r
		var leg := leg_l if i == 0 else leg_r
		var reach := yawn if i == 0 else 0.0
		var welcome := (0.86 if form == 3 else 0.38) + (yawn if i == 1 else 0.0)
		arm.rotation = arm.rotation.lerp(Vector3(-0.68 - 1.31 * reach, 0, s * (welcome - 0.58 * reach)), quiet)
		fore.rotation = fore.rotation.lerp(Vector3(-1.45 - 0.23 * reach, 0.22 * s, -0.51 * s), quiet)
		leg.rotation = leg.rotation.lerp(Vector3(0.42 + s * 0.12 * lag, 0, s * 0.098), drift * quiet)
		_wing_f[i].rotation = _wing_f[i].rotation.lerp(Vector3(0, s * (fold - 0.54 * yawn), s * fan), quiet)
		_wing_h[i].rotation = _wing_h[i].rotation.lerp(Vector3(0, s * (fold + 0.15 + 0.28 * (lag - breath) - 0.53 * yawn), s * (fan - 0.18 * yawn)), quiet)
		_tip_f[i].rotation = Vector3(0, s * (0.25 * lag + 0.26 * cast_env()), s * (0.18 * breath - 0.13 * attack_kick))
		_tip_h[i].rotation = Vector3(0, s * 0.29 * sin(phase - 1.3), s * 0.16 * lag)
	_crown.rotation = -(hips.rotation + torso.rotation + head.rotation) if form == 3 else Vector3(0.14 * lag, 0, sway)
	_cap_tip.rotation = Vector3(-0.55 * nod + 0.26 * run, 0, 0.39 * lag + 0.19 * attack_kick)
	_train.rotation = Vector3(-torso.rotation.x + 0.83 * run + 0.09 * lag, 0, 0.17 * breath)
	_train_end.rotation = Vector3(0.18 * sin(phase - 1.7) + 0.26 * run, 0, 0.21 * lag)
	for i in 3:
		_stars[i].rotation = Vector3(-0.24 * run, 0, 0.45 * sin(2.12 * time - i * 0.72))


func _recall_pose(w: float) -> void:
	if not props.has("bed"):
		return
	var bed: Node3D = props.bed
	var quilt: Node3D = props["bed/blanket"]
	var flame: Node3D = props["bed/flame"]
	bed.visible = w > 0.0
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		bed.scale = Vector3.ONE
		quilt.scale = Vector3.ONE
		flame.scale = Vector3.ONE
		return
	var t := recall_t
	var sit := smoothstep(0.47, 1.56, t)
	var blow := smoothstep(1.58, 2.12, t) * (1.0 - smoothstep(2.37, 2.94, t))
	var draw := smoothstep(2.64, 3.96, t)
	var sleep := smoothstep(3.04, 4.18, t)
	var lift := ease01(1.0 - recall_left / 1.5)
	var breath := sin(2.65 * t)
	bed.scale = Vector3.ONE * maxf(0.001, w * (0.34 + 0.66 * ease01(t / 0.53)))
	bed.position = Vector3(-0.96 + 0.49 * sit + 0.47 * sleep + 0.07 * lift * breath, 0.91 * lift, 0)
	bed.rotation.z = -0.14 * lift * sin(t * 2.2)
	flame.scale = Vector3.ONE * maxf(0.001, (2.1 + 0.33 * sin(16.0 * t)) * (1.0 - smoothstep(2.07, 2.32, t)))
	quilt.scale = Vector3(1, 1.0 + draw * 0.055 * breath, 0.08 + 0.92 * draw)
	var slide := Vector3(0.14 * sin(PI * sit), 1.1 - 0.47 * sit + 0.91 * lift, -0.18 * sit + 0.25 * sleep)
	hips.position = hips.position.lerp(slide, w)
	hips.rotation = hips.rotation.lerp(Vector3(-1.45 * sleep, -0.48 * (1.0 - sit), 0), w)
	var cover := w * smoothstep(3.45, 4.06, t)
	hips.scale = Vector3.ONE * (1.0 - w * 0.39 * sit - 0.609 * cover)
	hips.visible = cover < 0.97
	# Under the quilt the bed's own sleeper takes her place and breathes on.
	var sleeper: Node3D = props["bed/sleeper"]
	sleeper.visible = cover > 0.03
	sleeper.scale = Vector3.ONE * maxf(0.001, cover) * Vector3(1, 1.0 + 0.05 * breath, 1)
	if fx != null:
		fx.visible = cover < 0.38
	torso.rotation = torso.rotation.lerp(Vector3(0.18 + 0.28 * draw, -2.1 * blow, 0.18 * blow), w)
	head.rotation = head.rotation.lerp(Vector3(0.22 * draw - 0.13 * blow, -0.65 * blow - 0.53 * (1.0 - sit), -0.19 * sleep), w)
	_train.rotation = _train.rotation.lerp(Vector3(0.73 * sit, 0, 0), w)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		leg.rotation = leg.rotation.lerp(Vector3(-1.51 * sit * (1.0 - sleep), 0, 0.07 * s), w)
		arm.rotation = arm.rotation.lerp(Vector3(-0.9 - draw, 0, s * (0.67 - 0.49 * draw)), w)
		_wing_f[i].rotation = _wing_f[i].rotation.lerp(Vector3(0, s * (1.34 - 2.72 * sleep), -0.37 * s), w)
		_wing_h[i].rotation = _wing_h[i].rotation.lerp(Vector3(0, 1.44 * s, 0.09 * s), w)


func _death_extra(d: float) -> void:
	var sway := sin(TAU * ease01(d / 0.62)) * death_side
	var sink := smoothstep(0.19, 0.81, d)
	var settle := smoothstep(0.58, 0.93, d)
	rotation = Vector3.ZERO
	position.y = 0.0
	hips.position = Vector3(0.13 * sway, HIP - 0.89 * sink, 0.12 * sink)
	hips.rotation = Vector3(1.22 * sink, 0, 0.27 * sway)
	torso.rotation = Vector3(0.34 * sink, -0.14 * sway, 0)
	head.rotation = Vector3(0.29 - 0.58 * sink, 0.51 * death_side * settle, 0)
	leg_l.rotation = Vector3(-0.63 * sink, 0, 0.24 * sink)
	leg_r.rotation = Vector3(-0.48 * sink, 0, -0.15 * sink)
	arm_l.rotation = Vector3(-1.88, 0, 0.62)
	arm_r.rotation = Vector3(-1.92, 0, -0.62)
	_fore_l.rotation = Vector3(-1.03, 0, -0.61)
	_fore_r.rotation = Vector3(-1.03, 0, 0.61)
	_ant_l.rotation = Vector3(0.68 * sink, 0, -0.45)
	_ant_r.rotation = Vector3(0.68 * sink, 0, 0.45)
	_tail.rotation = Vector3(-0.35 * sink, 0, 0)
	_key.rotation = Vector3(-0.52 * sink, 0, 0)
	# Close the four pictures in sequence, leaving their backs uppermost.
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var close := ease01((d - 0.12 * i) / 0.37)
		var follow := ease01((d - 0.12 * i - 0.19) / 0.38)
		_wing_f[i].rotation = Vector3(0, s * (0.47 - 1.8 * close + 0.57 * settle), -0.32 * s * close)
		_wing_h[i].rotation = Vector3(0, s * (0.52 - 1.47 * follow), 0.25 * s * settle)
		_tip_f[i].rotation = Vector3(0, -0.77 * s * follow, 0)
		_tip_h[i].rotation = Vector3(0, -0.64 * s * settle, 0)
	_train.rotation = Vector3(-0.36 * sink, 0, 0)
	_train_end.rotation = Vector3.ZERO
	_crown.rotation = Vector3(0, 0, 0.31 * settle)
	_cap_tip.rotation = Vector3(-0.73 * sink, 0, 0.45 * sway)
	for star in _stars:
		star.rotation = Vector3(-sink, 0, sway)
	_crossfade(ease01(d / 0.28))
	if props.has("dream"):
		var dream: Node3D = props.dream
		var rise := ease01((d - 0.46) / 0.52)
		dream.visible = d > 0.46 and d < 0.98
		dream.position = Vector3(0.19 * sin(TAU * rise), 0.61 + 1.54 * rise, 0.81)
		dream.scale = Vector3.ONE * maxf(0.001, (1.34 + 0.62 * smoothstep(0.83, 0.94, d)) * smoothstep(0.46, 0.64, d) * (1.0 - smoothstep(0.94, 0.98, d)))


func on_revive() -> void:
	super()
	if props.has("dream"):
		props.dream.visible = false
		props.dream.scale = Vector3.ONE
