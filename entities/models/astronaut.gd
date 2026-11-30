extends ChampionModel
## Astronaut, Warden: a retro-future EVA suit built like the rest of the
## crew, a dark hull body with the glowing team edge, picked out by bright
## cream suit seams. A round helmet with a mirrored gold visor and a little
## antenna, a life-support pack with thruster vents, a spool of tether line
## on the right hip and a strap of sample vials across the chest. The right
## glove charges while an attack winds up and flashes on release. Each spell
## has its own pose: a one-arm line throw (Q), a two-hand haul (W), a glove
## punch (E) and arms flung wide as the jetpack burns (R).

var _visor_mat: StandardMaterial3D
var _glove_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _spool: Node3D
var _vents: Array = []
var _glove: MeshInstance3D


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "pull:r", "W": "bless:l", "E": "aim:r", "R": "summon"}
	death_style = "back"
	# The shared dark hull and team edge (mat_hull from setup()), so the suit
	# reads like every other Voyager; the white of the suit lives in its seams.
	humanoid({"hip": 0.92, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.5, "torso_h": 0.55, "torso_d": 0.34, "head_r": 0.0, "arm_w": 0.13, "arm_len": 0.6})
	stride = 0.45
	arm_swing = 0.3
	# Chunky boots with a cream cuff, and gloves.
	for leg in [leg_l, leg_r]:
		part(box(0.21, 0.14, 0.3), mat_trim, Vector3(0, -0.85, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.19, 0.03, 0.2), mat_tint, Vector3(0, -0.76, 0.02), Vector3.ZERO, Vector3.ONE, leg)
	part(sphere(0.09, 8), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_glove_mat = DarkRelay.glow_mat(tint, 1.0)
	_glove = part(sphere(0.1, 8), _glove_mat, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# Cream suit seams down the arms and legs.
	for arm in [arm_l, arm_r]:
		part(box(0.135, 0.03, 0.135), mat_tint, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Chest panel with team-lit status lights, and the team belt.
	part(box(0.26, 0.16, 0.04), mat_trim, Vector3(0, 0.52, 0.18), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.04, 0.03, 0.02), mat_team, Vector3(-0.07 + i * 0.07, 0.54, 0.205), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.51, 0.05, 0.35), mat_team, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Strap of sample vials, shoulder to hip.
	var band := pivot(Vector3(0, 0.45, 0.18), torso)
	band.rotation_degrees = Vector3(0, 0, -38)
	part(box(0.06, 0.6, 0.02), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, band)
	for i in 3:
		part(cyl(0.025, 0.025, 0.08, 6), mat_core, Vector3(0, -0.16 + i * 0.16, 0.025), Vector3.ZERO, Vector3.ONE, band)
	# Life-support pack with two thruster vents.
	part(box(0.42, 0.48, 0.18), mat_hull, Vector3(0, 0.46, -0.26), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.36, 0.05, 0.19), mat_tint, Vector3(0, 0.62, -0.26), Vector3.ZERO, Vector3.ONE, torso)
	_vent_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 1.5)
	for s in [-1.0, 1.0]:
		part(cyl(0.06, 0.07, 0.1, 8), mat_trim, Vector3(0.12 * s, 0.18, -0.28), Vector3.ZERO, Vector3.ONE, torso)
		var v := part(cyl(0.05, 0.0, 0.22, 8), _vent_mat, Vector3(0.12 * s, 0.04, -0.28), Vector3(180, 0, 0), Vector3.ONE, torso)
		_vents.append(v)
	# Tether spool on the right hip.
	_spool = pivot(Vector3(-0.31, 0.1, 0.02), torso)
	part(cyl(0.1, 0.1, 0.08, 10), mat_trim, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	part(torus(0.055, 0.09, 10), mat_tint, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, _spool)
	# Round helmet with a cream collar ring, a mirrored gold visor and a
	# little antenna.
	head = pivot(Vector3(0, 0.84, 0.01), torso)
	part(sphere(0.23, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.19, 0.24, 14), mat_tint, Vector3(0, -0.19, 0), Vector3.ZERO, Vector3(1, 0.4, 1), head)
	_visor_mat = DarkRelay.glow_mat(Color(1.0, 0.78, 0.35), 1.2)
	_visor_mat.metallic = 1.0
	_visor_mat.roughness = 0.12
	part(sphere(0.17, 10), _visor_mat, Vector3(0, 0.01, 0.11), Vector3.ZERO, Vector3(1.1, 0.75, 0.95), head)
	part(cyl(0.01, 0.01, 0.2, 6), mat_trim, Vector3(0.12, 0.25, -0.05), Vector3(0, 0, -12), Vector3.ONE, head)
	part(sphere(0.025, 6), mat_team, Vector3(0.14, 0.36, -0.05), Vector3.ZERO, Vector3.ONE, head)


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
	_visor_mat.emission_energy_multiplier = 1.0 + sin(time * 1.7) * 0.15 + cast * 1.5
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
