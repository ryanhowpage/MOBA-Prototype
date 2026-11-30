extends ChampionModel
## Coil, Fighter: a heavy brawler with oversized magnetic gauntlets wrapped in
## stacked cobalt coil rings, a live arc of force jumping between the fists,
## and scrap stuck to the armor. Punches alternate fists; a cast claps the
## gauntlets together and the arc blazes.

var _arc: MeshInstance3D
var _arc_mat: StandardMaterial3D
var _coil_mat: StandardMaterial3D
var _punch_left := false


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"E": "uppercut:r", "R": "raise"}
	custom_casts = ["Q", "W"]
	death_style = "crumple"
	death_side = -1.0
	humanoid({"hip": 0.88, "hip_w": 0.16, "leg_w": 0.18, "torso_w": 0.6, "torso_h": 0.55, "torso_d": 0.36, "head_r": 0.14, "arm_w": 0.15, "arm_len": 0.5})
	lean = 0.22
	head.position += Vector3(0, -0.04, 0.04)
	part(box(0.18, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(box(0.26, 0.2, 0.4), mat_hull, Vector3(0.3 * s, 0.68, 0), Vector3(0, 0, -15 * s), Vector3.ONE, torso)
	part(box(0.62, 0.05, 0.37), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Scrap stuck to the armor.
	part(box(0.1, 0.06, 0.04), mat_trim, Vector3(0.12, 0.52, 0.19), Vector3(0, 0, 25), Vector3.ONE, torso)
	part(box(0.07, 0.09, 0.04), mat_trim, Vector3(-0.15, 0.42, 0.19), Vector3(0, 0, -15), Vector3.ONE, torso)
	_coil_mat = DarkRelay.glow_mat(tint, 1.4)
	for hand in [hand_l, hand_r]:
		part(box(0.3, 0.3, 0.32), mat_hull, Vector3(0, -0.1, 0.02), Vector3.ZERO, Vector3.ONE, hand)
		for i in 3:
			part(torus(0.12, 0.16, 12), _coil_mat, Vector3(0, 0.12 + i * 0.11, 0), Vector3.ZERO, Vector3(1, 0.6, 1), hand)
	_arc_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.5), 3.0)
	_arc = part(box(1.0, 0.03, 0.03), _arc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self)


func on_attack() -> void:
	super.on_attack()
	_punch_left = not _punch_left


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Fists held low and forward, ready.
	arm_l.rotation = Vector3(-0.7 - step * 0.2, 0, 0.25)
	arm_r.rotation = Vector3(-0.7 + step * 0.2, 0, -0.25)
	var punch := -windup_blend * 0.3 - attack_kick * 0.9
	if _punch_left:
		arm_l.rotation.x += punch
	else:
		arm_r.rotation.x += punch
	# Each spell has its own pose, played over the cast pulse (t runs 0 to 1).
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	if cast_pulse > 0.0 and cast_key == "Q":
		# Magnet Spin: arms flung out wide, the body whirls one full turn,
		# fast at first and easing out, leaning into the spin.
		hips.rotation.y += TAU * ease01(t * 1.6)
		arm_l.rotation = Vector3(-1.35 * env, 0, 1.25 * env)
		arm_r.rotation = Vector3(-1.35 * env, 0, -1.25 * env)
		torso.rotation.z += 0.18 * env
		torso.rotation.x -= 0.1 * env
	elif cast_pulse > 0.0 and cast_key == "W":
		# Polar Slam: both gauntlets hoisted overhead for the wind-up (the
		# first quarter second), then driven down into the floor with a
		# crouch, held while the shield settles.
		# The pulse lasts about 0.45 s, so t = 0.55 is the 0.25 s landing.
		var up := ease01(t * 2.2)
		var down := ease01((t - 0.5) * 7.0)
		var arm_x := lerpf(lerpf(0.0, -2.9, up), -0.9, down)
		arm_l.rotation = Vector3(arm_x * env - (1.0 - env) * 0.7, 0, 0.18)
		arm_r.rotation = Vector3(arm_x * env - (1.0 - env) * 0.7, 0, -0.18)
		torso.rotation.x += (lerpf(-0.25 * up, 0.55, down)) * env
		hips.position.y -= 0.16 * down * env
	else:
		var clap := ease01(cast_pulse * 1.5)
		arm_l.rotation.z -= clap * 0.45
		arm_r.rotation.z += clap * 0.45
		arm_l.rotation.x -= clap * 0.5
		arm_r.rotation.x -= clap * 0.5
	_arc_mat.emission_energy_multiplier = 1.5 + windup_blend * 2.0 + cast_pulse * 5.0 + absf(sin(time * 23.0)) * 1.5
	_coil_mat.emission_energy_multiplier = 1.2 + cast_pulse * 3.0
	# Stretch the arc between the fists.
	if not is_inside_tree():
		return
	var a := hand_l.global_position
	var b := hand_r.global_position
	var mid := (a + b) * 0.5 + Vector3(0, -0.1, 0)
	_arc.global_position = mid
	var flat := b - a
	var span := flat.length()
	if span > 0.01:
		_arc.look_at_from_position(mid, b + Vector3(0, -0.1, 0), Vector3.UP)
		_arc.rotate_object_local(Vector3.UP, PI * 0.5)
	_arc.scale = Vector3(span, 1.0 + sin(time * 50.0) * 0.5, 1.0)
