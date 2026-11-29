extends ChampionModel
## Astronaut, Warden: the only clean suit in the corridor. A white,
## retro-future EVA suit with a round helmet and a mirrored gold visor, a
## life-support pack with thruster vents, a spool of tether line on the right
## hip and a bandolier of clear sample vials across the chest. Suit lights
## take the team color. The right glove charges while an attack winds up and
## flashes on release. Each spell has its own pose: a one-arm line throw (Q),
## a two-hand haul (W), a glove punch (E) and arms flung wide as the
## jetpack burns (R).

var _suit: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _glove_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _spool: Node3D
var _vents: Array = []
var _glove: MeshInstance3D


func _build() -> void:
	# The white suit, with the team's glowing edge like every other body.
	_suit = DarkRelay.hull_mat(Color(0.95, 0.94, 0.9))
	_suit.roughness = 0.5
	_suit.metallic = 0.0
	# A touch of self-light so the suit stays white in the nebula's blue light.
	_suit.emission_enabled = true
	_suit.emission = Color(0.95, 0.92, 0.85)
	_suit.emission_energy_multiplier = 0.18
	DarkRelay.add_rim(_suit, team_color, 0.04, 2.0)
	mat_hull = _suit
	humanoid({"hip": 0.92, "hip_w": 0.15, "leg_w": 0.19, "torso_w": 0.54, "torso_h": 0.56, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.15, "arm_len": 0.6})
	stride = 0.45
	arm_swing = 0.3
	step_rate = 9.0
	# Chunky boots and gloves, ribbed at the joints.
	for leg in [leg_l, leg_r]:
		part(box(0.23, 0.16, 0.32), mat_trim, Vector3(0, -0.85, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(torus(0.09, 0.12, 12), mat_trim, Vector3(0, -0.46, 0), Vector3.ZERO, Vector3(1, 0.6, 1), leg)
	for arm in [arm_l, arm_r]:
		part(torus(0.07, 0.1, 12), mat_trim, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3(1, 0.6, 1), arm)
	part(sphere(0.1, 10), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_glove_mat = DarkRelay.glow_mat(tint, 1.0)
	_glove = part(sphere(0.11, 10), _glove_mat, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Chest panel: team-lit status lights and a half scraped-off mission patch.
	part(box(0.28, 0.18, 0.04), mat_trim, Vector3(0, 0.52, 0.19), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.04, 0.03, 0.02), mat_team, Vector3(-0.08 + i * 0.08, 0.55, 0.215), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.05, 0.05, 0.015, 10), mat_tint, Vector3(0.18, 0.62, 0.185), Vector3(90, 0, 0), Vector3(1, 1, 0.6), torso)
	part(box(0.56, 0.04, 0.38), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Bandolier of clear sample vials, shoulder to hip.
	var band := pivot(Vector3(0, 0.45, 0.19), torso)
	band.rotation_degrees = Vector3(0, 0, -38)
	part(box(0.07, 0.62, 0.02), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, band)
	var vial_glass := glass_mat(Color(0.8, 0.95, 1.0), 0.35, 0.5)
	for i in 5:
		var y := -0.24 + i * 0.12
		part(cyl(0.025, 0.025, 0.09, 8), vial_glass, Vector3(0, y, 0.025), Vector3.ZERO, Vector3.ONE, band)
		part(sphere(0.016, 6), mat_core, Vector3(0, y - 0.01, 0.025), Vector3.ZERO, Vector3.ONE, band)
	# Life-support pack with two thruster vents.
	part(box(0.46, 0.5, 0.2), _suit, Vector3(0, 0.46, -0.27), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.4, 0.06, 0.21), mat_team, Vector3(0, 0.62, -0.27), Vector3.ZERO, Vector3.ONE, torso)
	_vent_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 1.5)
	for s in [-1.0, 1.0]:
		part(cyl(0.06, 0.07, 0.1, 8), mat_trim, Vector3(0.13 * s, 0.18, -0.3), Vector3.ZERO, Vector3.ONE, torso)
		var v := part(cyl(0.05, 0.0, 0.22, 8), _vent_mat, Vector3(0.13 * s, 0.04, -0.3), Vector3(180, 0, 0), Vector3.ONE, torso)
		_vents.append(v)
	# Tether spool on the right hip.
	_spool = pivot(Vector3(-0.33, 0.1, 0.02), torso)
	part(cyl(0.11, 0.11, 0.08, 14), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	part(torus(0.06, 0.1, 14), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	# Round helmet with a mirrored gold visor and a little antenna.
	head = pivot(Vector3(0, 0.86, 0.01), torso)
	part(sphere(0.25, 16), _suit, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.2, 0.26, 18), mat_trim, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 0.5, 1), head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.78, 0.35), 1.4)
	_visor_mat.metallic = 1.0
	_visor_mat.roughness = 0.12
	part(sphere(0.19, 14), _visor_mat, Vector3(0, 0.01, 0.12), Vector3.ZERO, Vector3(1.1, 0.8, 0.95), head)
	part(cyl(0.008, 0.008, 0.22, 6), mat_trim, Vector3(0.13, 0.27, -0.05), Vector3(0, 0, -12), Vector3.ONE, head)
	part(sphere(0.025, 6), mat_team, Vector3(0.155, 0.38, -0.05), Vector3.ZERO, Vector3.ONE, head)


func _pose(delta: float) -> void:
	pose_humanoid()
	# The right glove comes up to aim while an attack winds up, and kicks on release.
	arm_r.rotation = Vector3(-windup_blend * 1.35 - attack_kick * 0.25 + step * 0.3, 0, -0.08)
	_glove_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 5.0
	var cast := cast_pulse
	# Each spell has its own pose, played over the cast pulse (t runs 0 to 1).
	var t := 1.0 - cast
	var glove_flash := 0.0
	var spool_spin := 1.0
	var flare := 0.4 + move_blend * 0.4 + cast
	# Hold the pose near full strength, easing out only at the very end.
	var env := ease01(cast * 2.5)
	if cast > 0.0:
		match cast_kind:
			"hook":
				# Safety Tether: winds the left arm back, then whips the line out
				# with a twist of the shoulders while the spool pays out.
				var throw := ease01(t * 3.0)
				arm_l.rotation = Vector3(lerpf(0.7, -1.7, throw) * env, 0, 0.12)
				torso.rotation.y = lerpf(-0.35, 0.3, throw) * env
				spool_spin = 22.0 * env
			"ally_pull":
				# Lifeline: both hands reach out, then haul hand over hand toward
				# the chest, leaning back on the line as the spool reels in.
				var reach := 1.0 - ease01(t * 2.5)
				var haul := sin(t * TAU * 2.0) * 0.35 * env
				arm_l.rotation = Vector3(-1.5 * reach * env - 0.4 * env + haul, 0, 0.25 * (1.0 - reach))
				arm_r.rotation = Vector3(-1.5 * reach * env - 0.4 * env - haul, 0, -0.25 * (1.0 - reach))
				torso.rotation.x -= 0.28 * (1.0 - reach) * env
				spool_spin = -26.0 * env
			"pin_shot":
				# Momentum Shot: a straight-armed glove punch that fires the shot,
				# the left arm braced back and the body rocked by the recoil.
				var punch := ease01(t * 4.0)
				arm_r.rotation = Vector3(-1.57 * env, 0, -0.02)
				arm_l.rotation = Vector3(0.6 * env, 0, 0.2 * env)
				torso.rotation.x -= 0.22 * punch * env
				torso.rotation.y = 0.25 * (1.0 - punch) * env
				glove_flash = 7.0 * env
			"corridor":
				# Slingshot Corridor: braces low and throws both arms up and wide
				# to open the corridor, with the jetpack firing at full burn.
				var open := ease01(t * 2.5)
				arm_l.rotation = Vector3(-0.9 * open * env, 0, 1.25 * open * env)
				arm_r.rotation = Vector3(-0.9 * open * env, 0, -1.25 * open * env)
				hips.position.y -= 0.1 * env
				leg_l.rotation.x = -0.25 * env
				leg_r.rotation.x = 0.25 * env
				flare += cast * 2.5
	_glove_mat.emission_energy_multiplier += glove_flash
	_spool.rotation.x += delta * spool_spin
	for v in _vents:
		v.scale = Vector3(1.0, flare, 1.0)
	_vent_mat.emission_energy_multiplier = 1.2 + cast * 4.0
	_visor_mat.emission_energy_multiplier = 1.2 + sin(time * 1.7) * 0.2 + cast * 1.5
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
