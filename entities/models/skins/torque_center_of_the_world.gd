extends "res://entities/models/torque.gd"
## Center Of The World, a skin for Torque: a mine cart, a hot drill, a molten core.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). What
## turns on his back hangs on his own _wheel; his exhausts keep _cap_l and _cap_r.

const PLATES: Array[Vector3] = [Vector3(0.26, 0.5, 0.3), Vector3(-0.26, 0.5, 0.3), Vector3(0.46, 0.5, 0), Vector3(-0.46, 0.5, 0), Vector3(0.26, 0.5, -0.3), Vector3(-0.26, 0.5, -0.3)]

var _drill: Node3D  ## The bit in his right hand: turns round its own Y, the point is out past his knuckles. All forms.
var _core: Node3D  ## The round lamp or core in the middle of his chest: moves along Z, out of him. All forms.
## The six slabs round his chest: the cart's boards, basalt, crust with grass on it.
## 1 and 2 front left and right, 3 and 4 the sides, 5 and 6 the back. Each opens
## away from him and shuts by moving in. All forms.
var _plate_1: Node3D
var _plate_2: Node3D
var _plate_3: Node3D
var _plate_4: Node3D
var _plate_5: Node3D
var _plate_6: Node3D
var _bite := 0.0


func _build() -> void:
	super()
	var seat := pivot(Vector3.ZERO, _spanner)
	seat.rotation.x = deg_to_rad(195.0)
	_drill = pivot(Vector3(0, 0.345, 0), seat)
	_core = pivot(Vector3(0, 0.5, 0.285), torso)
	_plate_1 = pivot(PLATES[0], torso)
	_plate_2 = pivot(PLATES[1], torso)
	_plate_3 = pivot(PLATES[2], torso)
	_plate_4 = pivot(PLATES[3], torso)
	_plate_5 = pivot(PLATES[4], torso)
	_plate_6 = pivot(PLATES[5], torso)
	acts_recall = true
	motion_style({
		"breath_rate": 1.72, "breath": 1.27, "sway_rate": 1.05, "sway": 0.82,
		"fidget": "nod", "fidget_every": 8.8, "fidget_len": 2.4,
		"bounce": 0.55, "hip_roll": 0.54, "swagger": 0.87, "tilt": 0.46,
		"crouch": 0.08, "atk_lean": 0.9, "atk_twist": 0.2, "atk_follow": 2.4,
		"cast_snap": 1.9, "cast_accent": "twist", "cast_amp": 0.24,
	})


func _slab(i: int) -> Node3D:
	match i:
		0: return _plate_1
		1: return _plate_2
		2: return _plate_3
		3: return _plate_4
		4: return _plate_5
	return _plate_6


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_core.position = Vector3(0, 0.5, 0.285)
	_core.scale = Vector3.ONE
	_spanner.scale = Vector3.ONE
	var mass := 0.5 * (form - 1)
	var load_wave := gait_wave(-0.74 - 0.22 * mass)
	var rattle := sin(gait_phase * 6.0) * move_blend * (1.0 - 0.75 * mass)
	var engine := sin(time * 12.1)
	var heat := 0.5 + 0.5 * sin(time * 1.72)
	var twitch := pow(maxf(0.0, sin(time * 3.23)), 8.0)
	var free := 1.0 - maxf(cast_env(), ease01(2.8 * maxf(windup_blend, attack_kick)))
	var still := idle_weight() * free
	var stamp := pow(maxf(0, sin(2.1 * time)), 12.0) * still
	var u := flourish_t()
	var tap := (ease01(u / 0.19) - ease01((u - 0.28) / 0.22)) * still
	var hear := (ease01((u - 0.2) / 0.21) - ease01((u - 0.64) / 0.23)) * still
	var nod := sin(PI * ease01((u - 0.66) / 0.25)) * still
	var surge := cast_env() + sin(attack_kick * PI)
	if not dying:
		_bite = 2.3 * time + 0.59 * twitch + gait_phase + 1.45 * surge
	_drill.rotation.y = _bite
	leg_l.position.y += 0.115 * stamp
	leg_l.rotation.x -= 0.17 * stamp
	torso.rotation.z += free * (0.046 * rattle + 0.13 * mass * load_wave + 0.11 * stamp + 0.115 * tap + 0.16 * hear)
	torso.rotation.x += free * (0.06 * mass + 0.018 * engine + 0.21 * tap + 0.14 * hear)
	head.rotation = head.rotation.lerp(Vector3(0.15 + 0.33 * tap + 0.42 * nod, -0.53 * tap - 0.29 * hear, 0.42 * hear - 0.14 * load_wave), free)
	_arm(arm_r, Vector3(-1.03 + 0.24 * load_wave - 0.12 * twitch + 0.61 * tap - 0.06 * rattle,
			0.16 * tap, -0.26 - 0.08 * engine - 0.16 * mass * load_wave), free)
	_arm(arm_l, Vector3(-0.33 - 0.35 * load_wave - 0.33 * stamp - 1.82 * hear, 0, 0.34 + 0.3 * tap - 0.57 * hear), free)
	_spanner.rotation.x += (0.12 * load_wave + 0.045 * engine - 0.43 * tap) * free
	_core.position.z += (0.03 + 0.1 * mass) * heat + 0.046 * surge
	_core.scale *= 1.0 + 0.16 * mass * heat
	for i in 6:
		var p := _slab(i)
		var at := PLATES[i]
		var radial := Vector3(at.x, 0, at.z).normalized()
		var sway := sin(time * 1.72 - 0.48 * i)
		var trail := gait_wave(-0.53 - 0.32 * i)
		var gap := 0.013 + mass * mass * (0.078 + 0.068 * sway) + 0.08 * surge
		p.position = at + radial * gap + Vector3(-0.041 * trail, 0.035 * rattle + 0.054 * mass * sway, -0.045 * trail)
		p.rotation = Vector3(0.09 * trail, 0.12 * mass * sway, 0.06 * rattle + 0.09 * mass * trail)
		p.scale = Vector3.ONE


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var hole: Node3D = props["hole"]
	var lid: Node3D = props["hole/lid"]
	hole.visible = false
	hole.transform = Transform3D.IDENTITY
	lid.transform = Transform3D.IDENTITY
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var pick := ease01(t / 0.46)
	var hands := ease01((t - 0.42) / 0.38) - ease01((t - 1.06) / 0.31)
	var spit := sin(PI * ease01((t - 0.77) / 0.29))
	var set_bit := ease01((t - 1.13) / 0.51)
	var run := maxf(t - 1.57, 0.0)
	var duration := maxf(0.1, t + recall_left - 3.07)
	var u := clampf(run / duration, 0.0, 1.0)
	var spin := TAU * (0.23 * run + 0.79 * run * run / duration)
	var knees := ease01((u - 0.04) / 0.19)
	var waist := ease01((u - 0.39) / 0.17)
	var neck := ease01((u - 0.74) / 0.23)
	var close := ease01((1.49 - recall_left) / 0.51)
	var hop := sin(PI * ease01((0.97 - recall_left) / 0.42))
	var rise := ease01((0.55 - recall_left) / 0.55)
	var depth := 0.31 * knees + 0.37 * waist + 0.48 * neck + 0.32 * close
	var loosen := ease01((t - 1.3) / 0.59) * w
	hole.visible = loosen > 0.001
	hole.scale = Vector3.ONE * maxf(0.001, 1.06 * loosen)
	hole.rotation.y = 0.22 * sin(run * 3.5) * (1.0 - close) * w
	lid.position.y = 0.21 * hop + 0.81 * rise
	lid.rotation = Vector3(0, 1.9 * (close + rise), 0.16 * hop)
	lid.scale = Vector3.ONE * maxf(0.001, close)
	hips.rotation = Vector3(0, lerp_angle(hips.rotation.y, spin, w), 0)
	hips.position = hips.position.lerp(Vector3(0.06 * sin(16.0 * t) * set_bit, 0.72 - depth, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 * pick + 0.2 * spit, -0.36 * sin(t * 4.1) * (1.0 - set_bit), 0.13 * set_bit), w)
	head.rotation = head.rotation.lerp(Vector3(0.48 * pick + 0.29 * spit, -0.47 * pick + 0.39 * hands, 0), w)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, 0.39 * spit, w)
	_arm(arm_r, Vector3(-1.02 - 0.55 * hands + 0.91 * set_bit, 0.32 * hands, -0.21 + 0.66 * hands + 0.63 * set_bit), w)
	_arm(arm_l, Vector3(-0.47 - 1.15 * hands - 0.44 * set_bit, -0.29 * hands, 0.24 - 0.72 * hands - 0.67 * set_bit), w)
	_spanner.rotation = _spanner.rotation.lerp(Vector3(-0.17 * set_bit, 0, -0.41 * set_bit), w)
	_drill.rotation.y += (3.0 * spin + 12.0 * run) * w
	_wheel.rotation.x += spin * w
	# Preserve the height of the head above the rim while the broad
	# shoulders and the bit pass below the dark middle.
	var shrink := 0.14 * waist + 0.24 * neck + 0.616 * close
	hips.scale = Vector3.ONE * (1.0 - shrink * w)
	hips.position.y += shrink * w * (1.43 - 0.33 * close)
	hips.visible = close * w < 0.97
	if fx != null:
		fx.visible = neck * w < 0.91


func _death_extra(d: float) -> void:
	super(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	var stutter := sin(PI * ease01(d / 0.09)) + 0.61 * sin(PI * ease01((d - 0.1) / 0.09))
	var reverse := ease01((d - 0.18) / 0.19)
	var sag := ease01((d - 0.24) / 0.24)
	var gather := ease01((d - 0.37) / 0.24)
	var fall := ease01((d - 0.46) / 0.39)
	var thud := sin(PI * ease01((d - 0.85) / 0.12))
	_drill.rotation.y = _bite + 0.73 * stutter - PI * reverse
	hips.position = Vector3(0, 0.72 - 0.4 * sag - 0.11 * fall, 0)
	hips.rotation = Vector3.ZERO
	hips.scale = Vector3.ONE * (1.0 - 0.993 * fall)
	torso.rotation = Vector3(0.51 * sag, 0, 0.13 * sag)
	head.rotation = Vector3(0.36 * sag, 0, 0)
	arm_l.rotation = Vector3(-0.54, 0, 0.28)
	arm_r.rotation = Vector3(-1.09 + 0.72 * sag, 0, -0.38)
	leg_l.rotation = Vector3(1.2 * sag, 0, 0.22 * sag)
	leg_r.rotation = Vector3(1.2 * sag, 0, -0.22 * sag)
	_spanner.scale = Vector3.ONE * (1.0 - 0.994 * gather)
	_core.position = Vector3(0, 0.5, 0.285)
	_core.scale = Vector3.ONE * (1.0 - 0.99 * gather)
	if fx != null:
		fx.visible = gather < 0.96
	var frame := torso.transform.affine_inverse() * hips.transform.affine_inverse()
	for i in 6:
		var at := PLATES[i]
		var p := _slab(i)
		var radial := Vector3(at.x, 0, at.z).normalized()
		var shut := ease01((d - 0.41 - 0.077 * i) / 0.135)
		var knock := sin(PI * ease01((d - 0.545 - 0.077 * i) / 0.069))
		var radius := 0.74 - 0.537 * shut + 0.029 * knock
		var centre := Vector3(0, 0.245 + 0.51 * (1.0 - shut) + 0.031 * thud, 0)
		var tilt := Basis(Vector3.UP.cross(radial), -0.87 * shut + 0.14 * knock)
		var target := Transform3D(tilt * Basis.from_scale(Vector3(1.32, 1.27, 1.32)), centre + radial * radius)
		var rest := Transform3D(Basis.IDENTITY, at)
		p.transform = rest.interpolate_with(frame * target, gather)


func on_revive() -> void:
	if dying:
		_spin = 0.0
	super()
	_recall_pose(0.0)
