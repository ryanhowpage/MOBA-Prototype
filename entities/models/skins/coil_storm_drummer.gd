extends "res://entities/models/coil.gd"
## Storm Drummer, a skin for Coil: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/coil_storm_drummer.py).

## The gold hoop behind his back that carries the drums. rotation.z rolls it,
## position.y lifts it off his shoulders.
var _hoop: Node3D
## The seven drums on the hoop, from his lower right over the top to his lower
## left. Each sits at its own middle: move one to drop it, scale one to beat it.
var _drums: Array[Node3D] = []
## The drumsticks in his fists, at the middle of the grip.
var _stick_l: Node3D
var _stick_r: Node3D
var _hair: Node3D  ## The swept-up hair, at the back of the helmet.
var _beard: Node3D  ## The cloud beard, at the chin.
## The belt of clouds: the front half and the back half, at the hips.
var _clouds_f: Node3D
var _clouds_b: Node3D


func _build() -> void:
	super()
	_hoop = pivot(Vector3(0, 0.83, -0.44), torso)
	for i in 7:
		var a := deg_to_rad(-123.0 + 41.0 * i)
		_drums.append(pivot(Vector3(sin(a), cos(a), 0) * 0.75, _hoop))
	_stick_l = pivot(Vector3(0, -0.165, 0.0), hand_l)
	_stick_r = pivot(Vector3(0, -0.165, 0.0), hand_r)
	_hair = pivot(Vector3(0, 0.08, -0.08), head)
	_beard = pivot(Vector3(0, -0.12, 0.13), head)
	_clouds_f = pivot(Vector3(0, 0.02, 0.1), hips)
	_clouds_b = pivot(Vector3(0, 0.02, -0.1), hips)
	acts_recall = true
	lean = -0.035
	foot_lift = 0.15
	stride = 0.58
	motion_style({
		"breath_rate": 2.0, "breath": 0.75, "sway_rate": 0.9, "sway": 0.6,
		"fidget": "chest", "fidget_every": 7.4, "fidget_len": 1.8,
		"bounce": 1.15, "hip_roll": 0.85, "swagger": 1.37, "nod": 0.79, "crouch": 0.05, "tilt": 0.17,
		"atk_lean": 0.7, "atk_twist": 0.5, "atk_follow": 3.4,
		"cast_snap": 2.2, "cast_accent": "brace", "cast_amp": 1.4,
	})


func _seat(i: int) -> Vector3:
	var a := deg_to_rad(-123.0 + 41.0 * i)
	return Vector3(sin(a), cos(a), 0) * 0.75


# The sculpted shaft leans inwards in each grip. Aim through its local
# axis so both heads find the moving skins without sliding out of the fist.
func _play_side(side: float, hit: float, cross: float, w: float) -> void:
	var arm := arm_l if side > 0.0 else arm_r
	var hand := hand_l if side > 0.0 else hand_r
	var stick := _stick_l if side > 0.0 else _stick_r
	var drum := _drums[5 if side > 0.0 else 1]
	var reach := Vector3(-1.43 + 1.56 * hit, 0, side * (0.71 + 1.32 * hit))
	_arm(arm, reach.lerp(Vector3(-2.59, 0, -0.277 * side), cross), w)
	var grip := arm.transform * hand.transform
	var tip := _hoop.transform * (drum.position + Vector3(0, 0, 0.18))
	var aim := (tip - grip * stick.position).normalized()
	var ready := Vector3(0.22 * side, 0.88, 0.41).normalized()
	var salute := Vector3(-0.76 * side, 0.56, 0.36 + 0.08 * side).normalized()
	var direction := ready.slerp(aim, hit).slerp(salute, cross)
	var axis := Vector3(-0.5 * side, -0.16, 0.85).normalized()
	var local := (grip.basis.transposed() * direction).normalized()
	var target := Basis(Quaternion(axis, local))
	stick.basis = stick.basis.orthonormalized().slerp(target, w)
	drum.scale *= 1.0 + 0.15 * pow(hit, 4.0) * w


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		# The back half of the cloud belt was offset at bind time.
		_clouds_b.position.y = 0.02 + 0.012 * sin(time * 1.6 + 1.4)
		return
	_hoop.position = Vector3(0, 0.83, -0.44)
	_hoop.rotation = Vector3.ZERO
	_stick_l.rotation = Vector3.ZERO
	_stick_r.rotation = Vector3.ZERO
	var accent := attack_kick + cast_env() * absf(sin(time * 14.0))
	for i in _drums.size():
		_drums[i].position = _seat(i)
		_drums[i].rotation = Vector3.ZERO
		_drums[i].scale = Vector3.ONE * (1.0 + 0.07 * accent * absf(sin(time * 9.0 + i * 0.9)))
	if dying:
		return
	var free := 1.0 - maxf(cast_env(), ease01(2.5 * maxf(windup_blend, attack_kick)))
	var still := idle_weight() * free
	var beat := time * TAU * 1.86
	var down := (0.5 - 0.5 * cos(beat)) * still
	var swing := gait_wave(-0.52)
	var proud := flourish_t()
	var fill := ease01(flourish() * 2.1) * free
	var grin := ease01((proud - 0.58) / 0.15) * fill
	var left := 1.0 - ease01(absf(proud - 0.28) / 0.14)
	var right := 1.0 - ease01(absf(proud - 0.51) / 0.14)
	var kick := (left + right) * fill
	hips.position.y -= 0.06 * down
	torso.rotation.x += 0.13 * down - 0.19 * grin
	head.rotation.x += 0.17 * down - 0.34 * grin - 0.12 * move_blend * free
	_arm(arm_l, Vector3(-0.86 - 0.61 * swing + 0.22 * down, 0, 0.47), free)
	_arm(arm_r, Vector3(-0.86 + 0.61 * swing - 0.22 * down, 0, -0.47), free)
	_stick_l.rotation = Vector3(0.53 * cos(beat), 0.29 * sin(beat), 0.17) * still
	_stick_r.rotation = Vector3(-0.53 * cos(beat), -0.29 * sin(beat), -0.17) * still
	_hoop.rotation = Vector3(0.09 * move_blend, 0, 0.13 * sin(beat * 0.5) * still - 0.24 * swing)
	_hoop.position.y += 0.085 * kick + 0.04 * sin(beat - 0.8) * still
	if fill > 0.0:
		_play_side(1.0, left, 0, fill)
		_play_side(-1.0, right, 0, fill)
		_arm(arm_l, Vector3(-1.96, 0, 1.04), grin)
		_arm(arm_r, Vector3(-1.96, 0, -1.04), grin)
	_hair.rotation = Vector3(-0.21 * move_blend + 0.15 * sin(beat - 0.76) * still + 0.21 * accent, 0, 0.19 * swing)
	_beard.rotation.x = 0.19 * down + 0.21 * move_blend - 0.28 * grin
	_clouds_f.position.y = 0.02 + 0.032 * sin(beat - 0.59) * still + 0.05 * absf(swing)
	_clouds_b.position.y = 0.02 + 0.028 * sin(beat - 1.14) * still - 0.03 * absf(swing)
	_fit_bolt()


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var cloud: Node3D = props["cloud"]
	cloud.visible = false
	if w <= 0.0:
		cloud.transform = Transform3D.IDENTITY
		return
	# Integrate a steady acceleration into the beat instead of changing
	# the playback rate halfway through a stroke.
	var t := recall_t
	var phase := PI * (1.38 * t + 0.4 * t * t - 0.52)
	var roll := 1.0 - ease01((1.83 - recall_left) / 0.32)
	var crash := sin(PI * ease01((1.54 - recall_left) / 0.42))
	var cross := ease01((1.1 - recall_left) / 0.49)
	var left := maxf(0.0, cos(phase)) * roll + crash
	var right := maxf(0.0, -cos(phase)) * roll + crash
	var impact := pow(maxf(left, right), 3.0)
	var swell := ease01((3.56 - recall_left) / 1.46)
	var lift := ease01((1.24 - recall_left) / 1.24)
	var size := swell * (1.0 + 0.11 * impact + 0.13 * sin(PI * swell)) * w
	cloud.visible = size > 0.001
	cloud.scale = Vector3.ONE * maxf(size, 0.001)
	cloud.position.y = 0.61 * lift * w
	hips.position.y = lerpf(hips.position.y, hip_height - 0.06 * impact, w) + cloud.position.y + 0.3 * size
	torso.rotation = torso.rotation.lerp(Vector3(0.15 * impact - 0.17 * cross, 0, 0.12 * (right - left)), w)
	head.rotation.x = lerpf(head.rotation.x, 0.24 * impact - 0.25 * cross, w)
	_hoop.position.y = lerpf(_hoop.position.y, 0.83 + 0.13 * impact, w)
	_hoop.rotation.z = lerpf(_hoop.rotation.z, 0.09 * (left - right), w)
	_play_side(1.0, left, cross, w)
	_play_side(-1.0, right, cross, w)
	_hair.rotation.x += 0.21 * impact * w
	_beard.rotation.x -= 0.23 * crash * w
	_fit_bolt()


func _death_extra(d: float) -> void:
	var wind := ease01(d / 0.12)
	var miss := ease01((d - 0.1) / 0.14)
	var sit := ease01((d - 0.19) / 0.25)
	var jolt := sin(PI * ease01((d - 0.43) / 0.16))
	position.y = 0.0
	hips.position = Vector3(0, hip_height - 0.67 * sit + 0.043 * jolt, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-1.47 * sit, 0.32 * sit, 0)
	leg_r.rotation = Vector3(-1.45 * sit, -0.38 * sit, 0)
	torso.rotation = Vector3(-0.22 * wind + 0.68 * miss - 0.37 * sit, 0.47 * (wind - miss), 0.17 * (miss - sit))
	head.rotation = Vector3(0.38 * sit - 0.17 * jolt, -0.3 * miss, 0.18 * sit)
	arm_l.rotation = Vector3(-0.84 - 0.55 * wind + 1.21 * sit, 0, 0.42 + 0.41 * miss)
	arm_r.rotation = Vector3(-0.77 - 1.88 * wind + 2.34 * miss, 0, -0.46 - 0.44 * sit)
	_stick_l.rotation.x = 0.61 * sit
	_stick_r.rotation.x = 0.86 * miss
	_beard.rotation.x = -0.34 * jolt
	_hair.rotation = Vector3(0.38 * miss - 0.52 * sit + 0.26 * jolt, 0, 0)
	_clouds_f.position.y = 0.02 + 0.06 * jolt
	_clouds_b.position.y = 0.02
	_arc.visible = false
	# Release from the high side round to the low side. Evaluate each
	# landing in model space so a bounce cannot follow the seated torso.
	var frame := hips.transform * torso.transform * _hoop.transform
	var inverse := frame.affine_inverse()
	for i in 7:
		var order := 6 - i
		var age := maxf(0.0, d - 0.22 - 0.054 * order)
		var fall := clampf(age / (0.16 + 0.014 * (i % 3)), 0.0, 1.0)
		var spring := maxf(0.0, age - 0.16 - 0.014 * (i % 3))
		var bounce := absf(sin(spring * (29.0 + 2.0 * i))) * (1.0 - ease01(spring / 0.22))
		var a := 1.49 - 0.51 * order
		var radius := 0.95 + 0.055 * (i % 2)
		var flat := ease01((age - 0.09) / 0.23)
		var spin := fall * (1.4 + i * 0.49)
		if i == 0:
			var roll := ease01((age - 0.13) / 0.31)
			a -= 1.57 * roll
			radius += 0.16 * roll
			spin += 8.1 * roll
			flat = ease01((age - 0.33) / 0.12)
		var floor_pos := Vector3(sin(a) * radius, 0.21 - 0.073 * flat + 0.13 * bounce, -cos(a) * radius)
		var start := frame * _seat(i)
		var at := start.lerp(floor_pos, ease01(fall))
		at.y = lerpf(start.y, floor_pos.y, fall * fall) + 0.11 * sin(PI * fall)
		var turn := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI * 0.5 * flat) * Basis(Vector3.BACK, spin)
		var rot := frame.basis.orthonormalized().slerp(turn, ease01(fall))
		_drums[i].transform = inverse * Transform3D(rot, at)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
