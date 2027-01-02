extends "res://entities/models/strafe.gd"
## Quick Draw, a skin for Strafe: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The wide hat.
var _poncho: Node3D  ## The striped poncho.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.12, 0), head)
	_poncho = pivot(Vector3(0, 0.55, 0), torso)
	acts_recall = true
	death_style = "back"
	lean = 0.17
	foot_lift = 0.14
	motion_style({
		"breath_rate": 1.85, "breath": 0.8, "sway_rate": 1.0, "sway": 0.45,
		"fidget": "chest", "fidget_every": 7.0, "fidget_len": 1.6,
		"bounce": 0.12, "hip_roll": 0.32, "swagger": 0.95, "nod": 0.0, "tilt": 0.0,
		"atk_lean": 0.15, "atk_twist": -0.4, "atk_recoil": 0.8, "atk_follow": 5.2,
		"cast_snap": 3.0, "cast_accent": "recoil", "cast_amp": 1.0,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_hat.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0))
	var run := minf(stride_scale, 1.0)
	var slow := run * (1.0 - move_blend)
	var beat := gait_wave(-0.65)
	var breath := sin(1.85 * time)
	var busy := ease01(maxf(windup_blend, maxf(attack_kick, cast_pulse)) * 6.0)
	var free := (1.0 - _stun_blend) * (1.0 - busy)
	var rest := (1.0 - run) * free
	var show := flourish() * free
	var u := flourish_t()
	# Let the hip lead the saddle walk. Counter-roll above the belt so
	# the brim rides level even when the poncho snaps out behind her.
	hips.position.x += 0.083 * rest + 0.085 * slow * cos(gait_phase)
	leg_r.rotation.z -= 0.26 * rest
	leg_l.rotation.z += 0.07 * rest
	torso.rotation.y += (0.36 + 0.035 * breath - 0.46 * show) * rest - 0.13 * slow * step
	torso.rotation.z += -0.105 * rest + 0.13 * slow * cos(gait_phase)
	torso.position.y -= 0.05 * move_blend
	head.rotation = head.rotation.lerp(Vector3(0.17 - torso.rotation.x + 0.06 * show,
			-torso.rotation.y - 0.28 * show, -torso.rotation.z), free)
	_hat.rotation.x = 0.07 + 0.09 * attack_kick + (0.12 * cast_env() if cast_pulse > 0.0 else 0.0)
	_poncho.rotation = Vector3(0.035 * breath + run * (0.24 + 0.12 * cos(2.0 * gait_phase - 0.8))
			+ 0.21 * busy, -0.18 * beat, 0.12 * beat - 0.08 * show)
	_tails.rotation.x += 0.27 * run + 0.2 * beat
	# Take the long barrel outside the poncho before rolling it through
	# one full turn. Catch it on the downswing, with a little wrist give.
	var catch := sin(PI * ease01((u - 0.68) / 0.19)) * show
	_arm(arm_r, Vector3(-0.16 - 0.69 * run - 0.29 * step - 1.08 * show + 0.19 * catch,
			-0.14, -0.22 - 0.68 * show), free)
	_arm(arm_l, Vector3(-0.31 - 0.42 * run + 0.29 * step + 0.05 * breath, 0.12, 0.24), free)
	var turn := TAU * ease01((u - 0.24) / 0.46)
	# Replace Strafe's SMG loop. Blend the shortest arc back to the grip
	# when a windup, step or recall cuts the turn short.
	_grips(-0.22 - 0.19 * run - 0.36 * show, -0.32 - 0.19 * run, free)
	_gun_r.rotation.x += wrapf(turn, -PI, PI) * ease01(show * 2.0)


func _grips(right: float, left: float, w: float) -> void:
	_fist_r.rotation.x = lerpf(_fist_r.rotation.x, right, w)
	_fist_l.rotation.x = lerpf(_fist_l.rotation.x, left, w)
	_gun_r.rotation.x = _fist_r.rotation.x
	_gun_l.rotation.x = _fist_l.rotation.x


# Save the skin's own paint once as it enters shadow. Leave the team
# thread and hat band lit, and restore the exact colors on interruption.
var _daylight := {}


func _shadow(amount: float) -> void:
	if amount > 0.0 and sculpted != null and _daylight.is_empty():
		for i in sculpted.painted_mesh().get_surface_count():
			var paint := sculpted.paint(i) as StandardMaterial3D
			if paint != null and not paint.emission_enabled and paint != mat_team:
				_daylight[paint] = paint.albedo_color
	for paint: StandardMaterial3D in _daylight:
		var color: Color = _daylight[paint]
		paint.albedo_color = color.darkened(0.92 * amount)
	if not _daylight.is_empty():
		sculpted.repaint()
	if amount <= 0.0:
		_daylight.clear()


func _recall_pose(w: float) -> void:
	var sun: Node3D = props["sunset"]
	var exit := ease01((2.0 - recall_left) / 1.96) * w
	var size := 1.0 - 0.98 * exit
	hips.scale = Vector3.ONE * size
	hips.visible = exit < 0.985
	if fx != null:
		fx.visible = hips.visible
	_shadow(ease01(exit * 1.8))
	sun.visible = w > 0.0
	if w <= 0.0:
		sun.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var turn := ease01((t - 0.1) / 0.91)
	var tip := sin(PI * ease01((t - 0.35) / 1.03))
	var rise := ease01(t / 1.65)
	# Tilt the disc up to the match camera. Grow about its center rather
	# than its floor pivot, then let it set behind the receding boots.
	var radius := (0.12 + 0.74 * rise + 0.035 * sin(t * 2.0)) * w
	sun.rotation = Vector3(-0.43 + 0.25 * exit, 0.26, 0)
	sun.scale = Vector3.ONE * maxf(radius, 0.001)
	sun.position = Vector3(-0.19, 1.18 - 0.44 * exit, -0.84 - 0.17 * exit) - sun.basis * Vector3(0, 0.75, -1.1)
	var phase := maxf(t - 0.96, 0.0) * 4.9
	var walk := ease01((t - 0.96) / 0.5)
	var swing := 0.29 * cos(phase) * walk
	var tread := sin(phase) * walk
	var foot := sin(PI * turn)
	var away := 0.16 * turn + 0.56 * exit
	hips.position = hips.position.lerp(Vector3(0.055 * tread * size - 0.22 * away,
			hip_height * cos(swing) * size, -away), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, (PI + 0.22) * turn, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(swing, 0, 0.06), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-swing, 0, -0.06), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.13 * maxf(tread, 0.0) + 0.14 * foot, w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.13 * maxf(-tread, 0.0), w)
	torso.position.y *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(0.07 + 0.13 * tip, 0.45 * foot - 0.45 * swing, 0.065 * tread), w)
	head.rotation = head.rotation.lerp(Vector3(0.28 * tip, -0.86 * tip, -0.15 * tip), w)
	_hat.rotation.x += 0.34 * tip * w
	_arm(arm_r, Vector3(-0.24 - swing - 2.36 * tip, -0.09, -0.25 + 0.29 * tip), w)
	_arm(arm_l, Vector3(-0.24 + swing, 0.09, 0.25 + 0.36 * foot), w)
	_grips(-0.24 - 0.31 * tip, -0.24, w)
	_poncho.rotation = _poncho.rotation.lerp(Vector3(0.16 + 0.09 * sin(phase * 2.0), -0.6 * foot, 0.14 * tread), w)
	_tails.rotation = _tails.rotation.lerp(Vector3(0.29 + 0.13 * tread, 0, -0.75 * foot - swing), w)


func _death_extra(d: float) -> void:
	# Pivot on one heel, snatch for a final shot, then land on the back.
	rotation = Vector3.ZERO
	position.y = 0.0
	var hit := sin(PI * ease01(d / 0.24))
	var turn := ease01((d - 0.04) / 0.37)
	var draw := sin(PI * ease01((d - 0.28) / 0.34))
	var fall := ease01((d - 0.41) / 0.32)
	var bounce := sin(PI * ease01((d - 0.73) / 0.12))
	var buckle := turn * (1.0 - fall)
	var yaw := 2.77 * turn
	hips.position = Vector3(0, (hip_height - 0.19 * buckle) * cos(PI * 0.5 * fall) + 0.145 * fall + 0.04 * bounce, 0)
	hips.rotation = Vector3(-PI * 0.5 * fall + 0.06 * bounce, yaw, 0)
	torso.position.y = 0.0
	torso.rotation = Vector3(-0.41 * hit + 0.23 * buckle, 0.35 * hit - 0.33 * draw, -0.12 * buckle)
	head.rotation = Vector3(-0.34 * hit + 0.32 * draw + 0.07 * fall, -0.46 * buckle, 0)
	leg_l.rotation = Vector3(-0.56 * buckle + 0.065 * fall, 0, 0.11 + 0.13 * fall)
	leg_r.rotation = Vector3(-0.31 * buckle + 0.07 * fall, 0, -0.25)
	arm_r.rotation = Vector3(-0.16 - 0.48 * hit - 1.33 * draw + 0.25 * fall, 0, -0.22 - 0.65 * fall)
	arm_l.rotation = Vector3(-0.25 - 0.36 * hit + 0.35 * fall, 0, 0.25 + 0.94 * hit + 0.33 * fall)
	_grips(-0.24 + 0.21 * fall, -0.28 + 0.24 * fall, 1.0)
	_tails.rotation = Vector3(0.35 * buckle, 0, -0.94 * turn)
	_chits.rotation = Vector3(0, 0, -0.42 * turn)
	_poncho.rotation = Vector3(0.3 * buckle, -0.41 * hit, 0.08 * bounce)
	_flash_r.visible = false
	_flash_l.visible = false
	_visor_mat.emission_energy_multiplier = 1.3 * (1.0 - fall)
	_stripe_mat.emission_energy_multiplier = 1.4 * (1.0 - fall)
	_heat_mat.emission_energy_multiplier = 0.4 * (1.0 - fall)

	# The brim stays airborne while the head falls away. Resolve its
	# landing over the visor in model space, independent of the neck.
	var carrier := hips.transform * torso.transform * head.transform
	var lift := ease01((d - 0.31) / 0.18)
	var drift := ease01((d - 0.49) / 0.47)
	var rock := sin(PI * ease01((d - 0.96) / 0.04))
	var arc := sin(PI * drift)
	var spot := Vector3(-0.47 - 0.28 * arc, 1.98 + 0.21 * arc, 0.22).lerp(
			carrier.origin + Vector3(0, 0.06 + 0.022 * rock, 0), drift)
	var brim := Basis.from_euler(Vector3(0.24 * arc, yaw + drift * 1.3, 0.38 * sin(drift * TAU) - 0.1 * rock))
	_hat.transform = carrier.affine_inverse() * (carrier * _hat.transform).interpolate_with(Transform3D(brim, spot), lift)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
