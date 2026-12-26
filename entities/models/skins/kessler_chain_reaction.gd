extends "res://entities/models/kessler.gd"
## Chain Reaction, a skin for Kessler in three forms (One Satellite, Bright
## Scrap, Ring City). The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/kessler_chain_reaction.py) and rest at zero turn.
## What circles her hangs on Kessler's own _ring and _scraps: form 1 the one
## satellite on _scraps[0]; form 2 a big piece of scrap on each; form 3 a piece
## of the ruined city on each, so the ring can break up and close again.

var _bolt: Node3D  ## The one loose bolt, on a cord round her neck. Its middle.
var _dish: Node3D  ## Form 1: the dish on the back of the helmet. Form 3: the spires that crown it.
var _panel_l: Node3D  ## Form 1: the left solar panel; form 2: torn plates; form 3: the left dock tower.
var _panel_r: Node3D  ## The right one.
var _cape: Node3D  ## Forms 2 and 3: the cloak of scrap plates. Turn x to blow it back (positive).


func _build() -> void:
	super()
	_bolt = pivot(Vector3(0, 0.36, 0.185), torso)
	_dish = pivot(Vector3(0, 0.12, -0.10), head)
	_panel_l = pivot(Vector3(0.13, 0.50, -0.17), torso)
	_panel_r = pivot(Vector3(-0.13, 0.50, -0.17), torso)
	_cape = pivot(Vector3(0, 0.59, -0.16), torso)
	acts_recall = true
	death_style = "power_down"
	stride = 0.42
	foot_lift = 0.13
	motion_style({
		"breath_rate": 2.2, "breath": 0.66, "sway_rate": 1.2, "sway": 0.48,
		"fidget": "nod", "fidget_every": 6.8, "fidget_len": 2.47, "bounce": 0.2,
		"hip_roll": 0.3, "swagger": 1.5, "nod": 0.1, "crouch": 0.05, "atk_lean": 0.1,
		"atk_twist": 0.4, "atk_recoil": 0.9, "atk_follow": 5.5, "cast_snap": 3.2,
		"cast_accent": "recoil", "cast_amp": 1.0,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hand_r.rotation = Vector3.ZERO
	var run := move_blend
	var lag := gait_wave(-0.83)
	var free := 1.0 - ease01(4.0 * maxf(maxf(attack_kick, windup_blend), cast_env()))
	var neat := form == 1
	var city := form == 3
	var speed := 0.61 if city else (1.24 if neat else 2.1)
	var turn := time * speed
	var dip := pow(maxf(cos(turn - 1.0), 0.0), 9.0) * free if form == 2 else 0.0
	var dodge := run * free * sin(gait_phase) * (0.52 if city else 1.0)
	var toss := flourish_t()
	var show := ease01(flourish() * 2.7)
	var air := clampf((toss - 0.26) / 0.39, 0.0, 1.0)
	var arc := 4.0 * air * (1.0 - air)
	_bolt.scale = Vector3.ONE
	_bolt.rotation = Vector3(0.28 * run, 0, -0.21 * lag)
	_dish.rotation = Vector3(-0.22 * lag, 0.26 * sin(time * 1.6) if neat else 0.0, 0)
	_cape.rotation = Vector3(0.41 * run + 0.12 * lag + 0.18 * dip, -0.18 * lag, 0)
	_panel_l.rotation = Vector3(0.14 * lag, 0, 0.23 * dip)
	_panel_r.rotation = Vector3(-0.14 * lag, 0, -0.36 * dip)
	for i in _scraps.size():
		var piece := _scraps[i]
		var a := TAU * i / 7.0
		var flutter := 0.07 * gait_wave(-1.23 - 0.24 * i)
		piece.position = Vector3(0.5 * cos(a), 0.05 * sin(a * 3.0) + flutter, 0.5 * sin(a))
		piece.rotation_degrees = Vector3(20, 35, 10) * i
		piece.scale = Vector3.ONE
		# A loose part drops after the catch and rejoins on the far side.
		if i == (0 if neat else 4) and show > 0.0:
			var drop := smoothstep(0.62, 0.91, toss)
			piece.position.y -= 0.99 * drop * (1.0 - smoothstep(0.92, 0.96, toss))
			piece.rotation.x += TAU * drop
			piece.scale *= maxf(0.01, 1.0 - smoothstep(0.83, 0.92, toss) + smoothstep(0.96, 1.0, toss))
	if dying or free <= 0.0:
		return
	_ring.rotation.y = lerp_angle(_ring.rotation.y, turn + 0.18 * lag, free)
	_ring.rotation.x += 0.18 * lag * free
	_ring.rotation.z = lerpf(_ring.rotation.z, 0.23 * lag + (0.37 * sin(turn) if form == 2 else 0.05), free)
	_ring.position.x -= 0.13 * gait_wave(-1.1) * free
	_ring.position.y = lerpf(_ring.position.y, 1.1 + 0.15 * dip - 0.24 * show, free)
	var brace := 0.58 * dip
	leg_l.rotation.z += brace
	leg_r.rotation.z -= brace
	hips.position.y -= hip_height * (1.0 - cos(brace))
	torso.rotation += Vector3(0.47 * dip, -0.16 * dodge, 0.26 * dodge - 0.28 * dip)
	head.rotation = head.rotation.lerp(Vector3(-0.58 * arc - 0.23 * dip, 0.45 * dip, 0.17 * lag), free)
	var still := idle_weight() * free
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.17 - 0.84 * dip, 0, 0.12 + 0.72 * dip), still)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.24 - 0.93 * dip, 0, -0.18), still)
	reach_for(arm_r, Vector3(-0.19 - 0.14 * arc, 0.41 + 0.22 * arc, 0.42), show)


func _grip() -> Vector3:
	return hips.transform * torso.transform * arm_r.transform * hand_r.position


func _recall_pose(w: float) -> void:
	var bolt: Node3D = props["bolt"]
	bolt.visible = false
	if w <= 0.0:
		var show := ease01(flourish() * 2.7)
		if show > 0.0 and not dying:
			var air := clampf((flourish_t() - 0.26) / 0.39, 0.0, 1.0)
			var arc := 4.0 * air * (1.0 - air)
			bolt.visible = true
			bolt.position = (hips.transform * torso.transform * _bolt.position).lerp(_grip(), show) + Vector3(-0.09 * arc, 0.06 + 0.79 * arc, 0.08)
			bolt.rotation = Vector3(TAU * air, 0, 0.6 * arc)
			bolt.scale = Vector3.ONE * maxf(0.01, show)
			_bolt.scale = Vector3.ONE * maxf(0.01, 1.0 - show)
		return
	var raise := ease01(recall_t / 0.72)
	var length := maxf(0.79, (recall_t + recall_left - 2.63) / 3.0)
	var cycle := clampf((recall_t - 0.76) / length, 0.0, 3.0)
	var turn := floorf(cycle) + smoothstep(0.06, 0.82, fmod(cycle, 1.0))
	var push := sin(TAU * turn)
	var close := ease01((1.5 - recall_left) / 0.53)
	var lock := ease01((1.12 - recall_left) / 0.65)
	var kick := sin(PI * ease01((0.61 - recall_left) / 0.23))
	var rise := 0.15 * kick + 0.85 * ease01((0.52 - recall_left) / 0.52)
	hips.position.y = lerpf(hips.position.y, hip_height + rise, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.08 * push - 0.16 * kick, -0.14 * raise, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.21 * raise - 0.34 * close, -0.17, 0), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.39 - 0.26 * push, 0, 0.47 - 0.36 * close), w)
	reach_for(arm_r, Vector3(-0.12, 0.37 + 0.36 * raise + 0.05 * push - 0.42 * close, 0.45), w)
	hand_r.rotation.z = wrapf(TAU * turn, -PI, PI) * w
	bolt.visible = true
	bolt.position = _grip() + Vector3(0, 0.043, 0.11)
	bolt.rotation = Vector3(1.57 * raise, 0, 0)
	bolt.rotate_z(TAU * turn)
	bolt.scale = Vector3.ONE * maxf(0.005, w * (0.56 + 0.86 * raise) * (1.0 - close))
	_bolt.scale = Vector3.ONE * maxf(0.005, 1.0 - w)
	_ring.rotation.y = lerp_angle(_ring.rotation.y, 0.86 * turn + TAU * lock, w)
	_ring.rotation.z = lerpf(_ring.rotation.z, 0.21 * push * (1.0 - close), w)
	_ring.position = _ring.position.lerp(Vector3(0, 0.89 + 0.19 * close + rise, 0), w)
	_ring.scale = _ring.scale.lerp(Vector3.ONE * (1.26 - 0.25 * close - 0.085 * kick), w)
	_panel_l.rotation.y += w * (0.56 * close + 0.14 * push)
	_panel_r.rotation.y -= w * (0.56 * close + 0.14 * push)
	for i in _scraps.size():
		var a := TAU * i / 7.0
		var loose := 1.0 - clampf(turn - float(i % 3), 0.0, 1.0)
		if form == 1:
			loose = 1.0 - turn / 3.0
		var r := 0.5 + 0.16 * loose
		var at := Vector3(r * cos(a), 0.05 * sin(a * 3.0) + 0.26 * loose * cos(a * 2.0), r * sin(a))
		_scraps[i].position = _scraps[i].position.lerp(at, w)
		_scraps[i].rotation.x += 0.43 * loose * w
		_scraps[i].scale = _scraps[i].scale.lerp(Vector3.ONE, w)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var duck := ease01(d / 0.18) * (1.0 - ease01((d - 0.2) / 0.18))
	var hit := sin(PI * ease01((d - 0.19) / 0.18))
	var spin := ease01((d - 0.23) / 0.36)
	var fall := ease01((d - 0.32) / 0.31)
	# Release the idle duck as the scripted crouch takes its weight.
	var turn := (time - d * DEATH_TIME) * 2.1
	var dip := pow(maxf(cos(turn - 1.0), 0.0), 9.0) if form == 2 else 0.0
	var carry := dip * (1.0 - ease01(d * DEATH_TIME / 0.1))
	var crush := 0.76 * duck + 0.58 * carry
	hips.rotation = Vector3(0, TAU * spin, 1.49 * fall)
	hips.position = Vector3(-0.12 * fall, hip_height * cos(crush) - 0.69 * fall + 0.13 * hit, 0)
	leg_l.rotation = Vector3(-0.28 * fall, 0, crush + 0.11 * fall)
	leg_r.rotation = Vector3(0.37 * fall, 0, -crush - 0.12 * fall)
	torso.rotation = Vector3(0.69 * duck - 0.36 * hit + 0.47 * carry, -0.21 * spin, 0.16 * hit - 0.28 * carry)
	head.rotation = Vector3(0.24 * duck, -0.64 * hit, 0.23 * fall)
	arm_l.rotation = Vector3(-1.71 * duck - 1.18 * fall, 0, 0.32 + 0.81 * hit)
	arm_r.rotation = Vector3(-0.46 - 1.42 * duck - 1.14 * fall, 0, -0.24 - 0.87 * hit)
	_cape.rotation = Vector3(0.68 * spin, 0, 0.17 * fall)
	_dish.rotation = Vector3(0.62 * hit, 0, 0.57 * fall)
	_panel_l.rotation = Vector3(0.47 * spin, 0.72 * fall, 0)
	_panel_r.rotation = Vector3(-0.52 * hit, -0.66 * fall, 0)
	_bolt.scale = Vector3.ONE * maxf(0.002, 1.0 - fall)
	_bolt.rotation = Vector3.ZERO
	_foil.rotation = Vector3.ZERO
	_hook.rotation = Vector3.ZERO
	# The swarm belongs to the ring itself. Let it settle while the seven
	# larger pieces kick each other along the tangent in succession.
	_ring.position = Vector3(0, 1.15 - 1.02 * ease01((d - 0.31) / 0.35), 0)
	_ring.rotation = Vector3(0, _spin + 1.15 * ease01(d / 0.58), 0)
	_ring.scale = Vector3.ONE
	for i in _scraps.size():
		var a := TAU * i / 7.0
		var t := clampf((d - 0.047 * i) / 0.36, 0.0, 1.0)
		var crash := ease01(t / 0.38)
		var drop := ease01((t - 0.22) / 0.78)
		var radius := 0.5 + (0.29 + 0.12 * sin(17.0 * i)) * drop
		var sweep := a + 0.4 * crash - 0.18 * drop
		var y := lerpf(1.15 + 0.05 * sin(3.0 * a), 0.14, drop) + 0.17 * sin(PI * t)
		_scraps[i].position = Vector3(radius * cos(sweep), y - _ring.position.y, radius * sin(sweep))
		_scraps[i].rotation_degrees = Vector3(20, 35, 10) * i
		_scraps[i].rotate_y(-0.48 * crash)
		_scraps[i].rotate_x(0.62 * sin(PI * t) + 0.19 * drop)
		_scraps[i].scale = Vector3.ONE
	# A beat of silence, two diminishing bounces, then roll to the glove.
	var bolt: Node3D = props["bolt"]
	var drop_in := clampf((d - 0.69) / 0.105, 0.0, 1.0)
	var first := sin(PI * clampf((d - 0.795) / 0.087, 0.0, 1.0))
	var second := sin(PI * clampf((d - 0.882) / 0.056, 0.0, 1.0))
	var roll := ease01((d - 0.81) / 0.18)
	var end := _grip() + Vector3(0.08, 0, 0.15)
	bolt.visible = d > 0.69
	bolt.position = Vector3(0.24, 0, 0.89).lerp(end, roll)
	bolt.position.y = 0.1 + 1.64 * (1.0 - drop_in * drop_in) + 0.23 * first + 0.09 * second
	bolt.rotation = Vector3(2.8 * drop_in + 4.7 * roll, 0.26, 1.57)
	bolt.scale = Vector3.ONE * maxf(0.005, 1.24 * ease01(drop_in * 3.0))


func on_revive() -> void:
	super()
	props["bolt"].visible = false
