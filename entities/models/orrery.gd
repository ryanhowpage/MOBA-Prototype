extends ChampionModel
## Orrery, Enchanter: a clockwork model of the home system. A brass-jointed
## figure in dark periwinkle plating with a gear halo turning behind her head,
## a glowing sun in her chest and three small planets on thin brass arms that
## orbit her at different speeds. Each spell has its own pose: a bow and a
## two-handed lift that sets a planet on an ally's orbit (Q), both arms
## pointing forward as the planets line up (W), a winding twist of the body
## that spins them up (E), and arms flung wide as the full system unfolds (R).

var _gear: Node3D
var _planets: Array[Node3D] = []
var _sun_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _phase := [0.0, 2.1, 4.2]
## Pivots of the sculpted mesh: the winding key in her back (turns round its
## own Z axis), the hoop skirt and the school bell on her belt (both swing).
var _key: Node3D
var _hoops: Node3D
var _bell: Node3D


func _build() -> void:
	acts_entrance = true
	# Each ability has its own pose in _pose() (by cast_key), and the death
	# its own fall (ChampionModel death styles) with a flourish below.
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	var plate := DarkRelay.hull_mat(Color(0.22, 0.24, 0.38))
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	humanoid({"hip": 0.97, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.4, "torso_h": 0.52, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.09})
	# Motion: clockwork poise, a quick shallow tick of a breath and a stately
	# rolling step; now and then she cocks her head, gear halo tipping, to check
	# her own alignment. Every spell winds her up through the hips.
	motion_style({
		"breath_rate": 2.8, "breath": 0.6, "sway_rate": 1.4, "sway": 0.5,
		"fidget": "tilt", "fidget_every": 7.5, "fidget_len": 1.5,
		"bounce": 0.1, "hip_roll": 0.5, "swagger": 0.6, "nod": 0.4, "tilt": 0.3,
		"atk_lean": 0.2, "atk_twist": 0.3, "atk_recoil": 0.1, "atk_follow": 4.5,
		"cast_snap": 2.3, "cast_accent": "twist", "cast_amp": 0.18,
	})
	stride = 0.46
	arm_swing = 0.28
	var brass := DarkRelay.hull_mat(Color(0.62, 0.48, 0.22))
	brass.metallic = 0.8
	brass.roughness = 0.3
	# Face dial and the gear halo.
	part(cyl(0.05, 0.05, 0.04, 8), mat_core, Vector3(0, 0.02, 0.14), Vector3(90, 0, 0), Vector3.ONE, head)
	part(box(0.006, 0.05, 0.01), brass, Vector3(0, 0.035, 0.165), Vector3.ZERO, Vector3.ONE, head)
	_gear = pivot(Vector3(0, 0.06, -0.17), head)
	part(torus(0.2, 0.26, 16), brass, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.4, 1), _gear)
	for i in 10:
		var a := TAU * i / 10.0
		part(box(0.06, 0.07, 0.03), brass, Vector3(sin(a) * 0.28, cos(a) * 0.28, 0), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, _gear)
	# Brass ball joints at hips and shoulders.
	for j in [leg_l, leg_r, arm_l, arm_r]:
		part(sphere(0.07, 8), brass, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, j)
	for leg in [leg_l, leg_r]:
		part(torus(0.06, 0.09, 10), brass, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(1, 0.5, 1), leg)
	# The chest sun in a brass ring.
	part(cyl(0.11, 0.11, 0.05, 14), brass, Vector3(0, 0.48, 0.13), Vector3(90, 0, 0), Vector3.ONE, torso)
	_sun_mat = DarkRelay.glow_mat(Color(1.0, 0.82, 0.45), 2.5)
	part(sphere(0.07, 10), _sun_mat, Vector3(0, 0.48, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.41, 0.04, 0.26), mat_team, Vector3(0, 0.28, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.04, 0.2, 0.02), DarkRelay.glow_mat(tint, 1.3), Vector3(0, 0.28, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	_hand_mat = DarkRelay.glow_mat(tint.lightened(0.2), 1.0)
	part(sphere(0.065, 8), _hand_mat, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	part(sphere(0.06, 8), brass, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	# Three planets on brass arms at different heights.
	var cols := [tint.lightened(0.15), Color(1.0, 0.7, 0.45), tint.lerp(Color(0.78, 0.6, 1.0), 0.6)]
	for i in 3:
		var o := pivot(Vector3(0, 1.15 + i * 0.22, 0))
		var r := 0.6 + i * 0.17
		part(box(0.012, 0.012, r), brass, Vector3(0, 0, r * 0.5), Vector3.ZERO, Vector3.ONE, o)
		part(sphere(0.1 - i * 0.015, 10), DarkRelay.glow_mat(cols[i], 1.8), Vector3(0, 0, r), Vector3.ZERO, Vector3.ONE, o)
		if i == 1:
			part(torus(0.12, 0.15, 14), brass, Vector3(0, 0, r), Vector3(20, 0, 0), Vector3(1, 0.3, 1), o)
		_planets.append(o)
	# Last, so the nodes above keep their numbers.
	_key = pivot(Vector3(0, 0.40, -0.17), torso)
	_hoops = pivot(Vector3(0, 0.02, 0), hips)
	_bell = pivot(Vector3(0.155, -0.03, 0.135), hips)


## Wind the key, then tick the worlds into a staircase above the open palm.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var wind := smoothstep(0.1, 0.34, t)
	var open := smoothstep(0.25, 0.53, t)
	var chime := open - smoothstep(0.48, 0.71, t)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.31, 0, 0.14), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.17, 0, -0.29), w)
	hips.position.y -= hip_height * (1.0 - cos(0.34 * w))
	torso.rotation += Vector3(0.23 - 0.35 * open, -0.38 * wind + 0.69 * open, -0.11 * open) * w
	head.rotation += Vector3(-0.21, 0.24, 0.2) * open * w
	_arm(arm_l, Vector3(-1.24 + 0.89 * open, 0, -0.24 + 1.42 * open), w)
	_arm(arm_r, Vector3(-0.55 - 0.78 * wind, 0.87 * wind, -0.19), w)
	_key.rotation.z -= 2.1 * wind * w
	_gear.rotation.z += (1.57 * open + 0.22 * chime) * w
	_bell.rotation.x += 0.62 * chime * w
	for i in _planets.size():
		var tick := smoothstep(0.15 + i * 0.1, 0.39 + i * 0.1, t)
		var rate := 1.3 - i * 0.35
		var start := 2.1 * i + (time - t) * rate
		var turn := angle_difference(start, 1.19 + i * 0.13) - t * rate
		_planets[i].rotation.y += turn * tick * w
		# Pivot the brass arms from their sockets, including the last frame at zero.
		_planets[i].rotation.x = -(0.09 + 0.15 * i + 0.03 * sin(5.0 * t + i)) * tick * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	if dying:
		# Retain the last live clock reading, even after death_t reaches one.
		# Start the crumple from the last live arm poses, including mid-cast.
		arm_l.rotation = _phase[1]
		arm_r.rotation = _phase[2]
		return
	_phase[0] = time
	arm_l.rotation = Vector3(-0.6, 0, 0.35)
	var run := minf(stride_scale, 1.0)
	var rise := ease01(time / 0.3)
	var fw := ease01(flourish())
	var swing := sin(gait_phase - 0.54) * run
	var check := sin(time * 1.4) * idle_weight()
	var draw := windup_blend * (1.0 - ease01(attack_kick / 0.22))
	var fire := ease01(attack_kick / 0.84)
	var recoil := sin(PI * attack_kick)
	if time > 0.0:
		# Raise the orb to the dial for inspection, keeping the waist centered.
		torso.rotation.y += 0.17 * check - 0.29 * fw + 0.12 * swing
		head.rotation.y += -0.27 * check - 0.44 * fw
		head.rotation.x += 0.19 * fw
		arm_l.rotation.x += 0.36 * swing - 0.18 * check
		arm_r.rotation.x -= (0.61 * idle_weight() + 0.28 * run + 0.09 * check) * rise
		arm_r.rotation.z -= 0.26 * rise
		_arm(arm_r, Vector3(-1.92, 0.28, -0.11), fw)
		_arm(arm_l, Vector3(-0.26, 0, 0.85), fw)
		# The shoulder draws back, the orb strikes, then the other arm catches up.
		hips.rotation.y -= 0.18 * draw
		torso.rotation.y += -0.38 * draw + 0.33 * fire
		head.rotation.y += 0.38 * draw - 0.27 * fire
		torso.rotation.x += 0.15 * fire - 0.09 * recoil
		_arm(arm_r, Vector3(-2.24, -0.45, -0.79), draw)
		_arm(arm_l, Vector3(-1.14, 0, 0.54), draw)
		_arm(arm_r, Vector3(-1.72 - 0.2 * recoil, -0.24, -0.06), fire)
		_arm(arm_l, Vector3(0.4, 0.0, 0.96), fire)
		var lag := sin(TAU * cast_pulse) * cast_env() + recoil
		_key.rotation.z = -time * 0.52 + 0.16 * sin(time * 3.1) - 0.7 * draw + 0.38 * lag
		_hoops.rotation = Vector3(0.056 * swing, 0.08 * check - 0.13 * lag, 0.043 * swing)
		_bell.rotation = Vector3(-0.42 * swing - 0.38 * lag, 0, 0.14 * check + 0.28 * fw)
	_hand_mat.emission_energy_multiplier = 1.0 + draw * 3.5 + fire * 4.5
	var t := cast_t()
	var env := ease01(t / 0.12) * cast_env()
	var extra := 0.0
	var align := 0.0
	var sun := 2.5
	var reach := 0.0
	var spread := 0.0
	_gear.rotation.x = 0.35 * fw
	if cast_pulse > 0.0:
		match cast_key:
			"Q":
				var lift := ease01((t - 0.055) / 0.145)
				var offer := sin(PI * t) * env
				torso.rotation.x += (0.32 - 0.45 * lift) * env
				torso.rotation.z += 0.16 * offer
				head.rotation.x += (0.26 - 0.49 * lift) * env
				_arm(arm_l, Vector3(lerpf(-0.77, -2.56, lift), 0, -0.19 + 0.61 * offer), env)
				_arm(arm_r, Vector3(lerpf(-0.7, -2.32, lift), 0, 0.19 - 0.49 * offer), env)
				_gear.rotation.x -= 0.34 * lift * env
				reach = 0.55 * lift * env
			"W":
				align = ease01(t / 0.18) * cast_env()
				_arm(arm_l, Vector3(-1.7, 0, -0.17), align)
				_arm(arm_r, Vector3(-1.7, 0, 0.17), align)
				torso.rotation.y = lerpf(torso.rotation.y, 0.0, env)
				torso.rotation.x += 0.13 * env
				head.rotation.x -= 0.13 * env
				sun += 2.0 * align
			"E":
				var wind := sin(TAU * t) * env
				torso.rotation.y += 0.83 * wind
				hips.rotation.y -= 0.24 * wind
				head.rotation.y -= 0.49 * wind
				_arm(arm_l, Vector3(-0.92 + 0.78 * wind, 0, 1.11), env)
				_arm(arm_r, Vector3(-0.92 - 0.78 * wind, 0, -1.11), env)
				extra = TAU * ease01(t)
				_key.rotation.z -= extra
			"R":
				spread = ease01(t / 0.19) * cast_env()
				var fan := 1.51 + 0.43 * sin(PI * t)
				_arm(arm_l, Vector3(-0.25, 0, fan), spread)
				_arm(arm_r, Vector3(-0.25, 0, -fan), spread)
				head.rotation.x -= 0.24 * spread
				hips.position.y -= 0.05 * sin(PI * t) * env
				_gear.rotation.x -= 0.51 * spread
				extra = TAU * ease01(t)
				sun += 5.0 * spread
	_gear.rotation.z = time * 0.7 + extra + 0.41 * recoil
	for i in _planets.size():
		var rate: float = 1.3 - i * 0.35
		var orbit := 2.1 * i + time * rate + extra
		if align > 0.0:
			# Choose the same winding at both ends, even when crossing PI.
			var start := orbit - t * cast_len * rate
			orbit = lerpf(orbit, roundf(start / TAU) * TAU, align)
		_planets[i].rotation.y = orbit
		var length: float = 1.0 + 0.48 * spread + 0.12 * i * align
		if i == 0:
			length += reach
		_planets[i].scale = Vector3(1, 1, length)
		_planets[i].position.y = 1.15 + i * 0.22 + 0.06 * (i + 1) * fw + 0.17 * (i - 1) * spread + 0.24 * reach
	_phase[1] = arm_l.rotation
	_phase[2] = arm_r.rotation
	_sun_mat.emission_energy_multiplier = sun + sin(time * 1.5) * 0.4
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## Let the spring run down, then fold the three arms one after another.
func _death_extra(d: float) -> void:
	var stop := minf(d / 0.72, 1.0)
	var coast := DEATH_TIME * 0.72 * stop * (1.0 - 0.5 * stop)
	var settle := ease01(d / 0.47)
	hips.position.y = lerpf(hips.position.y, hip_height * 0.30, settle)
	_gear.rotation.x = -0.42 * settle
	_gear.rotation.z = _phase[0] * 0.7 + coast * 0.7
	_key.rotation.z = -_phase[0] * 0.52 + 0.16 * sin(_phase[0] * 3.1) - coast * 2.6
	_hoops.rotation = Vector3(-0.08 * settle, 0, 0.04 * settle)
	_bell.rotation = Vector3(0.73 * sin(16.0 * d) * (1.0 - stop), 0, 0.28 * settle)
	for i in _planets.size():
		var drop := ease01((d - 0.08 * i) / 0.65)
		_planets[i].rotation.y = 2.1 * i + (_phase[0] + coast) * (1.3 - i * 0.35)
		_planets[i].position.y = lerpf(1.15 + i * 0.22, 0.16 + i * 0.065, drop)
		_planets[i].scale = Vector3(1, 1, 1.0 - 0.28 * drop)
