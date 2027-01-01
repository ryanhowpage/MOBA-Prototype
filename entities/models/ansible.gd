extends ChampionModel
## Ansible, Enchanter: a Drifter comms rig in a body. A slim violet comms
## suit with a ribbed collar, a visor slit, a folding dish antenna on her
## back and two paired orbs that circle her shoulders, always facing each
## other along a thin line of light. Her right hand charges a ping while an
## attack winds up. Each spell has its own pose: a two-finger point that
## fires the ping (Q), arms spread to cast the shield over both of them (W),
## a crossed-arm blink-turn as she trades places (E), and both hands clasped
## overhead as the pair entangles (R). On death the orbs drift apart.

var _orbs: Node3D
var _orb_l: MeshInstance3D
var _orb_r: MeshInstance3D
var _orb_line: MeshInstance3D
var _dish: Node3D
var _dish_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
# Free to swing (the sculpted mesh hangs on them): the Drifter cloth round
# her left hip and the old call handset on its cord over her right thigh.
var _wrap: Node3D
var _handset: Node3D


func _build() -> void:
	acts_entrance = true
	# Each ability has its own pose in _pose() (by cast_key), and the death
	# its own fall (ChampionModel death styles) with a flourish below.
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "spin"
	var suit := DarkRelay.hull_mat(Color(0.2, 0.16, 0.3))
	DarkRelay.add_rim(suit, team_color, 0.04, 2.0)
	mat_hull = suit
	humanoid({"hip": 0.98, "hip_w": 0.12, "leg_w": 0.13, "torso_w": 0.4, "torso_h": 0.54, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.1, "arm_len": 0.6})
	stride = 0.48
	arm_swing = 0.3
	# Light and quick on her feet, listening more than looking: short
	# breaths, a loose easy sway, head cocked now and then as the dish tunes
	# in. The ping hand flicks out and back; every spell snaps her forward.
	motion_style({
		"breath_rate": 2.6, "breath": 0.8, "sway_rate": 1.3, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 6.0, "fidget_len": 1.4,
		"bounce": 0.2, "hip_roll": 0.3, "swagger": 0.6, "nod": -0.2, "tilt": 0.15,
		"atk_lean": 0.15, "atk_twist": 0.25, "atk_recoil": 0.2, "atk_follow": 4.5,
		"cast_snap": 3.2, "cast_accent": "snap", "cast_amp": 0.9,
	})
	var violet := DarkRelay.glow_mat(tint, 1.6)
	# Ribbed collar and a visor slit across the face.
	for i in 3:
		part(torus(0.12 + i * 0.012, 0.15 + i * 0.012, 14), mat_trim, Vector3(0, -0.12 + i * 0.035, 0), Vector3.ZERO, Vector3(1, 0.5, 1), head)
	_visor_mat = DarkRelay.glow_mat(tint.lightened(0.3), 2.5)
	part(box(0.26, 0.05, 0.06), _visor_mat, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	# A whip antenna off the helmet with a team-colored tip.
	part(cyl(0.008, 0.012, 0.3, 6), mat_trim, Vector3(0.09, 0.22, -0.02), Vector3(0, 0, -12), Vector3.ONE, head)
	part(sphere(0.028, 6), mat_team, Vector3(0.12, 0.37, -0.02), Vector3.ZERO, Vector3.ONE, head)
	# Signal lines down the chest and legs.
	part(box(0.04, 0.5, 0.02), violet, Vector3(0, 0.42, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.41, 0.04, 0.26), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.03, 0.4, 0.02), violet, Vector3(0, -0.5, 0.075), Vector3.ZERO, Vector3.ONE, leg)
	# Backpack and the folding dish.
	part(box(0.3, 0.32, 0.12), mat_trim, Vector3(0, 0.48, -0.18), Vector3.ZERO, Vector3.ONE, torso)
	_dish = pivot(Vector3(0, 0.72, -0.24), torso)
	_dish_mat = DarkRelay.glow_mat(tint, 1.2)
	part(cyl(0.3, 0.08, 0.06, 18), mat_trim, Vector3.ZERO, Vector3(-70, 0, 0), Vector3.ONE, _dish)
	part(torus(0.27, 0.3, 18), _dish_mat, Vector3(0, 0.0, 0.0), Vector3(20, 0, 0), Vector3.ONE, _dish)
	part(cyl(0.01, 0.01, 0.22, 6), mat_trim, Vector3(0, 0.05, -0.1), Vector3(-70, 0, 0), Vector3.ONE, _dish)
	part(sphere(0.045, 8), violet, Vector3(0, 0.09, -0.19), Vector3.ZERO, Vector3.ONE, _dish)
	# Hands: a plain left glove, a charging right one.
	part(sphere(0.07, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_hand_mat = DarkRelay.glow_mat(tint.lightened(0.2), 1.0)
	part(sphere(0.075, 8), _hand_mat, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# The paired orbs, joined by a line of light.
	_orbs = pivot(Vector3(0, 0.62, 0), torso)
	_orb_l = part(sphere(0.085, 12), DarkRelay.glow_mat(tint.lightened(0.35), 3.0), Vector3(0.5, 0, 0), Vector3.ZERO, Vector3.ONE, _orbs)
	_orb_r = part(sphere(0.085, 12), DarkRelay.glow_mat(tint.lightened(0.35), 3.0), Vector3(-0.5, 0, 0), Vector3.ZERO, Vector3.ONE, _orbs)
	for o in [_orb_l, _orb_r]:
		part(torus(0.1, 0.12, 12), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.3, 1), o)
	_orb_line = part(box(1.0, 0.012, 0.012), DarkRelay.glow_mat(tint, 1.5), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _orbs)
	_wrap = pivot(Vector3(0.1, 0.12, 0), hips)
	_handset = pivot(Vector3(-0.045, -0.03, 0.115), leg_r)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var fire := attack_kick
	var load_ping := windup_blend * (1.0 - fire)
	arm_r.rotation.x -= windup_blend * 1.15 + fire * 0.3
	_hand_mat.emission_energy_multiplier = 1.0 + load_ping * 4.0 + fire * 5.0
	var t := cast_t()
	var env := cast_env()
	var aim := ease01(t / 0.15) * env
	var surge := sin(PI * ease01((t - 0.16) / 0.59))
	var turn := time * 1.2
	var orb_gap := 0.5
	var rise := 0.0
	var ping_offset := 0.0
	var dish_tilt := 0.0
	var glow := 2.5
	if time > 0.0:
		var listen := sin(time * 1.6) * idle_weight()
		var lag := sin(gait_phase - 0.58) * move_blend
		var ripple := sin(TAU * t) * env
		arm_r.rotation.x += 1.15 * windup_blend - 0.26 - 0.72 * load_ping - 1.04 * fire
		arm_r.rotation.z += -0.11 + 0.51 * load_ping - 0.21 * fire
		arm_l.rotation.x -= 0.31 + 0.14 * listen
		arm_l.rotation.z += 0.14 + 0.46 * fire
		torso.rotation.y += 0.25 * load_ping - 0.22 * fire
		head.rotation.y -= 0.19 * listen + 0.18 * load_ping
		orb_gap += 0.046 * listen - 0.09 * load_ping + 0.19 * fire
		dish_tilt = 0.1 * load_ping + 0.19 * fire
		_wrap.rotation = Vector3(-0.18 * lag - 0.12 * absf(ripple), -0.13 * ripple, 0.11 * lag + 0.09 * sin(PI * fire))
		_handset.rotation = Vector3(0.105 * lag - 0.078 * ripple, 0, 0.044 * listen + 0.08 * fire)
		if cast_pulse <= 0.0 and (windup_blend > 0.0 or fire > 0.0):
			# Wind the throwing shoulder back, then level the fingers on
			# release. The orbit closes on the wind-up and chases the hand.
			var release := ease01(fire / 0.76)
			var gather := windup_blend * (1.0 - release)
			var trail := sin(PI * fire)
			_arm(arm_r, Vector3(-1.84, -1.86, -0.39), gather)
			_arm(arm_l, Vector3(-1.08, -0.22, 0.22), gather)
			torso.rotation.y = lerpf(torso.rotation.y, -0.43, gather)
			torso.rotation.y = lerpf(torso.rotation.y, 0.42 - 0.1 * fire + 0.075 * load_ping, release)
			torso.rotation.x = lerpf(torso.rotation.x, 0.29, release)
			head.rotation.y -= 0.32 * release - 0.35 * gather
			_arm(arm_r, Vector3(-1.86, -0.36, 0), release)
			_arm(arm_l, Vector3(0.52, 0, 0.88), release)
			turn += 0.42 * gather - 0.62 * trail
			rise += 0.14 * gather + 0.1 * trail
			ping_offset = -0.18 * gather + 0.34 * release + 0.14 * trail
	if cast_pulse > 0.0:
		match cast_key:
			"Q":
				# Align the two fingers with the beam. The rebuilt dish faces +Z.
				var point := ease01(t / 0.125) * env
				_arm(arm_r, Vector3(-1.61 + 0.14 * surge, 0.27, -0.06), point)
				_arm(arm_l, Vector3(0.36, 0, 0.62), aim)
				torso.rotation.y -= 0.29 * point
				torso.rotation.x += 0.13 * aim
				head.rotation.y += 0.22 * point
				leg_r.rotation.x -= 0.22 * aim
				dish_tilt += (0.32 - 0.08 * surge) * point
				glow += 3.0 * aim
				_hand_mat.emission_energy_multiplier += 4.0 * point
			"W":
				# Draw both hands in, then unfold the two halves of the shield.
				var open := ease01((t - 0.035) / 0.14) * env
				var fold := sin(PI * clampf(t / 0.145, 0.0, 1.0))
				arm_l.rotation.x -= 1.1 * fold
				arm_r.rotation.x -= 1.1 * fold
				_arm(arm_l, Vector3(-0.44, 0, 1.59 - 0.22 * surge), open)
				_arm(arm_r, Vector3(-0.44, 0, -1.59 + 0.22 * surge), open)
				leg_l.rotation.z += 0.24 * aim
				leg_r.rotation.z -= 0.24 * aim
				orb_gap += (0.49 + 0.14 * surge) * open
				rise = 0.19 * aim
				glow += 2.0 * aim
			"E":
				# Cross, exchange sides and finish the revolution on recovery.
				var swap := ease01(t / 0.18)
				var release := ease01((t - 0.56) / 0.44)
				var lock := ease01(t / 0.095) * env
				_arm(arm_l, Vector3(-1.42, 0, -0.74), lock)
				_arm(arm_r, Vector3(-1.19, 0, 0.85), lock)
				torso.rotation.y += PI * (swap + release)
				head.rotation.y -= 0.43 * sin(TAU * t) * env
				turn += TAU * ease01(t / 0.81)
				orb_gap += 0.22 * aim
				rise = 0.26 * aim
			"R":
				# Sweep out before joining above the visor. The orbs climb
				# clear of the helmet before the orbit draws tight.
				var lift := ease01(t / 0.175) * env
				var arc := sin(PI * clampf(t / 0.175, 0.0, 1.0))
				arm_l.rotation.z += 1.32 * arc
				arm_r.rotation.z -= 1.32 * arc
				_arm(arm_l, Vector3(-3.02 + 0.09 * surge, 0, -0.41), lift)
				_arm(arm_r, Vector3(-3.02 + 0.09 * surge, 0, 0.41), lift)
				head.rotation.x -= 0.24 * lift
				torso.rotation.x -= 0.08 * lift
				orb_gap -= 0.24 * ease01((t - 0.09) / 0.11) * env * env
				rise = (0.72 + 0.16 * surge) * aim
				turn += 2.0 * TAU * ease01(t)
				glow += 5.0 * lift
	_orbs.rotation = Vector3(0, turn, 0)
	_orb_l.position = Vector3(orb_gap, 0, 0)
	_orb_r.position = Vector3(-orb_gap, 0, 0)
	_orb_line.visible = true
	_orb_line.scale.x = orb_gap * 2.0
	_orbs.position = Vector3(0, 0.62 + sin(time * 1.6) * 0.04 + rise, ping_offset)
	_dish.rotation.x = dish_tilt + sin(time * 0.7) * 0.05
	_dish.rotation.y = sin(time * 0.4) * 0.4 * (1.0 - aim)
	var tune := flourish()
	_dish.rotation.y += 0.54 * tune
	glow += 1.5 * tune
	_visor_mat.emission_energy_multiplier = glow + sin(time * 3.0) * 0.4
	_dish_mat.emission_energy_multiplier = 1.0 + glow * 0.3
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


func _death_extra(d: float) -> void:
	var quiet := ease01(d / 0.54)
	hips.position.y = lerpf(hips.position.y, hip_height - 0.2, quiet)
	torso.rotation.x *= 1.0 - quiet
	torso.rotation.z *= 1.0 - quiet
	arm_l.rotation.x *= 1.0 - quiet
	arm_r.rotation.x *= 1.0 - quiet
	# Hold the pair level as the suit spins away underneath them.
	var drift := ease01((d - 0.13) / 0.81)
	var cut := ease01(d / 0.3)
	var gap := 0.5 + 0.95 * drift
	head.rotation.y *= 1.0 - cut
	var parent_pose := transform * hips.transform * torso.transform
	var angle := lerp_angle((time - d * DEATH_TIME) * 1.2, 0.0, drift)
	var orbit := Transform3D(Basis(Vector3.UP, angle + 0.44 * drift), Vector3(0, 1.6 - 1.47 * drift, 0))
	_orbs.transform = parent_pose.affine_inverse() * orbit
	_orb_l.position = Vector3(gap, 0, 0)
	_orb_r.position = Vector3(-gap, 0, 0)
	_orb_line.scale.x = gap * 2.0
	_orb_line.visible = d < 0.3
	_wrap.rotation = Vector3(0.13 * cut, 0, -0.19 * drift)
	_handset.rotation = Vector3(0.06 * cut, 0, 0.08 * drift)
	_dish.rotation = Vector3(-0.31 * cut, 0.32 * drift, 0)


## Tune the dish, then stretch a slanting signal between the palms.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var tune := ease01((t - 0.1) / 0.23)
	var link := ease01((t - 0.23) / 0.34)
	var echo := sin(PI * ease01((t - 0.43) / 0.26))
	leg_l.rotation.z += 0.34 * w
	leg_r.rotation.z -= 0.16 * w
	leg_r.rotation.x += 0.24 * w
	hips.position.x -= 0.09 * w
	hips.position.y -= 0.026 * w
	torso.rotation += Vector3(-0.06, 0.35 - 0.64 * link, -0.17 * link) * w
	head.rotation += Vector3(-0.16 * link, -0.47 + 0.98 * link, 0.17 * tune) * w
	_arm(arm_l, Vector3(-1.46 - 0.74 * link, 0.0, 0.42 + 0.55 * link), w)
	_arm(arm_r, Vector3(-1.4 + 0.79 * link, 0.0, -0.31 - 0.72 * link), w)
	_dish.rotation.y += (1.12 * tune - 0.38 * link) * w
	_orbs.rotation.y = lerp_angle(_orbs.rotation.y, 0.0, w)
	_orbs.rotation.z += (0.41 * link + 0.08 * echo) * w
	_orbs.position += Vector3(0.0, -0.09, 0.48) * w
	# The Twin Oracles skin fits its own bridge to the gap in _pose().
	if not _orb_line.visible:
		return
	var gap := lerpf(_orb_l.position.x, 0.32 + 0.59 * link + 0.035 * sin(6.0 * t), w)
	_orb_l.position.x = gap
	_orb_r.position.x = -gap
	_orb_line.scale.x = gap * 2.0
