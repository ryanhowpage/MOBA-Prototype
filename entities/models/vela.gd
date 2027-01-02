extends ChampionModel
## Vela, Marksman: a slim Halcyon gunner with two folding light-sails on a
## back rig (pale-blue foil with sun-gold seams), a long rifle with a
## sail-shaped stock, and a navigator's cap with goggles. The sails angle
## wider the faster she runs, spread fully when Full Sail is ready, and blaze
## gold through Solar Sail. Each spell has its own hand-made pose:
##   Q Sail Shot: a hard recoil, rifle kicking high as she rocks back onto
##                her rear foot, both sails snapping forward with the shot.
##   W Unfurl: stands tall, rifle brought up vertical at port arms, left arm
##             thrown wide, the sails opening wider than they ever do.
##   E Tack: leans hard into a turn, legs crossing, rifle swung low across
##           her hips, one sail swinging round across her front.
##   R Solar Sail: drops to one knee and raises the rifle overhead in both
##                 hands like a mast, sails spread full and tipped to the sun.
## Death: the sails fold and drift down over her.

var _sails: Array[Node3D] = []
var _sail_mats: Array[StandardMaterial3D] = []
var _seam_mat: StandardMaterial3D
var _rifle: Node3D
var _goggle_mat: StandardMaterial3D
var _ribbons: Node3D  # the two ribbon tails at the back of her cap
var _sextant: Node3D  # the brass sextant on her right hip

const FOIL := Color("A6E4FF")
const GOLD := Color("F2C14E")


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.86, "hip_w": 0.11, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.48, "torso_d": 0.2, "head_r": 0.14, "arm_w": 0.085, "arm_len": 0.54})
	# Motion: a sailor's springy, rolling step, quick to turn; now and then she
	# squares up proud and lets the sails swell open behind her. The rifle kicks
	# her back; every spell rocks her back with it.
	motion_style({
		"breath_rate": 2.6, "breath": 1.0, "sway_rate": 1.3, "sway": 1.3,
		"fidget": "chest", "fidget_every": 7.0, "fidget_len": 1.8,
		"bounce": 0.4, "hip_roll": 0.4, "nod": 0.2, "crouch": 0.1, "tilt": 0.1,
		"atk_twist": -0.1, "atk_recoil": 1.2, "atk_follow": 5.2,
		"cast_snap": 2.7, "cast_accent": "recoil", "cast_amp": 0.38,
	})
	# Navigator's cap with a short brim, goggles pushed up on it.
	part(cyl(0.15, 0.15, 0.07, 14), mat_trim, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.22, 0.02, 0.1), mat_trim, Vector3(0, 0.07, 0.13), Vector3(-8, 0, 0), Vector3.ONE, head)
	_goggle_mat = DarkRelay.glow_mat(FOIL, 1.6)
	for side in [-1.0, 1.0]:
		part(cyl(0.035, 0.035, 0.03, 10), _goggle_mat, Vector3(0.05 * side, 0.13, 0.12), Vector3(80, 0, 0), Vector3.ONE, head)
	part(box(0.34, 0.035, 0.21), mat_team, Vector3(0, 0.24, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Back rig: a mast block and two sails hinged at the shoulders.
	part(box(0.16, 0.42, 0.06), mat_hull, Vector3(0, 0.42, -0.14), Vector3.ZERO, Vector3.ONE, torso)
	_seam_mat = DarkRelay.glow_mat(GOLD, 1.8)
	for side in [-1.0, 1.0]:
		var hinge := pivot(Vector3(0.06 * side, 0.6, -0.17), torso)
		var mat := DarkRelay.glow_mat(FOIL, 0.9)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(FOIL, 0.75)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		# The sail: a thin triangle reaching up and out, with a gold leech seam.
		part(prism(0.55, 0.8, 0.012), mat, Vector3(0.24 * side, 0.12, 0), Vector3(0, 0, -28 * side), Vector3.ONE, hinge)
		# A gold rim: the same triangle a little larger, just behind the foil.
		part(prism(0.55, 0.8, 0.006), _seam_mat, Vector3(0.24 * side, 0.12, -0.012), Vector3(0, 0, -28 * side), Vector3(1.07, 1.05, 1), hinge)
		_sails.append(hinge)
		_sail_mats.append(mat)
	# Long rifle with a sail-shaped stock, held in the right hand.
	_rifle = pivot(Vector3(0, -0.04, 0.05), hand_r)
	part(box(0.05, 0.06, 0.62), mat_hull, Vector3(0, 0, 0.22), Vector3.ZERO, Vector3.ONE, _rifle)
	part(cyl(0.018, 0.018, 0.3, 8), mat_trim, Vector3(0, 0.02, 0.66), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(prism(0.12, 0.16, 0.04), mat_tint, Vector3(0, -0.04, -0.12), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(box(0.055, 0.015, 0.4), _seam_mat, Vector3(0, 0.04, 0.24), Vector3.ZERO, Vector3.ONE, _rifle)
	# Pivots for the sculpted mesh only, so they come after every part.
	_ribbons = pivot(Vector3(0, 0.05, -0.155), head)
	_sextant = pivot(Vector3(-0.185, 0.1, 0.045), hips)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var ready: bool = champ != null and champ.get("vela_sail_ready") == true
	var solar: bool = champ != null and champ.get("vela_solar_stacks") != null and champ.get("timed_stats") is Dictionary \
			and (champ.timed_stats.has("solar_sail") or champ.vela_remote_solar)
	# Sails open with speed; fully spread when Full Sail is ready.
	var spread := clampf(0.25 + move_blend * 0.45 + (0.35 if ready else 0.0) + cast_pulse * 0.3, 0.0, 1.0)
	# Idle flourish (chest): she squares up and the sails swell open wide
	# behind her, catching a gust.
	var fw := flourish()
	spread = minf(spread + 0.45 * fw, 1.0)
	for i in _sails.size():
		var side := -1.0 if i == 0 else 1.0
		_sails[i].rotation = Vector3(-0.15 - move_blend * 0.25, 0.35 * side * spread, -0.5 * side * spread + sin(time * 2.2 + i) * 0.03)
		var m := _sail_mats[i]
		m.albedo_color = Color(GOLD if solar else FOIL, 0.8)
		m.emission = GOLD if solar else FOIL
		m.emission_energy_multiplier = 0.7 + (1.6 if solar else 0.0) + (0.6 if ready else 0.0) + cast_pulse * 1.5
	_seam_mat.emission_energy_multiplier = 1.4 + (1.2 if ready else 0.0) + (1.5 if solar else 0.0)
	# Right hand holds the stock. Left hand tensions the sail line.
	arm_r.rotation = Vector3(-1.35, 0, -0.05)
	arm_l.rotation = Vector3(-1.2 - windup_blend * 0.1, 0, 0.45)
	# Keep the barrel level and pointing ahead while the arm is raised.
	_rifle.rotation.x = 1.4
	if time > 0.0:
		# Hold the shot for 50 ms, then lift the whole arm with the grip.
		var elapsed := (1.0 - attack_kick) / (motion.atk_follow if motion != null else 4.0)
		var recoil := ease01((elapsed - 0.05) / 0.045) * (1.0 - ease01((elapsed - 0.095) / 0.097))
		arm_r.rotation = Vector3(-1.4 - torso.rotation.x - 0.045 * move_blend - 0.39 * recoil - 0.12 * windup_blend,
				-torso.rotation.y - hips.rotation.y, 0.0)
		arm_l.rotation.x += 0.45 * recoil
		arm_l.rotation.z -= 0.18 * windup_blend
		_sails[0].rotation.x += 0.29 * recoil
		_sails[1].rotation.x += 0.22 * recoil
		var swell := sin(time * 2.2) * 0.09 + step * 0.14
		_sails[0].rotation.z += swell
		_sails[1].rotation.z -= 0.8 * swell
		arm_l.rotation.z += swell + 0.16 * move_blend
	if cast_pulse > 0.0:
		_cast_pose()
	if time > 0.0:
		var live := 1.0 - ease01(death_t / 0.6) if dying else 1.0
		var gust := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
		var trail := sin(gait_phase - 0.74) * stride_scale
		_sextant.rotation = Vector3(-0.29 * trail + 0.32 * attack_kick, 0, 0.1 * sin(time * 2.5) + 0.35 * gust) * live
		# Stream to one side of the mast and flex as the sails load.
		var stream := Vector3(-0.29 + 0.03 * move_blend + 0.03 * gust, 0.06, -1.08 + 0.06 * sin(time * 3.6) * live)
		_ribbons.basis = head.basis.inverse() * Basis.from_euler(stream)


## The ability poses, over the walk and idle. The rifle's barrel runs along
## the hand's +Z, so its pitch is arm.x + rifle.x: about 0 is level ahead,
## -PI/2 points straight up. Sail hinges: +x tips the sail forward, y/z
## spread it (mirrored by `side`).
func _cast_pose() -> void:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Sail Shot: the recoil kicks the rifle high and rocks her back
			# onto her rear foot; both sails snap forward with the shot.
			# The kick waits until the shot is out of the barrel.
			var kick := ease01((t - 0.225) / 0.105) * (1.0 - ease01((t - 0.34) / 0.4))
			arm_r.rotation.x -= 0.61 * kick * w
			arm_l.rotation.x += 0.55 * kick * w
			torso.rotation.x -= 0.25 * kick * w
			head.rotation.x += 0.15 * kick * w
			leg_r.rotation.x += 0.35 * w
			leg_l.rotation.x -= 0.15 * w
			for s in _sails:
				s.rotation.x += 0.7 * kick * w
		"W":
			# Unfurl: stands tall, the rifle brought up vertical at port arms
			# and the left arm thrown wide; the sails open wider than ever.
			var open := ease01(t / 0.28)
			_arm(arm_r, Vector3(-2.79, 0.0, -0.17), open * w)
			_arm(arm_l, Vector3(-0.2, 0.0, 1.35), open * w)
			torso.rotation.x -= 0.15 * open * w
			head.rotation.x -= 0.14 * open * w
			hips.position.y += 0.03 * open * w
			for i in _sails.size():
				var side := -1.0 if i == 0 else 1.0
				_sails[i].rotation = _sails[i].rotation.lerp(Vector3(-0.3, 0.45 * side, -0.95 * side), open * w)
		"E":
			# Tack: leans hard into the turn, hips swung out, legs crossing;
			# the rifle carried low across her hips, the left arm out for
			# balance and the right sail swinging round across her front.
			var lean := ease01(t / 0.22)
			torso.rotation.z += 0.35 * lean * w
			hips.rotation.y += 0.5 * lean * w
			hips.position.x += 0.08 * lean * w
			head.rotation.z -= 0.2 * lean * w
			leg_r.rotation.z = 0.2 * lean * w
			leg_l.rotation.z = 0.12 * lean * w
			_arm(arm_r, Vector3(-1.03, 0.34, 0.25), lean * w)
			_arm(arm_l, Vector3(-0.4, 0.0, 1.1), lean * w)
			_sails[0].rotation.y += 0.9 * lean * w
			_sails[0].rotation.x += 0.4 * lean * w
			_sails[1].rotation.z -= 0.3 * lean * w
		"R":
			# Solar Sail: drops to one knee and raises the rifle overhead in
			# her right hand, the left hauling the line; the sails spread full and tip
			# forward to catch the sun, her head tilted up to it.
			var rise := ease01(t / 0.27)
			hips.position.y -= 0.34 * rise * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.0, rise * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.95, rise * w)
			_arm(arm_r, Vector3(-2.95, 0.0, 0.22), rise * w)
			_arm(arm_l, Vector3(-2.28, 0.0, 0.72), rise * w)
			torso.rotation.x -= 0.12 * rise * w
			head.rotation.x -= 0.2 * rise * w
			for i in _sails.size():
				var side := -1.0 if i == 0 else 1.0
				_sails[i].rotation = _sails[i].rotation.lerp(Vector3(0.25, 0.55 * side, -1.15 * side), rise * w)
			for m in _sail_mats:
				m.emission_energy_multiplier += 2.0 * rise * w


func _death_extra(d: float) -> void:
	# The sails fold down over her.
	for i in _sails.size():
		var side := -1.0 if i == 0 else 1.0
		_sails[i].rotation = Vector3(-0.15 + ease01((d - i * 0.09) / 0.82) * 1.6, 0.1 * side, -0.2 * side * (1.0 - d))


## Lean into the wind, throw the sails open and shade her eyes to scout ahead.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var tack := smoothstep(0.09, 0.39, t)
	var scan := smoothstep(0.22, 0.56, t)
	var wind := sin(5.0 * t)
	var step := 0.37 * w
	leg_l.rotation.z += step
	leg_r.rotation.z -= step
	leg_l.rotation.x -= 0.22 * w
	leg_r.rotation.x += 0.22 * w
	hips.position.y -= hip_height * (1.0 - cos(step) * cos(0.22 * w))
	hips.rotation.y -= 0.29 * tack * w
	torso.rotation.z += (0.21 * tack + 0.02 * wind) * w
	torso.rotation.x += (0.26 - 0.22 * tack) * w
	head.rotation.y += (0.57 * scan - 0.13 * smoothstep(0.61, 1.18, t)) * w
	_arm(arm_l, Vector3(-1.2 - 1.29 * scan, -0.32 * scan, 0.63 - 0.76 * scan), w)
	_arm(arm_r, Vector3(-0.91 + 0.44 * tack, 0.0, -0.3 - 0.73 * tack), w)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var fill := smoothstep(0.14, 0.48, t - 0.07 * i)
		var fan := 1.32 - 0.24 * smoothstep(0.52, 0.78, t) + 0.04 * wind
		_sails[i].rotation = _sails[i].rotation.lerp(Vector3(-0.22, 0.21 * side, -fan * side), fill * w)
	_ribbons.rotation.z += (0.74 * scan + 0.09 * wind) * w
	_seam_mat.emission_energy_multiplier += 2.1 * scan * w
