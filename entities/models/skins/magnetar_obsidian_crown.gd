extends "res://entities/models/magnetar.gd"
## Obsidian Crown, a skin for Magnetar: pivots and moves of its own. The
## pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her head
## is a shell of cut black glass round the default's core, an iron crown hangs
## over it and never touches, and hanging blades of glass are her coat.

const BLADES := 9

var _face: Node3D  ## The glass plates round the core. Scale it up and they part.
var _crown: Node3D  ## The iron crown in the air over her head.
var _shard_l: Node3D  ## Glass shoulders, their roots on this pivot.
var _shard_r: Node3D
## Blades of glass round the waist, from the front round her left and back.
## Each hangs along its own -Y and faces +Z: rotation.x < 0 swings it outward.
var _blade: Array[Node3D] = []


func _build() -> void:
	super()
	_face = pivot(Vector3(0, -0.02, 0), head)
	_crown = pivot(Vector3(0, 0.3, 0), head)
	_shard_l = pivot(Vector3(0.24, 0.66, 0), torso)
	_shard_r = pivot(Vector3(-0.24, 0.66, 0), torso)
	for i in BLADES:
		var a := TAU * i / BLADES
		var b := pivot(Vector3(sin(a) * 0.215, 0.085, cos(a) * 0.17), torso)
		b.rotation = Vector3(-0.13, a, 0)
		_blade.append(b)
	acts_recall = true
	stride = 0.72
	foot_lift = 0.025
	motion_style({
		"breath_rate": 1.4, "breath": 0.0, "sway_rate": 0.7, "sway": 0.0,
		"fidget": "glance", "fidget_every": 8.4, "fidget_len": 2.4,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.0, "nod": 0.0,
		"atk_lean": 0.3, "atk_recoil": 0.2, "atk_follow": 4.5,
		"cast_snap": 2.2, "cast_accent": "dip", "cast_amp": 0.9,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var calm := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	var run := move_blend * calm
	var look := flourish() * calm
	var push := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
	var kick := ease01(attack_kick)
	var t := time if not dying else 0.0
	var drift := sin(t * 3.7) * run
	hips.scale = Vector3.ONE
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	hips.position.y = lerpf(hips.position.y, hip_height + 0.107 + 0.018 * drift, run)
	hips.rotation *= 1.0 - calm
	torso.rotation *= 1.0 - calm
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.16, 0, 0.04), run)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.11, 0, -0.04), run)
	_arm(arm_l, Vector3(-0.12 + 0.29 * run, 0, 0.32 + 0.1 * run), calm)
	_arm(arm_r, Vector3(-0.12 + 0.29 * run, 0, -0.32 - 0.1 * run), calm)
	head.position = head.position.lerp(Vector3(0, 1.03, 0.03), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.49 * look, 0, 0), calm)
	# Stop the crown in the air, independent of the head tipping beneath it.
	var freeze := ease01(look * 2.8)
	var cycles := floorf((t - 4.2) / 8.4)
	var clock := t - 2.4 * (cycles + motion.fidget_t(t))
	var tilt := 1.0 - freeze
	var home := Vector3(0.047 * sin(clock * 1.75) * tilt, 0.4 + 0.052 * sin(clock * 2.1) * tilt + 0.1 * push + 0.04 * kick, -0.12 * run - 0.11 * drift)
	var spin := Vector3(0.15 * sin(clock * 1.55) * tilt - 0.15 * drift, 0.89 * clock, 0.19 * cos(clock * 1.76) * tilt)
	_crown.transform = Transform3D(head.basis.inverse() * Basis.from_euler(spin), head.basis.inverse() * home)
	_face.scale = Vector3.ONE * (1.0 + 0.02 * sin(t * 2.6) + 0.16 * push + 0.07 * kick)
	_shard_l.rotation.z = 0.04 * sin(t * 1.9) + 0.22 * push
	_shard_r.rotation.z = -0.04 * sin(t * 1.9 + 0.4) - 0.22 * push
	for i in BLADES:
		var a := TAU * i / BLADES
		var trail := (0.33 + 0.139 * sin(t * 3.7 - i * 0.63)) * run
		_blade[i].rotation = Vector3(-0.16 + cos(a) * trail - 0.4 * push - 0.035 * sin(t * 2.0 - i), a, sin(a) * trail)
		_blade[i].scale = Vector3.ONE


func _recall_pose(w: float) -> void:
	if time <= 0.0 or dying:
		return
	props["shards"].visible = false
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var reach := ease01(t / 0.97)
	var shy := ease01((t - 0.48) / 0.43)
	var lower := ease01((t - 1.59) / maxf(0.1, t + left - 3.57))
	var hit := ease01((2.02 - left) / 0.22)
	var jolt := sin(PI * ease01((1.8 - left) / 0.29))
	var open := ease01((1.39 - left) / 0.31)
	var split := ease01((1.12 - left) / 0.45)
	var rise := ease01((0.57 - left) / 0.57)
	var tremble := lower * (1.0 - hit)
	var arms := reach * (1.0 - 0.61 * hit)
	_arm(arm_l, Vector3(-0.1 - 2.7 * arms, -0.19, 0.34 + 0.58 * open), w)
	_arm(arm_r, Vector3(-0.1 - 2.7 * arms, 0.19, -0.34 - 0.58 * open), w)
	hips.position.y -= 0.124 * jolt * w
	head.rotation = head.rotation.lerp(Vector3(-0.39 * reach * (1.0 - hit) + 0.26 * jolt, 0, 0), w)
	var seat := Vector3(0.034 * sin(t * 46.0) * tremble, 0.39 + 0.41 * shy - 0.49 * lower - 0.19 * hit, 0)
	seat.y += 0.023 * sin(t * 39.0) * tremble + 2.54 * rise
	var sway := Vector3(-0.31 * (shy - lower), 0.56 * (1.0 - hit) + TAU * rise, 0.1 * sin(t * 36.0) * tremble)
	_crown.transform = _crown.transform.interpolate_with(Transform3D(head.basis.inverse() * Basis.from_euler(sway), head.basis.inverse() * seat), w)
	_break_glass(open * w, split * w, split * w)
	_glass(1.36 - left, true, w)


func _break_glass(crack: float, legs: float, gone: float) -> void:
	var iron := hips.transform * torso.transform * head.transform * _crown.transform
	_face.scale *= 1.0 + 0.36 * crack
	_shard_l.rotation.z += 0.86 * crack
	_shard_r.rotation.z -= 0.86 * crack
	for i in BLADES:
		_blade[i].rotation.x -= crack * (0.7 + 0.2 * sin(i * 4.0))
		_blade[i].scale = Vector3.ONE * (1.0 - 0.97 * legs)
	leg_l.scale = Vector3.ONE * (1.0 - 0.97 * legs)
	leg_r.scale = leg_l.scale
	hips.scale = Vector3.ONE * (1.0 - 0.99 * gone)
	_crown.transform = (hips.transform * torso.transform * head.transform).affine_inverse() * iron
	if fx != null:
		fx.visible = gone < 0.55


func _glass(t: float, rising: bool, w: float) -> void:
	var pile: Node3D = props["shards"]
	pile.visible = t > 0.0 and w > 0.0
	if not pile.visible:
		return
	for i in 22:
		var g := pile.get_child(i) as Node3D
		var a := TAU * SkinProps._dice(i)
		var r := 0.38 * sqrt(SkinProps._dice(i + 50))
		var band := float(i % 8) / 7.0
		var age := t - band * (0.31 if rising else 0.45)
		var travel := clampf(age / (0.77 if rising else 0.3), 0.0, 1.0)
		var start := 0.18 + 1.68 * band
		var rest := 0.03 + (0.4 - r) * 0.42 * SkinProps._dice(i + 130)
		var y := lerpf(start, rest, travel * travel)
		if rising:
			r += 0.43 * sin(travel * PI)
			a += 1.63 * travel
			var flight := maxf(0.0, age / 0.77)
			y = start + (3.95 - start) * flight * flight
		g.position = Vector3(cos(a) * r, y, sin(a) * r)
		g.rotation = Vector3(0.67 * sin(i + 7.0 * travel), a + 2.4 * travel, 0.69 * cos(i + 4.2 * travel))
		g.scale = Vector3(0.75, 1.5, 0.4) * maxf(0.001, w * ease01(age / 0.115))
		g.visible = age > 0.0
	var light := pile.get_child(22) as Node3D
	light.position = Vector3(0, 0.05, 0.36)
	light.rotation = Vector3.ZERO
	if rising:
		light.position = pile.get_child(5).position
		light.rotation = pile.get_child(5).rotation
	light.scale = Vector3.ONE * maxf(0.001, w * ease01(t / 0.3))


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var feet := ease01(d / 0.26)
	var crack := ease01((d - 0.08) / 0.24)
	var gone := ease01((d - 0.28) / 0.21)
	var look := ease01((d - 0.41) / 0.26)
	var fall := clampf((d - 0.66) / 0.26, 0.0, 1.0)
	var bounce := sin(PI * clampf((d - 0.92) / 0.07, 0.0, 1.0))
	hips.position = Vector3(0, hip_height * (1.0 - gone), 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3.ZERO
	head.position = Vector3(0, 1.03, 0.03)
	head.rotation = Vector3.ZERO
	_crown.rotation = Vector3(0.48 * look * (1.0 - fall), 2.46 * look, -0.13 * fall)
	_crown.position = Vector3(0, hip_height * gone + lerpf(0.4, 0.17 - hip_height - 1.03, fall * fall) + 0.071 * bounce, 0)
	_break_glass(crack, feet, gone)
	_glass(d, false, 1.0)


func on_revive() -> void:
	super()
	props["shards"].visible = false
	if fx != null:
		fx.visible = true
