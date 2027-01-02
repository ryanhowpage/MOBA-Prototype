extends ChampionModel
## Goobler, Fighter: a debris-field wrangler in a scuffed, patched EVA suit.
## Burnt-orange plating over a dark undersuit, a cracked visor with a glowing
## seam, a tether-hook launcher strapped to the right forearm, and a frame of
## maneuvering jets on the back. Suit lights take the team color. The
## launcher's coil charges while an attack winds up and kicks on release.
## Each spell has its own hand-made pose: a step in, the launcher snapped out
## firing the grapple head, a hand at the helmet calling the pet (Q); a
## hunched crab flex with the jets blasting gold (W); one hand sweeping in to
## the chest on a blue-jet hop back (E); and a wide braced roar, arms flung
## down and back, shaking harder with the jets at full red burn (R).

var _suit: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _coil_mat: StandardMaterial3D
var _jet_mat: StandardMaterial3D
var _launcher: Node3D
var _hook: Node3D
var _jets: Array = []
var _bandana: Node3D
var _lasso: Node3D
var _antenna: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "spin"
	# Burnt-orange suit, matte and dented, with the team's glowing edge.
	_suit = DarkRelay.hull_mat(Color(0.62, 0.36, 0.2))
	_suit.roughness = 0.8
	_suit.metallic = 0.15
	DarkRelay.add_rim(_suit, team_color, 0.04, 2.0)
	mat_hull = _suit
	humanoid({"hip": 0.9, "hip_w": 0.16, "leg_w": 0.19, "torso_w": 0.56, "torso_h": 0.55, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.16, "arm_len": 0.6})
	stride = 0.5
	# A scuffed wrangler in a big suit: deep, puffing breaths, a wide
	# waddling stomp with the head bobbing, shifting his weight while he
	# waits. The launcher kicks him back; every spell starts with a hop.
	motion_style({
		"breath_rate": 2.3, "breath": 1.6, "sway_rate": 1.2, "sway": 1.7,
		"fidget": "shift", "fidget_every": 8.0, "fidget_len": 2.0,
		"bounce": 0.6, "hip_roll": 0.7, "swagger": 1.3, "nod": 0.4, "tilt": 0.7,
		"atk_lean": 0.4, "atk_twist": 0.2, "atk_recoil": 0.5, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.24,
	})
	arm_swing = 0.35
	# Heavy mag boots (soles resting on the floor) and ribbed joints in the
	# dark undersuit.
	for leg in [leg_l, leg_r]:
		part(box(0.24, 0.18, 0.34), mat_trim, Vector3(0, -0.795, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.25, 0.03, 0.35), mat_team, Vector3(0, -0.885, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(torus(0.09, 0.12, 12), mat_trim, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3(1, 0.6, 1), leg)
	for arm in [arm_l, arm_r]:
		part(torus(0.07, 0.1, 12), mat_trim, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3(1, 0.6, 1), arm)
	part(sphere(0.1, 10), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	# Patches: mismatched plates riveted over old damage.
	part(box(0.2, 0.16, 0.03), mat_trim, Vector3(-0.14, 0.4, 0.19), Vector3(0, 0, 8), Vector3.ONE, torso)
	part(box(0.14, 0.12, 0.03), mat_tint, Vector3(0.16, 0.24, 0.19), Vector3(0, 0, -12), Vector3.ONE, torso)
	for i in 3:
		part(box(0.05, 0.025, 0.02), mat_team, Vector3(0.1 + i * 0.05, 0.56, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.58, 0.04, 0.38), mat_team, Vector3(0, 0.18, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Tether-hook launcher on the right forearm: a barrel, a charge coil and
	# a three-pronged grapple head.
	_launcher = pivot(Vector3(0, -0.36, 0.06), arm_r)
	part(box(0.16, 0.26, 0.17), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _launcher)
	part(cyl(0.05, 0.05, 0.3, 10), mat_trim, Vector3(0, -0.08, 0.1), Vector3.ZERO, Vector3.ONE, _launcher)
	_coil_mat = DarkRelay.glow_mat(tint, 1.0)
	for i in 3:
		part(torus(0.045, 0.065, 10), _coil_mat, Vector3(0, 0.02 - i * 0.07, 0.1), Vector3.ZERO, Vector3(1, 0.5, 1), _launcher)
	_hook = pivot(Vector3(0, -0.25, 0.1), _launcher)
	for k in 3:
		part(prism(0.03, 0.1, 0.03), mat_tint, Vector3(0, -0.04, 0), Vector3(0, k * 120.0, 160), Vector3.ONE, _hook)
	# Maneuvering-jet frame on the back: a squat pack and four angled jets.
	part(box(0.44, 0.44, 0.2), _suit, Vector3(0, 0.44, -0.27), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.5, 0.05, 0.08), mat_trim, Vector3(0, 0.7, -0.33), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.5, 0.05, 0.08), mat_trim, Vector3(0, 0.2, -0.33), Vector3.ZERO, Vector3.ONE, torso)
	_jet_mat = DarkRelay.glow_mat(Color(1.0, 0.7, 0.35), 1.4)
	for sx in [-1.0, 1.0]:
		for sy in [0.0, 1.0]:
			var at := Vector3(0.27 * sx, 0.22 + sy * 0.46, -0.34)
			part(cyl(0.045, 0.055, 0.1, 8), mat_trim, at, Vector3(0, 0, 25 * sx), Vector3.ONE, torso)
			var j := part(cyl(0.04, 0.0, 0.18, 8), _jet_mat, at + Vector3(0.04 * sx, -0.11, 0), Vector3(180, 0, -25 * sx), Vector3.ONE, torso)
			_jets.append(j)
	# Boxy helmet with a cracked visor: a dark plate split by a glowing seam.
	head = pivot(Vector3(0, 0.85, 0.01), torso)
	part(box(0.42, 0.4, 0.42), _suit, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(torus(0.2, 0.27, 16), mat_trim, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(1, 0.45, 1), head)
	_visor_mat = DarkRelay.glow_mat(team_color.lerp(Color(0.2, 0.25, 0.3), 0.55), 0.8)
	_visor_mat.metallic = 0.8
	_visor_mat.roughness = 0.2
	part(box(0.34, 0.2, 0.04), _visor_mat, Vector3(0, 0.02, 0.21), Vector3.ZERO, Vector3.ONE, head)
	_crack_mat = DarkRelay.glow_mat(Color(1.0, 0.75, 0.45), 2.0)
	part(box(0.012, 0.16, 0.012), _crack_mat, Vector3(0.05, 0.03, 0.235), Vector3(0, 0, 28), Vector3.ONE, head)
	part(box(0.01, 0.08, 0.012), _crack_mat, Vector3(0.09, -0.03, 0.235), Vector3(0, 0, -40), Vector3.ONE, head)
	# A headlamp and a bent antenna.
	part(cyl(0.03, 0.03, 0.04, 8), mat_core, Vector3(-0.16, 0.16, 0.2), Vector3(90, 0, 0), Vector3.ONE, head)
	part(cyl(0.008, 0.008, 0.24, 6), mat_trim, Vector3(0.15, 0.3, -0.1), Vector3(10, 0, -25), Vector3.ONE, head)
	# What swings, for the sculpted body: the bandana's point on the chest, the
	# coil of tether at the left hip, the whip antenna on the helmet.
	_bandana = pivot(Vector3(0, 0.6, 0.235), torso)
	_lasso = pivot(Vector3(0.19, 0.1, 0.215), hips)
	_antenna = pivot(Vector3(0.19, 0.03, -0.09), head)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# The launcher comes up to aim while an attack winds up, and kicks on release.
	arm_r.rotation = Vector3(-windup_blend * 1.4 - attack_kick * 0.3 + step * 0.3, 0, -0.06)
	_coil_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 6.0
	_hook.position.y = -0.25 - attack_kick * 0.25
	head.rotation.z = 0.0
	if time > 0.0:
		# Hold level until the claw is clear. Only then does the forearm
		# lift against the recoil. Keep the launcher rigid on its mount.
		var elapsed := (1.0 - attack_kick) / (motion.atk_follow if motion != null else 4.0)
		var hold := 1.0 - ease01((elapsed - 0.13) / 0.13)
		var aim := maxf(ease01(windup_blend), hold)
		var kick := ease01((elapsed - 0.05) / 0.055) * (1.0 - ease01((elapsed - 0.11) / 0.10))
		var run := minf(stride_scale, 1.0)
		# Keep the launcher swing inside the elbow's bending range.
		arm_r.rotation = Vector3(-0.16 + (0.21 * sin(gait_phase) - 0.06) * run, 0.0, -0.12)
		torso.rotation.x -= 0.16 * kick
		hips.position.z -= 0.055 * kick
		_arm(arm_l, Vector3(-0.83 + 0.45 * kick, 0.0, 0.48 + 0.28 * kick), aim)
		var lag := sin(gait_phase - 0.77) * run
		var puff := sin(time * 2.3) * idle_weight()
		var shift := flourish()
		torso.rotation.z += 0.06 * lag
		head.rotation.y -= 0.38 * shift
		arm_l.rotation.z += (0.13 + 0.09 * puff + 0.37 * shift) * (1.0 - aim)
		arm_r.rotation.x -= (0.1 * puff + 0.36 * shift) * (1.0 - aim)
		_bandana.rotation = Vector3(-0.12 * run - 0.08 * puff, 0.0, 0.22 * lag + 0.28 * kick)
		_lasso.rotation = Vector3(-0.29 * lag * lag - 0.33 * kick, 0.0, 0.26 * lag + 0.09 * puff)
		_antenna.rotation = Vector3(0.16 * lag + 0.29 * kick, 0.0, -0.18 * lag - 0.34 * shift)
		_level_launcher(aim, 0.38 * kick)
	var jet := 0.5
	var jet_color := Color(1.0, 0.7, 0.35)
	var crack := 2.0
	var crack_color := Color(1.0, 0.75, 0.45)
	var jet_glow := 1.2
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		var load_up := ease01(t / 0.17)
		var beat := sin(PI * clampf((t - 0.12) / 0.44, 0.0, 1.0))
		var trail := sin(PI * clampf((t - 0.18) / 0.65, 0.0, 1.0))
		_bandana.rotation.x -= 0.36 * trail
		_lasso.rotation.z += 0.27 * trail
		_antenna.rotation.x += 0.31 * trail
		match cast_key:
			"Q":
				# Intercept Course: a step in and the launcher arm snaps out at
				# the target, firing the grapple head down the line, the other
				# hand at the helmet calling the pet in.
				var point := ease01(t / 0.15) * w
				var recoil := ease01((t - 0.29) / 0.09) * (1.0 - ease01((t - 0.39) / 0.22))
				_arm(arm_l, Vector3(-2.83, -0.24, -0.14), load_up * w)
				torso.rotation.y += 0.2 * point
				torso.rotation.x += (0.1 - 0.24 * recoil) * point
				head.rotation.y -= 0.21 * point
				leg_l.rotation.x -= 0.28 * point
				leg_r.rotation.x += 0.19 * point
				hips.position.y -= 0.034 * point
				_level_launcher(point, 0.32 * recoil)
				# The claw has 37 cm of line. Leave the tail inside the barrel.
				var fire := ease01((t - 0.12) / 0.08) * (1.0 - ease01((t - 0.3) / 0.28))
				_hook.position.y = lerpf(_hook.position.y, -0.58, fire)
				_coil_mat.emission_energy_multiplier += 6.0 * point
				jet_glow += 2.0 * point
			"W":
				# Solar Flare: hunched into a crab flex, arms bowed out and
				# down, head thrown up as the jets blast gold.
				var flex := load_up
				var shake := sin(time * 40.0) * 0.03 * flex
				_arm(arm_l, Vector3(-0.45, 0.0, 1.04 + 0.21 * beat + shake), flex * w)
				_arm(arm_r, Vector3(-0.45, 0.0, -1.04 - 0.21 * beat - shake), flex * w)
				torso.rotation.x += (0.27 + 0.14 * beat) * flex * w
				head.rotation.x -= 0.45 * flex * w
				hips.position.y -= (0.03 * flex * w) * (1.0 - move_blend)
				leg_l.rotation.z = 0.12 * flex * w
				leg_r.rotation.z = -0.12 * flex * w
				jet += 2.2 * flex * w
				jet_color = Color(1.0, 0.82, 0.25)
				jet_glow += 4.0 * w
			"E":
				# Docking Burn: the left hand sweeps from out wide back in to
				# his chest as he pops back a hop on blue jets.
				var sweep := ease01((t - 0.04) / 0.16)
				var hop := sin(PI * clampf(t / 0.48, 0.0, 1.0))
				_arm(arm_l, Vector3(lerpf(-1.3, -1.1, sweep), 0.0, lerpf(1.2, -0.72, sweep)), ease01(t / 0.08) * w)
				_arm(arm_r, Vector3(0.48, 0.0, -0.62), load_up * w)
				torso.rotation.y += lerpf(-0.32, 0.52, sweep) * load_up * w
				torso.rotation.x -= 0.15 * hop * w
				hips.position.y += 0.12 * hop * w
				hips.position.z -= 0.18 * hop * w
				jet += 1.2 * hop * w
				jet_color = Color(0.45, 0.8, 1.0)
				crack += 4.0 * w
				crack_color = Color(0.45, 0.8, 1.0)
				jet_glow += 2.0 * w
			"R":
				# Red Giant: drops into a wide brace, arms flung down and back,
				# head thrown back in a roar that shakes harder as it goes;
				# jets at full red burn and the visor crack glowing red.
				var brace := load_up
				var build := ease01((t - 0.1) / 0.7)
				var shake := sin(time * 45.0) * (0.01 + 0.04 * build) * brace
				_arm(arm_l, Vector3(0.75, 0.0, 0.98 + 0.22 * beat + shake * 3.0), brace * w)
				_arm(arm_r, Vector3(0.75, 0.0, -0.98 - 0.22 * beat - shake * 3.0), brace * w)
				hips.position.y += (absf(shake) * 0.5 - 0.05 * brace * (1.0 - move_blend)) * w
				leg_l.rotation.x -= 0.35 * brace * w
				leg_r.rotation.x += 0.35 * brace * w
				leg_l.rotation.z = 0.15 * brace * w
				leg_r.rotation.z = -0.15 * brace * w
				torso.rotation.x -= (0.27 + 0.13 * beat) * brace * w
				torso.rotation.z += shake * w
				head.rotation.x -= (0.35 + 0.15 * build) * brace * w
				jet += (2.0 + 1.5 * build) * brace * w
				jet_color = Color(1.0, 0.3, 0.2)
				crack += (3.0 + 4.0 * build) * w
				crack_color = Color(1.0, 0.3, 0.2)
				jet_glow += 5.0 * w
	# Shift flourish: the back jets give a trim puff to steady him.
	var trim := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	jet += 0.8 * trim
	jet_glow += 2.0 * trim
	# Keep the nozzles fixed. Drive the burn with light, not flame size.
	if time == 0.0:
		for j in _jets:
			j.scale = Vector3(1.0, jet, 1.0)
	else:
		jet_glow += 0.7 * (jet - 0.5)
		for j in _jets:
			j.visible = true
	_jet_mat.albedo_color = jet_color
	_jet_mat.emission = jet_color
	_jet_mat.emission_energy_multiplier = jet_glow
	_crack_mat.emission_energy_multiplier = crack + sin(time * 3.1) * 0.4
	_crack_mat.emission = crack_color
	if time > 0.0:
		_hook.rotation.y = time * 2.0 + 1.04 * windup_blend + 0.84 * attack_kick
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## Aim along the shot in model space, cancelling the suit's sway.
func _level_launcher(weight: float, rise: float) -> void:
	var chest := hips.basis * torso.basis
	var level := Basis(Vector3.RIGHT, -PI * 0.5 - rise)
	# Rounding can leave the arm just off a pure turn, and slerp then starts from no turn at all.
	arm_r.basis = arm_r.basis.orthonormalized().slerp((chest.inverse() * level).orthonormalized(), weight)


## Death: the launcher misfires, the grapple head jerks out on its line and
## reels back, and the back jets sputter and die.
func _death_extra(d: float) -> void:
	var drop := sin(PI * clampf(d / 0.6, 0.0, 1.0))
	var dangle := sin(d * 14.0) * 0.06 * (1.0 - ease01((d - 0.5) / 0.4))
	_hook.position.y = -0.25 - 0.2 * drop + dangle
	var sputter := 1.0 if fmod(d * 9.0, 1.0) < 0.5 else 0.35
	var fade := 1.0 - ease01((d - 0.2) / 0.5)
	_jet_mat.emission_energy_multiplier = 2.7 * sputter * fade
	_crack_mat.emission_energy_multiplier *= fade
	_coil_mat.emission_energy_multiplier *= fade
	for j in _jets:
		j.visible = fade > 0.0
	_hook.rotation.y = sin(d * 16.0) * fade
	var settle := ease01((d - 0.12) / 0.6)
	_antenna.rotation = _antenna.rotation.lerp(Vector3(0.25, 0.0, -0.47 * death_side), settle)
	_bandana.rotation = _bandana.rotation.lerp(Vector3(-0.3, 0.0, 0.52 * death_side), settle)
	_lasso.rotation = _lasso.rotation.lerp(Vector3(-0.52, 0.0, 0.46 * death_side), settle)
	hips.position.y = lerpf(hips.position.y, hip_height - 0.2, settle)
	torso.rotation = torso.rotation.lerp(Vector3(0.16, 0.0, 0.0), settle)
	head.rotation = head.rotation.lerp(Vector3(0.11, 0.0, 0.16 * death_side), settle)


## Swing the salvage hook up like a trophy, then give the visor a proud little nod.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var heave := ease01((t - 0.13) / 0.32)
	var catch_hook := sin(PI * ease01((t - 0.37) / 0.24))
	var nod := sin(PI * ease01((t - 0.56) / 0.33))
	var breath := 0.035 * sin(6.0 * t)
	leg_l.rotation.z += 0.33 * w
	leg_r.rotation.z -= 0.29 * w
	leg_r.rotation.x -= 0.19 * w
	hips.position.y -= 0.052 * w * w
	torso.rotation.x += (0.32 - 0.47 * heave + breath) * w
	torso.rotation.z += (0.17 - 0.31 * heave) * w
	head.rotation.y -= (0.39 * heave - 0.31 * nod) * w
	head.rotation.x += (0.23 * nod - 0.14 * heave) * w
	_arm(arm_r, Vector3(-0.61 - 2.15 * heave - 0.14 * catch_hook, 0.0, -0.66 + breath), w)
	_arm(arm_l, Vector3(-0.72 + 0.94 * heave, 0.0, 0.81 - 0.42 * heave), w)
	_hook.position.y -= 0.12 * catch_hook * w
	_bandana.rotation.z += (0.46 * catch_hook - 0.17 * nod) * w
	_antenna.rotation.x += (0.44 * catch_hook - 0.23 * nod) * w
	_lasso.rotation.z -= 0.32 * sin(PI * heave) * w
